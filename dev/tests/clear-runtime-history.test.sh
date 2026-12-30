#!/usr/bin/env bash
# 回归测试：`scripts/clear-runtime-history.sh` 的清理范围、保留项与停/起顺序。
#
# 钉住的行为：
#   1. 默认 dry-run：只打印，不删文件、不调用 gops；
#   2. `--apply`：清掉运行历史（数据面输出 / 网关日志 / 历史安装包 / VM 指标 / harvest / gwlinkd），
#      保留身份、配置、store 库、install-package/current 与数据面 work；
#   3. 先停 gwlinkd（涉及 gwlinkd 类别时）→ gops run stop → 清 → gops run start；
#   4. `--only` 只清指定类别；`--no-restart` 只停不起。
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
SCRIPT="${STACK_ROOT}/scripts/clear-runtime-history.sh"
[[ -f "${SCRIPT}" ]] || { echo "找不到 ${SCRIPT}" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT INT TERM

FAKE_STACK="${TMP}/stack"
VM_VOLUME="${TMP}/vm-volume"
FAKE_LOG="${TMP}/calls.log"
export FAKE_LOG VM_VOLUME

mkdir -p "${FAKE_STACK}/scripts" "${TMP}/bin"
cp "${SCRIPT}" "${FAKE_STACK}/scripts/clear-runtime-history.sh"

cat >"${TMP}/bin/gops" <<'SH'
#!/usr/bin/env bash
echo "gops $*" >> "${FAKE_LOG}"
exit 0
SH
cat >"${TMP}/bin/systemctl" <<'SH'
#!/usr/bin/env bash
if [ "${1:-}" = "is-active" ]; then exit 0; fi
echo "systemctl $*" >> "${FAKE_LOG}"
exit 0
SH
cat >"${TMP}/bin/docker" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "${VM_VOLUME}"
SH
chmod +x "${TMP}/bin/"*

fail() { echo "FAIL：$*" >&2; exit 1; }
assert_file() { [[ -e "$1" ]] || fail "应存在：$1"; }
assert_gone() { [[ ! -e "$1" ]] || fail "应已删除：$1"; }
assert_dir() { [[ -d "$1" ]] || fail "应保留目录：$1"; }
assert_contains() { [[ "$1" == *"$2"* ]] || fail "$3（未找到：$2）"; }

mk_file() {
  mkdir -p "$(dirname "$1")"
  printf 'x\n' >"$1"
}

populate() {
  rm -rf "${FAKE_STACK}/data-plane-run" "${FAKE_STACK}/configs" \
    "${FAKE_STACK}/harvest-run" "${VM_VOLUME}"
  : >"${FAKE_LOG}"

  # 可清理的运行历史
  mk_file "${FAKE_STACK}/data-plane-run/data/out_dat/a.json"
  mk_file "${FAKE_STACK}/data-plane-run/data/logs/wparse.log.0.gz"
  mk_file "${FAKE_STACK}/data-plane-run/data/rescue/r.dat"
  mk_file "${FAKE_STACK}/data-plane-run/data/ivsrep/agent-ivsrep.jsonl"
  mk_file "${FAKE_STACK}/configs/gateway/logs/wist-gateway.log"
  mk_file "${FAKE_STACK}/configs/gateway/state/logs/agent-logs.ndjson"
  mk_file "${FAKE_STACK}/configs/gateway/state/install-package/history/pkg-old/file"
  mk_file "${VM_VOLUME}/data/series"
  mk_file "${FAKE_STACK}/harvest-run/spool/run/manifest.json"
  mk_file "${FAKE_STACK}/harvest-run/state/runs/run.json"
  mk_file "${FAKE_STACK}/harvest-run/state/cost/vendor/2026/12/cost.json"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/tool-backups/gops.1"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/artifacts/stack.tar.gz"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/tasks/t1/task.json"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/tool-staging/tool"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/wist-upgrader.log"

  # 必须保留的身份/配置/当前包/work
  mk_file "${FAKE_STACK}/identity/gateway/private/gateway-ca.key.pem"
  mk_file "${FAKE_STACK}/configs/gateway/wist-gateway.toml"
  mk_file "${FAKE_STACK}/configs/gateway/state/wist-gateway-store.db"
  mk_file "${FAKE_STACK}/configs/gateway/state/install-package/current/pkg/file"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/identity/client.key"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/link-config.json"
  mk_file "${FAKE_STACK}/configs/gwlinkd/state/upgrade.json"
  mk_file "${FAKE_STACK}/harvest-run/state/identity/client.key"
  mk_file "${FAKE_STACK}/harvest-run/state/lease/run.lock"
  mk_file "${FAKE_STACK}/data-plane-run/work/conf/wparse.toml"
}

run_script() {
  PATH="${TMP}/bin:${PATH}" GOPS="${TMP}/bin/gops" VM_CONTAINER="fake-vm" \
    bash "${FAKE_STACK}/scripts/clear-runtime-history.sh" "$@"
}

# --- 1. dry-run：不删、不停 -------------------------------------------------
populate
out="$(run_script)"
assert_contains "${out}" "dry-run" "dry-run 输出缺少提示"
assert_contains "${out}" "合计可释放" "dry-run 输出缺少合计"
assert_file "${FAKE_STACK}/data-plane-run/data/out_dat/a.json"
assert_file "${FAKE_STACK}/configs/gateway/state/install-package/history/pkg-old/file"
[[ ! -s "${FAKE_LOG}" ]] || fail "dry-run 不应调用 gops/systemctl"

# --- 2. --apply：清理范围 + 保留项 + 起停顺序 -------------------------------
populate
run_script --apply >"${TMP}/apply.out"
assert_gone "${FAKE_STACK}/data-plane-run/data/out_dat/a.json"
assert_gone "${FAKE_STACK}/data-plane-run/data/logs/wparse.log.0.gz"
assert_gone "${FAKE_STACK}/data-plane-run/data/rescue/r.dat"
assert_gone "${FAKE_STACK}/data-plane-run/data/ivsrep/agent-ivsrep.jsonl"
assert_gone "${FAKE_STACK}/configs/gateway/logs/wist-gateway.log"
assert_gone "${FAKE_STACK}/configs/gateway/state/logs/agent-logs.ndjson"
assert_gone "${FAKE_STACK}/configs/gateway/state/install-package/history/pkg-old/file"
assert_gone "${VM_VOLUME}/data/series"
assert_gone "${FAKE_STACK}/harvest-run/spool/run/manifest.json"
assert_gone "${FAKE_STACK}/harvest-run/state/runs/run.json"
assert_gone "${FAKE_STACK}/harvest-run/state/cost/vendor/2026/12/cost.json"
assert_gone "${FAKE_STACK}/configs/gwlinkd/state/tool-backups/gops.1"
assert_gone "${FAKE_STACK}/configs/gwlinkd/state/artifacts/stack.tar.gz"
assert_gone "${FAKE_STACK}/configs/gwlinkd/state/tasks/t1/task.json"
assert_gone "${FAKE_STACK}/configs/gwlinkd/state/tool-staging/tool"
assert_gone "${FAKE_STACK}/configs/gwlinkd/state/wist-upgrader.log"

assert_dir "${FAKE_STACK}/data-plane-run/data/out_dat"
assert_dir "${FAKE_STACK}/configs/gateway/state/install-package/history"
assert_dir "${VM_VOLUME}"
assert_file "${FAKE_STACK}/identity/gateway/private/gateway-ca.key.pem"
assert_file "${FAKE_STACK}/configs/gateway/wist-gateway.toml"
assert_file "${FAKE_STACK}/configs/gateway/state/wist-gateway-store.db"
assert_file "${FAKE_STACK}/configs/gateway/state/install-package/current/pkg/file"
assert_file "${FAKE_STACK}/configs/gwlinkd/state/identity/client.key"
assert_file "${FAKE_STACK}/configs/gwlinkd/state/link-config.json"
assert_file "${FAKE_STACK}/configs/gwlinkd/state/upgrade.json"
assert_file "${FAKE_STACK}/harvest-run/state/identity/client.key"
assert_file "${FAKE_STACK}/harvest-run/state/lease/run.lock"
assert_file "${FAKE_STACK}/data-plane-run/work/conf/wparse.toml"

log="$(cat "${FAKE_LOG}")"
assert_contains "${log}" "systemctl stop wist-gwlinkd" "应先停 gwlinkd"
assert_contains "${log}" "gops run stop --log info" "应停栈"
assert_contains "${log}" "gops run start --log info" "应重新起栈"
assert_contains "${log}" "systemctl start wist-gwlinkd" "应重新启动 gwlinkd"
awk '/systemctl stop/{s=NR} /gops run stop/{g=NR} /gops run start/{t=NR} /systemctl start/{e=NR}
  END { exit !(s && g && t && e && s < g && g < t && t < e) }' "${FAKE_LOG}" \
  || fail "停/起顺序应为 systemctl stop → gops run stop → gops run start → systemctl start"

# --- 3. --only + --no-restart ------------------------------------------------
populate
run_script --apply --only data-plane --no-restart >"${TMP}/only.out"
assert_gone "${FAKE_STACK}/data-plane-run/data/out_dat/a.json"
assert_file "${FAKE_STACK}/configs/gateway/logs/wist-gateway.log"
assert_file "${FAKE_STACK}/configs/gateway/state/install-package/history/pkg-old/file"
log="$(cat "${FAKE_LOG}")"
assert_contains "${log}" "gops run stop --log info" "--only --apply 仍要停栈"
[[ "${log}" != *"gops run start"* ]] || fail "--no-restart 不应自动起栈"
[[ "${log}" != *"systemctl stop"* ]] || fail "--only data-plane 不应动 gwlinkd"

echo "clear runtime history: OK (dry-run / 清理保留 / 起停顺序 / --only --no-restart)"
