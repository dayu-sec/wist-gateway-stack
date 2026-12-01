#!/usr/bin/env bash
# 门禁：采集授权边界（`[collection] allowed_source_roots`）的渲染接线。
#
# 为什么单列一条：roots 是**网关策略**，默认值由栈渲染。模板漏渲染时网关会回落到
# 内置默认（`/var/log /data /srv /opt`），客户真实的 `/home/logs` 会被管理面直接拒掉，
# 而页面上只看到一句「目录不在允许的 roots 内」—— 从现象看不出是模板没渲染。
#
# 钉三件事：
#   1. 模板把 `ALLOWED_SOURCE_ROOTS` 渲染成 TOML 数组；
#   2. `init-gateway.sh` 对 `/` 与相对路径**在 localize 当场失败**（不要拖到页面保存才 400）；
#   3. 变量表默认值包含 `/home/logs`（真实客户的常见布局）。
#
#   dev/tests/allowed-source-roots.test.sh
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
TPL="${STACK_ROOT}/sys/configs/gateway/wist-gateway.toml.tpl"
VARS="${STACK_ROOT}/sys/setting/vars.yml"
SCRIPT="${STACK_ROOT}/scripts/init-gateway.sh"

for f in "$TPL" "$VARS" "$SCRIPT"; do
  [[ -f "$f" ]] || { echo "找不到 $f" >&2; exit 1; }
done

fail=0
ok() { echo "  [OK]   $1"; }
bad() { echo "  [FAIL] $1" >&2; fail=1; }
has() { case "$2" in *"$1"*) ok "$3" ;; *) bad "$3（缺：$1）" ;; esac; }

# 1) 模板真的要渲染这个键（三花括号：gx.tpl 会做 HTML 转义，双花括号会把引号写成 &quot;）。
tpl="$(cat "$TPL")"
has '[collection]' "$tpl" "模板渲染 [collection] 段"
has 'allowed_source_roots = [{{{allowed_source_roots}}}]' "$tpl" \
  "模板渲染 allowed_source_roots（TOML 数组）"

# 3) 默认值带上真实客户布局（家目录下放日志很常见）。
has 'name: ALLOWED_SOURCE_ROOTS' "$(cat "$VARS")" "变量表定义 ALLOWED_SOURCE_ROOTS"
has '/home' "$(cat "$VARS")" "默认 roots 包含 /home"
has '/root' "$(cat "$VARS")" "默认 roots 包含 /root"
has '/Users' "$(cat "$VARS")" "默认 roots 包含 /Users（macOS 家目录根）"

# 2) 形状校验：`/` 与相对路径必须在 localize 当场失败。
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT INT TERM

expect_rejected() {
  local roots="$1" want="$2" label="$3"
  local err="${TMP}/err.$$.$RANDOM"
  if ALLOWED_SOURCE_ROOTS="$roots" bash "$SCRIPT" "${TMP}/gateway-${RANDOM}" \
    >/dev/null 2>"$err"; then
    bad "${label}：应当失败，实际成功"
    return
  fi
  if grep -q "$want" "$err"; then
    ok "${label}"
  else
    bad "${label}：错误信息没有点明原因"
    sed 's/^/    /' "$err" >&2
  fi
}

expect_rejected "/" "不收" "roots 含 / 被拒"
expect_rejected "var/log,/data" "必须是绝对路径" "相对路径 root 被拒"

if [[ "${fail}" -ne 0 ]]; then
  exit 1
fi

echo
echo "allowed source roots test passed"
