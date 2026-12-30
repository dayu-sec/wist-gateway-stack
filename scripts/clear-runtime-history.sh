#!/usr/bin/env bash
# 清除网关栈的「运行历史数据」：日志 / 指标 / 数据面输出 / 历史安装包 / 采集任务历史。
#
# 默认只打印清单与可释放空间（dry-run）；加 `--apply` 才会真正删除。
# `--apply` 流程：停 gwlinkd（如涉及）→ `gops run stop` 停栈 → 删除 → `gops run start` 起栈。
#
# 会清：
#   data-plane       data-plane-run/data/{out_dat,logs,rescue,ivsrep} 下的内容
#   gateway-logs     configs/gateway/logs/*、configs/gateway/state/logs/*（进程日志 / agent 日志）
#   install-history  configs/gateway/state/install-package/history/*（保留 current/）
#   metrics          VictoriaMetrics 卷（容器内 --storageDataPath=/storage）下的数据
#   harvest          harvest-run/spool/*、harvest-run/state/{runs,cost}/*（保留 identity/、lease/）
#   gwlinkd          configs/gwlinkd/state/{tool-backups,artifacts,tasks,tool-staging}/* 与
#                    wist-upgrader.log（保留 identity、link-config.json、instance、upgrade*）
#
# 不会碰（身份 / 配置 / 注册表 / 当前包 / 知识库 / 数据面配置与身份）：
#   identity/、configs 下的 toml / value.json、wist-gateway-store.db、
#   install-package/current、approver-package、knowledge、packages/、
#   data-plane-run/work、wist-gateway-stack-wparse-run 卷。
#
# 用法：
#   scripts/clear-runtime-history.sh                 # dry-run：显示清单与大小
#   scripts/clear-runtime-history.sh --apply         # 真正清理（会短暂停栈）
#   scripts/clear-runtime-history.sh --apply --only data-plane,gateway-logs,metrics
#   scripts/clear-runtime-history.sh --apply --no-restart
#
# 选项：
#   --apply            真正删除（默认 dry-run）
#   --no-restart       清理后不自动重启栈 / gwlinkd（默认自动启动）
#   --only CAT1,CAT2   只清指定类别：data-plane,gateway-logs,install-history,metrics,harvest,gwlinkd
#   -h, --help         显示本帮助
#
# 环境变量：
#   GOPS               gops 可执行路径（默认从 PATH 找，其次 $HOME/bin/gops、/root/bin/gops）
#   VM_CONTAINER       VictoriaMetrics 容器名（默认 wist-gateway-stack-vm）
#   GWLINKD_UNIT       gwlinkd systemd 单元名（默认 wist-gwlinkd）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STACK_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

GOPS="${GOPS:-}"
VM_CONTAINER="${VM_CONTAINER:-wist-gateway-stack-vm}"
GWLINKD_UNIT="${GWLINKD_UNIT:-wist-gwlinkd}"

ALL_CATEGORIES=(data-plane gateway-logs install-history metrics harvest gwlinkd)
CATEGORIES=("${ALL_CATEGORIES[@]}")
APPLY=0
NO_RESTART=0

die() {
  echo "错误：$*" >&2
  exit 1
}

