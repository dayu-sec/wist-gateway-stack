#!/usr/bin/env bash
# 门禁：seed-follow 清单必须可用，且 compose 入口真的会按它刷新工作根。
#
# 背景：工作根是 `cp -R --update=none`（只补缺失），改了内容的种子文件永远落不到已有
# 站点，历史上靠人工 rm + 重启（0.19.15 的 parse.wpl、0.19.34 的 adm.oml）。漏一次，
# 站点就静默跑旧模型（新 label 一直为空，没有任何报错）。
#
# 这条门禁钉两件事：
#   1. 清单本身：每条路径都是相对路径、存在于种子、无空白/重复；
#   2. 入口行为：把 compose 里那段 seed-follow 代码**原样抽出来**在沙箱里跑 ——
#      内容不同的副本被覆盖、相同的跳过、未列文件不动、缺文件的条目只 warn 不中断。
#
#   dev/tests/seed-follow.test.sh
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
MANIFEST="${STACK_ROOT}/sys/data-plane/seed-follow.txt"
COMPOSE="${STACK_ROOT}/sys/docker-compose.yml"

fail=0
ok() { echo "  [OK]   $1"; }
bad() { echo "  [FAIL] $1" >&2; fail=1; }

[[ -f "${MANIFEST}" ]] || { echo "找不到清单：${MANIFEST}" >&2; exit 1; }
[[ -f "${COMPOSE}" ]] || { echo "找不到 compose：${COMPOSE}" >&2; exit 1; }

# ---------------------------------------------------------------- 1. 清单本身
entries=()
while IFS= read -r line || [[ -n "${line}" ]]; do
  [[ -z "${line}" || "${line}" == \#* ]] && continue
  if [[ "${line}" =~ [[:space:]] ]]; then
    bad "清单条目含空白：'${line}'"
    continue
  fi
  if [[ "${line}" == /* || "${line}" == *..* ]]; then
    bad "清单条目必须是相对 sys/data-plane/ 的路径：${line}"
    continue
  fi
  [[ -f "${STACK_ROOT}/sys/data-plane/${line}" ]] || bad "清单条目在种子里不存在：${line}"
  entries+=("${line}")
done <"${MANIFEST}"

[[ ${#entries[@]} -gt 0 ]] || bad "清单是空的（至少应列出机制性文件）"

dup="$(printf '%s\n' "${entries[@]}" | sort | uniq -d)"
[[ -z "${dup}" ]] || bad "清单有重复条目：${dup}"

# 清单是「产品内容」通道：模型之外的目录不该走这里（站点要改的配置都放那里）。
for e in "${entries[@]}"; do
  case "${e}" in
    models/*) : ;;
    *) bad "只允许 models/ 下的产品内容走 seed-follow：${e}" ;;
  esac
done

[[ ${fail} -eq 0 ]] && ok "清单格式与种子一致（${#entries[@]} 条）"

# --------------------------------------------------- 2. 从 compose 抽出入口代码
# 行的缩进固定 8 空格（YAML block scalar）；`$$` 是 compose 的转义，运行态是 `$`。
SNIPPET="$(awk '
  /^        if \[ -f \/seed\/seed-follow\.txt \]; then$/ { f = 1 }
  f { print }
  f && /^        fi$/ { exit }
' "${COMPOSE}" | sed -e 's/^        //' -e 's/\$\$/$/g')"

if [[ -z "${SNIPPET}" ]]; then
  bad "compose 里找不到 seed-follow 入口代码（wparse 服务的启动脚本）"
else
  ok "已从 compose 抽出入口代码（$(printf '%s\n' "${SNIPPET}" | wc -l | tr -d ' ') 行）"
fi

# --------------------------------------------------- 3. 在沙箱里跑同一段代码
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT INT TERM

mkdir -p "${TMP}/seed" "${TMP}/data"
cp "${MANIFEST}" "${TMP}/seed/seed-follow.txt"
printf 'MISSING-ON-PURPOSE\n' >>"${TMP}/seed/seed-follow.txt"

# 沙箱种子：清单里每条都放一份「新内容」；另放一个未列出的文件做对照。
while IFS= read -r rel || [[ -n "${rel}" ]]; do
  [[ -z "${rel}" || "${rel}" == \#* ]] && continue
  mkdir -p "${TMP}/seed/$(dirname "${rel}")"
  printf 'NEW CONTENT\n' >"${TMP}/seed/${rel}"
done <"${MANIFEST}"

first="${entries[0]}"
mkdir -p "${TMP}/data/$(dirname "${first}")" "${TMP}/data/site-owned"
printf 'OLD CONTENT\n' >"${TMP}/data/${first}"
printf 'KEEP ME\n' >"${TMP}/data/site-owned/keep.txt"
# 第二个清单条目（若存在）在工作根里放**相同内容**：应当被跳过、不报「已更新」。
if [[ ${#entries[@]} -gt 1 ]]; then
  second="${entries[1]}"
  mkdir -p "${TMP}/data/$(dirname "${second}")"
  printf 'NEW CONTENT\n' >"${TMP}/data/${second}"
fi

run_snippet() {
  # 把绝对路径换进沙箱后执行；stdout/stderr 分别落文件供断言。
  # 注意带**结尾斜杠**匹配：`/seed` 是 `/seed/seed-follow.txt` 的前缀，用 `g` 会重复替换。
  printf '%s\n' "${SNIPPET}" |
    sed -e "s#/seed/#${TMP}/seed/#g" -e "s#/data/#${TMP}/data/#g" \
      >"${TMP}/entry.sh"
  sh "${TMP}/entry.sh"
}

if sh -n <(printf '%s\n' "${SNIPPET}"); then
  ok "入口代码 shell 语法通过"
else
  bad "入口代码 shell 语法不通过"
fi

if run_snippet >"${TMP}/out.log" 2>"${TMP}/err.log"; then
  ok "沙箱执行退出 0"
else
  bad "沙箱执行非零退出（见 ${TMP}/err.log）"
fi

grep -qx 'NEW CONTENT' "${TMP}/data/${first}" \
  && ok "内容不同的旧副本被种子覆盖：${first}" \
  || bad "旧副本没有被覆盖：${first}"
grep -qx 'KEEP ME' "${TMP}/data/site-owned/keep.txt" \
  && ok "未列出的站点文件不受影响" \
  || bad "未列出的站点文件被动了"
grep -q "seed-follow 已更新 ${first}" "${TMP}/out.log" \
  && ok "刷新有日志（可排障）" \
  || bad "刷新没有日志"
grep -q 'MISSING-ON-PURPOSE' "${TMP}/err.log" \
  && ok "清单里不存在的条目只 warn，不中断启动" \
  || bad "清单里不存在的条目没有 warn"

if [[ ${#entries[@]} -gt 1 ]]; then
  grep -q "已更新 ${entries[1]}" "${TMP}/out.log" \
    && bad "内容相同的副本不该被重写：${entries[1]}" \
    || ok "内容相同的副本被跳过：${entries[1]}"
fi

if [[ ${fail} -ne 0 ]]; then
  echo "seed-follow 门禁失败" >&2
  exit 1
fi
echo "seed-follow 门禁通过"
