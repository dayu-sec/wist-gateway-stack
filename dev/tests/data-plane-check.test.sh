#!/usr/bin/env bash
# 回归测试：`scripts/check-data-plane.sh` 的**薄壳转发**（不依赖真 docker / 真镜像 / Rust）。
#
# 数据面检查的判定逻辑已全部迁到 Rust（`tools/stackcheck/src/data_plane.rs`，
# `cargo test --manifest-path tools/stackcheck/Cargo.toml` 覆盖）；本测试只钉脚本这一层：
#   1. 有预编译件且支持 `data-plane` → 原样转发参数，并带上 `--root <栈根>`；
#   2. 预编译件是旧版（不支持子命令）→ 明确报错 exit 2，不能静默丢检查；
#   3. 既没有预编译件也没有 cargo → 明确报错 exit 2。
#
#   dev/tests/data-plane-check.test.sh
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
WRAPPER="${STACK_ROOT}/scripts/check-data-plane.sh"
[[ -f "${WRAPPER}" ]] || { echo "找不到 ${WRAPPER}" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT INT TERM

fail=0
bad() { echo "  [FAIL] $*" >&2; fail=1; }
ok() { echo "  [OK]   $*"; }

case "$(uname -s)-$(uname -m)" in
  Linux-aarch64 | Linux-arm64) triple="aarch64-unknown-linux-musl" ;;
  Linux-x86_64 | Linux-amd64) triple="x86_64-unknown-linux-musl" ;;
  Darwin-arm64) triple="aarch64-apple-darwin" ;;
  *)
    echo "skip: 本机平台不在 stackcheck 预编译件支持列表：$(uname -s)-$(uname -m)"
    exit 0
    ;;
esac

# 一个最小假栈：scripts/check-data-plane.sh + bin/<triple>/wist-stackcheck（假脚本）
make_fake_stack() {
  local dir="$1" mode="$2" # mode=good|old
  mkdir -p "${dir}/scripts" "${dir}/bin/${triple}"
  cp "${WRAPPER}" "${dir}/scripts/check-data-plane.sh"
  chmod +x "${dir}/scripts/check-data-plane.sh"
  cat >"${dir}/bin/${triple}/wist-stackcheck" <<SHIM
#!/bin/sh
if [ "\$1" = "data-plane" ] && [ "\$2" = "--help" ]; then
  [ "${mode}" = "old" ] && exit 2
  exit 0
fi
if [ "\$1" = "--version" ] || [ "\$1" = "-V" ]; then
  echo "wist-stackcheck 0.0.0-test"
  exit 0
fi
printf '%s\\n' "\$@" >>"\${FAKE_LOG}"
exit 0
SHIM
  chmod +x "${dir}/bin/${triple}/wist-stackcheck"
}

echo "== 1) 预编译件支持 data-plane → 转发参数并带 --root =="
fake1="${TMP}/good"
make_fake_stack "${fake1}" good
log1="${TMP}/good.log"
: >"${log1}"
set +e
FAKE_LOG="${log1}" bash "${fake1}/scripts/check-data-plane.sh" \
  --image example.test/warp-parse:fake --seed /s --work /w >"${TMP}/good.out" 2>&1
rc=$?
set -e
[[ "${rc}" -eq 0 ]] || bad "期望 exit 0，实际 ${rc}：$(cat "${TMP}/good.out")"
for want in "data-plane" "--root" "${fake1}" "--image" "example.test/warp-parse:fake" "--seed" "/s" "--work" "/w"; do
  grep -qxF -- "${want}" "${log1}" || bad "转发参数缺 ${want}（日志：$(cat "${log1}" | tr '\n' ' ')）"
done
ok "转发参数"

echo "== 2) 预编译件是旧版（不支持 data-plane）→ exit 2 =="
fake2="${TMP}/old"
make_fake_stack "${fake2}" old
set +e
FAKE_LOG="${TMP}/old.log" bash "${fake2}/scripts/check-data-plane.sh" >"${TMP}/old.out" 2>&1
rc=$?
set -e
[[ "${rc}" -eq 2 ]] || bad "期望 exit 2，实际 ${rc}：$(cat "${TMP}/old.out")"
grep -q '不支持 data-plane' "${TMP}/old.out" || bad "没有明确提示旧二进制不支持子命令"
ok "旧二进制被拦住"

echo "== 3) 没有预编译件且没有 cargo → exit 2 =="
fake3="${TMP}/nocargo"
mkdir -p "${fake3}/scripts"
cp "${WRAPPER}" "${fake3}/scripts/check-data-plane.sh"
chmod +x "${fake3}/scripts/check-data-plane.sh"
set +e
PATH="/usr/bin:/bin" bash "${fake3}/scripts/check-data-plane.sh" >"${TMP}/nocargo.out" 2>&1
rc=$?
set -e
[[ "${rc}" -eq 2 ]] || bad "期望 exit 2，实际 ${rc}：$(cat "${TMP}/nocargo.out")"
grep -q '缺少 stackcheck 预编译件' "${TMP}/nocargo.out" || bad "没有明确提示缺预编译件"
ok "缺预编译件被拦住"

echo
if [[ "${fail}" == "0" ]]; then
  echo "data-plane check wrapper test passed"
else
  echo "data-plane check wrapper test FAILED" >&2
  echo "  说明：判定逻辑在 Rust（tools/stackcheck/src/data_plane.rs）；本脚本只验转发层。" >&2
  exit 1
fi