usage() {
  # 打印文件头的**注释块**（第 2 行起，到首个非注释行为止）：加/删注释行都不用改行号。
  awk 'NR>=2 { if ($0 !~ /^#/) exit; sub(/^# ?/, ""); print }' "${BASH_SOURCE[0]}"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply)
      APPLY=1
      shift
      ;;
    --no-restart)
      NO_RESTART=1
      shift
      ;;
    --only)
      [ $# -ge 2 ] && [ -n "$2" ] || die "--only 需要参数（逗号分隔类别）"
      IFS=',' read -r -a CATEGORIES <<< "$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      die "未知参数：$1（-h 查看帮助）"
      ;;
  esac
done

[ -n "${CATEGORIES[0]:-}" ] || die "--only 至少要给一个类别"
for cat_name in "${CATEGORIES[@]}"; do
  found=0
  for known in "${ALL_CATEGORIES[@]}"; do
    [ "${cat_name}" = "${known}" ] && found=1
  done
  [ "${found}" = 1 ] || die "未知类别：${cat_name}（可选：${ALL_CATEGORIES[*]}）"
done

if [ -z "${GOPS}" ]; then
  if command -v gops >/dev/null 2>&1; then
    GOPS="$(command -v gops)"
  elif [ -x "${HOME}/bin/gops" ]; then
    GOPS="${HOME}/bin/gops"
  elif [ -x /root/bin/gops ]; then
    GOPS="/root/bin/gops"
  else
    die "找不到 gops（可设 GOPS=/path/to/gops）"
  fi
fi
[ -x "${GOPS}" ] || die "gops 不可执行：${GOPS}"
[ -d "${STACK_ROOT}" ] || die "栈目录不存在：${STACK_ROOT}"

has_cat() {
  local want="$1" c
  for c in "${CATEGORIES[@]}"; do
    [ "${c}" = "${want}" ] && return 0
  done
  return 1
}

TARGETS=() # 每项：kind|category|path；kind = children（清空目录内容）| file（删文件）
add_children_target() {
  local cat="$1" path="$2"
  has_cat "${cat}" || return 0
  TARGETS+=("children|${cat}|${path}")
}
add_file_target() {
  local cat="$1" path="$2"
  has_cat "${cat}" || return 0
  TARGETS+=("file|${cat}|${path}")
}

add_children_target data-plane "${STACK_ROOT}/data-plane-run/data/out_dat"
add_children_target data-plane "${STACK_ROOT}/data-plane-run/data/logs"
add_children_target data-plane "${STACK_ROOT}/data-plane-run/data/rescue"
add_children_target data-plane "${STACK_ROOT}/data-plane-run/data/ivsrep"

add_children_target gateway-logs "${STACK_ROOT}/configs/gateway/logs"
add_children_target gateway-logs "${STACK_ROOT}/configs/gateway/state/logs"

add_children_target install-history "${STACK_ROOT}/configs/gateway/state/install-package/history"

if has_cat metrics; then
  if ! command -v docker >/dev/null 2>&1; then
    echo "警告：找不到 docker，跳过 metrics" >&2
  else
    VM_VOLUME="$(docker inspect "${VM_CONTAINER}" \
      --format '{{range .Mounts}}{{if eq .Destination "/storage"}}{{.Source}}{{end}}{{end}}' \
      2>/dev/null || true)"
    if [ -n "${VM_VOLUME}" ] && [ -d "${VM_VOLUME}" ]; then
      add_children_target metrics "${VM_VOLUME}"
    else
      echo "警告：未找到容器 ${VM_CONTAINER} 的 /storage 挂载，跳过 metrics" >&2
    fi
  fi
fi

add_children_target harvest "${STACK_ROOT}/harvest-run/spool"
add_children_target harvest "${STACK_ROOT}/harvest-run/state/runs"
add_children_target harvest "${STACK_ROOT}/harvest-run/state/cost"

if has_cat gwlinkd; then
  if command -v systemctl >/dev/null 2>&1; then
    add_children_target gwlinkd "${STACK_ROOT}/configs/gwlinkd/state/tool-backups"
    add_children_target gwlinkd "${STACK_ROOT}/configs/gwlinkd/state/artifacts"
    add_children_target gwlinkd "${STACK_ROOT}/configs/gwlinkd/state/tasks"
    add_children_target gwlinkd "${STACK_ROOT}/configs/gwlinkd/state/tool-staging"
    add_file_target gwlinkd "${STACK_ROOT}/configs/gwlinkd/state/wist-upgrader.log"
  else
    echo "警告：找不到 systemctl，跳过 gwlinkd 历史（避免服务运行时清任务目录）" >&2
  fi
fi

echo "栈目录：${STACK_ROOT}"
echo "类别：${CATEGORIES[*]}"
echo
echo "将清理以下运行历史（保留目录本身与权限）："
total_kb=0
has_target=0
for spec in "${TARGETS[@]}"; do
  IFS='|' read -r kind cat_name path <<< "${spec}"
  if [ "${kind}" = "children" ]; then
    [ -d "${path}" ] || continue
    has_target=1
    kb="$(du -sk "${path}" 2>/dev/null | awk '{print $1}')"
    human="$(du -sh "${path}" 2>/dev/null | awk '{print $1}')"
    count="$(find "${path}" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d ' ')"
    total_kb=$((total_kb + kb))
    printf '  %-15s %8s  %s  (%s 项)\n' "${cat_name}" "${human}" "${path}" "${count}"
  else
    [ -f "${path}" ] || continue
    has_target=1
    kb="$(du -sk "${path}" 2>/dev/null | awk '{print $1}')"
    human="$(du -sh "${path}" 2>/dev/null | awk '{print $1}')"
    total_kb=$((total_kb + kb))
    printf '  %-15s %8s  %s\n' "${cat_name}" "${human}" "${path}"
  fi
done

if [ "${has_target}" = 0 ]; then
  echo "  （没有可清理的目标）"
  exit 0
fi

total_human="$(awk -v kb="${total_kb}" 'BEGIN {
  if (kb >= 1048576) printf "%.1f GiB", kb / 1048576;
  else if (kb >= 1024) printf "%.1f MiB", kb / 1024;
  else printf "%d KiB", kb;
}')"
echo "合计可释放：${total_human}"
echo

if [ "${APPLY}" != 1 ]; then
  echo "当前是 dry-run（不会删除任何文件）。确认后加 --apply 执行："
  echo "  ${BASH_SOURCE[0]} --apply"
  exit 0
fi

stopped_stack=0
stopped_gwlinkd=0
restart_services() {
  set +e
  if [ "${stopped_stack}" = 1 ] && [ "${NO_RESTART}" = 0 ]; then
    echo "[..] 启动 gateway 栈（gops run start）"
    (cd "${STACK_ROOT}" && "${GOPS}" run start --log info)
  fi
  if [ "${stopped_gwlinkd}" = 1 ] && [ "${NO_RESTART}" = 0 ]; then
    echo "[..] 启动 ${GWLINKD_UNIT}"
    systemctl start "${GWLINKD_UNIT}"
  fi
}
trap restart_services EXIT

if has_cat gwlinkd && command -v systemctl >/dev/null 2>&1; then
  if systemctl is-active --quiet "${GWLINKD_UNIT}"; then
    echo "[..] 停止 ${GWLINKD_UNIT}"
    systemctl stop "${GWLINKD_UNIT}"
    stopped_gwlinkd=1
  fi
fi

echo "[..] 停止 gateway 栈（gops run stop）"
(cd "${STACK_ROOT}" && "${GOPS}" run stop --log info)
stopped_stack=1

echo "[..] 清理中"
for spec in "${TARGETS[@]}"; do
  IFS='|' read -r kind cat_name path <<< "${spec}"
  if [ "${kind}" = "children" ]; then
    [ -d "${path}" ] || continue
    find "${path}" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
    echo "  已清空 ${path}"
  else
    [ -f "${path}" ] || continue
    rm -f -- "${path}"
    echo "  已删除 ${path}"
  fi
done

echo "[..] 清理完成"
restart_services
stopped_stack=0
stopped_gwlinkd=0
trap - EXIT
if [ "${NO_RESTART}" = 0 ]; then
  echo "完成：服务已重新启动。"
else
  echo "完成：按要求未自动启动服务（--no-restart）。"
fi
