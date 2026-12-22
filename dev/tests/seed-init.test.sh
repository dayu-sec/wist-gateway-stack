#!/usr/bin/env bash
# 门禁：数据面种子初始化由镜像内的 `wpadm init --work-root /data --seed /seed` 负责
# （wp-labs/warp-parse#386，warp-parse >= 0.43.0-alpha）；compose 入口不再手写 cp 循环
# 或 seed-follow。
#
# 行为本身（已存在目录跳过、缺失目录恢复默认、wparse.local.toml 缺失才补）由上游
# warp-parse 的 Rust 单测/集成测试覆盖；这里只钉本栈的接线契约。
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
COMPOSE="${STACK_ROOT}/sys/docker-compose.yml"
MERGED_VARS="${STACK_ROOT}/sys/merged_vars.yml"

fail=0
ok() { echo "  [OK]   $1"; }
bad() { echo "  [FAIL] $1" >&2; fail=1; }

[[ -f "${COMPOSE}" ]] || { echo "找不到 compose：${COMPOSE}" >&2; exit 1; }
[[ -f "${MERGED_VARS}" ]] || { echo "找不到 ${MERGED_VARS}（先跑 gops sys update）" >&2; exit 1; }

seed_cmd='/usr/local/bin/wpadm init --work-root /data --seed /seed'
seed_line="$(grep -nF -- "${seed_cmd}" "${COMPOSE}" | head -n 1 | cut -d: -f1)"
if [[ -n "${seed_line}" ]]; then
  ok "入口调用 wpadm init --seed（L${seed_line}）"
else
  bad "compose 入口缺少：${seed_cmd}"
fi

check_line="$(grep -nF -- 'if ! /usr/local/bin/wparse check --work-root /data' "${COMPOSE}" | head -n 1 | cut -d: -f1)"
daemon_line="$(grep -nF -- '/usr/local/bin/wparse daemon --work-root /data' "${COMPOSE}" | tail -n 1 | cut -d: -f1)"
if [[ -n "${seed_line}" && -n "${check_line}" && -n "${daemon_line}" ]] \
  && (( seed_line < check_line && seed_line < daemon_line )); then
  ok "种子初始化早于数据面自检与 daemon 启动"
else
  bad "种子初始化必须位于 wparse check 与 wparse daemon 之前（seed=${seed_line:-?} check=${check_line:-?} daemon=${daemon_line:-?}）"
fi

if grep -Fq -- 'for d in conf ' "${COMPOSE}"; then
  bad "compose 仍保留手写种子复制循环"
else
  ok "已无手写种子复制循环"
fi
if grep -Fq -- '/seed/$$d/' "${COMPOSE}" || grep -Fq -- 'cp --update=none /seed/wparse.local.toml' "${COMPOSE}"; then
  bad "compose 仍手写从 /seed 复制"
else
  ok "已无手写 /seed 复制"
fi
if grep -Fq -- 'seed-follow' "${COMPOSE}"; then
  bad "compose 仍引用已移除的 seed-follow"
else
  ok "已无 seed-follow"
fi

tag="$(sed -n '/^- name: WPARSE_TAG$/{n;s/^  value: *//p;}' "${MERGED_VARS}" | head -n 1)"
tag="${tag#v}"
ver="${tag%%-*}"
IFS=. read -r major minor _patch <<<"${ver}"
if [[ "${major}" =~ ^[0-9]+$ && "${minor}" =~ ^[0-9]+$ ]]; then
  if (( major == 0 && minor < 43 )); then
    bad "WPARSE_TAG=${tag} 太旧：wpadm init --seed 需要 >= 0.43.0-alpha"
  else
    ok "WPARSE_TAG=${tag} 支持 wpadm init --seed"
  fi
else
  bad "无法解析 WPARSE_TAG：${tag}"
fi

if [[ ${fail} -ne 0 ]]; then
  echo "种子初始化门禁失败" >&2
  exit 1
fi
echo "种子初始化门禁通过"
