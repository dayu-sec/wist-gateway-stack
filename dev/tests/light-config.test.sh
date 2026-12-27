#!/usr/bin/env bash
# 办公灯塔（wist-light，集成在本栈的 internal vantage）：身份/渲染值备料 + compose 接线。
#
#   dev/tests/light-config.test.sh
#
# 钉住的几件事：
#   1. 完整身份下：`identity/light/` 生成网关 CA 签发的服务端叶（SAN 含站点域名/localhost/127.0.0.1），
#      并投影 agent CA / 网关 CA / 中心信任锚 / gwlinkd 节点身份；
#   2. 渲染值：vantage_id 缺省 `internal-<gateway_id>`、kind=internal、tenant_id 取自网关归属
#      （wist-gateway-pub.toml 的 [agent].tenant_id）、对外地址缺省 `https://<域名>:<端口>`；
#   3. 已删除的 LIGHT 配置（kind / id / tenant / endpoint 等）不再控制渲染结果；
#   4. 重复跑幂等（渲染值不重写、叶证书不重签）；
#   5. 网关 CA 缺失时不生成灯塔身份（identity_enabled=false），不硬失败；
#   7. compose 接线：两个服务都在、挂 configs/light 与 identity/light、端口/用户对齐。
set -uo pipefail

S="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

pass=0
fail=0
ok() { pass=$((pass + 1)); printf '  ok   %s\n' "$*"; }
no() { fail=$((fail + 1)); printf '  FAIL %s\n' "$*" >&2; }

command -v openssl >/dev/null 2>&1 || { echo "SKIP：没有 openssl"; exit 0; }
command -v python3 >/dev/null 2>&1 || { echo "SKIP：没有 python3"; exit 0; }

# 搭一个最小栈根：脚本按自身位置推 STACK_ROOT，所以复制脚本与 lib 过去。
mk_stack() { # $1=目录
  local root="$1"
  mkdir -p "${root}/scripts/lib" "${root}/identity/gateway/public" \
    "${root}/identity/gateway/private" "${root}/identity/gwlinkd"
  cp "${S}/scripts/init-light.sh" "${root}/scripts/init-light.sh"
  cp "${S}/scripts/lib/tls-san.sh" "${root}/scripts/lib/tls-san.sh"
  chmod +x "${root}/scripts/init-light.sh"

  local ca_key="${root}/identity/gateway/private/gateway-ca.key.pem"
  local ca_crt="${root}/identity/gateway/public/gateway-ca.crt.pem"
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "${ca_key}" >/dev/null 2>&1
  openssl req -x509 -new -key "${ca_key}" -sha384 -days 3650 -subj "/CN=Test Gateway CA" \
    -out "${ca_crt}" >/dev/null 2>&1
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 \
    -out "${root}/identity/gateway/private/agent-ca.key.pem" >/dev/null 2>&1
  openssl req -x509 -new -key "${root}/identity/gateway/private/agent-ca.key.pem" -sha384 -days 3650 \
    -subj "/CN=Test Agent CA" -out "${root}/identity/gateway/public/agent-ca.crt.pem" >/dev/null 2>&1
  cp "${ca_crt}" "${root}/identity/gwlinkd/control-center.pem"
  printf 'center-ca-g-root\n' > "${root}/identity/gwlinkd/gateway-client-ca.pem"
  printf '{"bundle":{"certificate":"pem"},"private_key_pem":"key"}\n' \
    > "${root}/identity/gwlinkd/credential.json"
  cat > "${root}/identity/gwlinkd/.env" <<'ENV'
GWLINKD_CENTER_ENDPOINT=https://center.example:3100
GWLINKD_GATEWAY_ID=X4
ENV
  cat > "${root}/identity/gateway/public/wist-gateway-pub.toml" <<'TOML'
[agent]
tenant_id = "tenant-default"
environment_id = "env-default"
TOML
}

run_init() { # run_init <root> [VAR=VAL...]
  local root="$1"
  shift
  (
    cd "${root}" || exit 1
    for kv in "$@"; do
      export "${kv%%=*}=${kv#*=}"
    done
    export WEB_DOMAIN="${WEB_DOMAIN:-gw.example.com}"
    export LIGHT_API_HOST_PORT="${LIGHT_API_HOST_PORT:-19600}"
    ./scripts/init-light.sh
  ) >"${TMP}/init.log" 2>&1
}

jget() { # jget <value.json> <key>
  python3 - "${1}" "${2}" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
print(json.dumps(data[sys.argv[2]], ensure_ascii=False))
PY
}

echo "① 完整身份：生成叶证书 + 投影 + 渲染值"
root="${TMP}/full"
mk_stack "${root}"
run_init "${root}" || { no "init-light.sh 失败：$(cat "${TMP}/init.log")"; }
json="${root}/configs/light/wist-light-ctrl.value.json"
[[ "$(jget "${json}" vantage_id)" == '"internal-X4"' ]] || no "vantage_id 应为 internal-X4：$(jget "${json}" vantage_id)"
[[ "$(jget "${json}" vantage_kind)" == '"internal"' ]] || no "kind 应为 internal"
[[ "$(jget "${json}" identity_enabled)" == 'true' ]] || no "identity_enabled 应为 true"
[[ "$(jget "${json}" tenant_id)" == '"tenant-default"' ]] || no "tenant_id 应取自网关归属"
[[ "$(jget "${json}" center_enabled)" == 'true' ]] || no "center_enabled 应为 true"
[[ "$(jget "${json}" center_ca_file)" == 'true' ]] || no "center_ca_file 应为 true"
[[ "$(jget "${json}" center_public_endpoint)" == '"https://gw.example.com:19600"' ]] \
  || no "对外地址缺省拼错：$(jget "${json}" center_public_endpoint)"
[[ "$(jget "${json}" center_public_ca_set)" == 'true' ]] \
  || no "有网关 CA 时 center_public_ca_set 应为 true"
ok "渲染值正确"

echo "①b 灯塔侧网段：现场值优先并规范化成网络 CIDR"
nroot="${TMP}/network"
mk_stack "${nroot}"
run_init "${nroot}" LIGHT_NETWORK_CIDR=10.168.0.193/24 || no "带 LIGHT_NETWORK_CIDR 时 init-light.sh 失败"
njson="${nroot}/configs/light/wist-light-ctrl.value.json"
[[ "$(jget "${njson}" light_network)" == '"10.168.0.0/24"' ]] \
  || no "light_network 应规范化为 10.168.0.0/24：$(jget "${njson}" light_network)"
[[ "$(jget "${njson}" light_network_set)" == 'true' ]] || no "light_network_set 应为 true"
ok "网段渲染值正确"

# 非法网段要在 localize 阶段就失败，不让容器带着坏配置反复重启。
nbad="${TMP}/network-bad"
mk_stack "${nbad}"
if run_init "${nbad}" LIGHT_NETWORK_CIDR=not-a-cidr; then
  no "非法 LIGHT_NETWORK_CIDR 应在 localize 失败"
else
  ok "非法网段 localize 拒绝"
fi

[[ -f "${root}/identity/light/server.crt.pem" && -f "${root}/identity/light/server.key.pem" ]] \
  || no "没有生成灯塔服务端证书"
openssl verify -CAfile "${root}/identity/gateway/public/gateway-ca.crt.pem" \
  "${root}/identity/light/server.crt.pem" >/dev/null 2>&1 || no "服务端叶不是网关 CA 签的"
text="$(openssl x509 -in "${root}/identity/light/server.crt.pem" -noout -text 2>/dev/null)"
case "${text}" in *"DNS:gw.example.com"*) ;; *) no "SAN 缺站点域名" ;; esac
case "${text}" in *"IP Address:127.0.0.1"*) ;; *) no "SAN 缺 127.0.0.1" ;; esac
for f in tenant-agent-ca.pem server-ca.pem control-center.pem gateway-client-ca.pem center-credential.json; do
  [[ -f "${root}/identity/light/${f}" ]] || no "缺投影文件 identity/light/${f}"
done
ok "叶证书与投影齐备"

echo "② 已删除的 LIGHT 配置不再生效"
root="${TMP}/override"
mk_stack "${root}"
run_init "${root}" LIGHT_LIGHTHOUSE_ID=internal-custom LIGHT_TENANT_ID=tenant-x \
  LIGHT_PUBLIC_ENDPOINT=https://internal.example:19600 \
  LIGHT_VANTAGE_KIND=internet || no "忽略旧配置场景 init-light.sh 失败"
json="${root}/configs/light/wist-light-ctrl.value.json"
[[ "$(jget "${json}" vantage_id)" == '"internal-X4"' ]] || no "LIGHTHOUSE_ID 应固定推导"
[[ "$(jget "${json}" tenant_id)" == '"tenant-default"' ]] || no "tenant_id 应取自网关归属"
[[ "$(jget "${json}" vantage_kind)" == '"internal"' ]] || no "kind 应固定 internal"
[[ "$(jget "${json}" center_public_endpoint)" == '"https://gw.example.com:19600"' ]] \
  || no "对外地址应固定推导：$(jget "${json}" center_public_endpoint)"
ok "旧配置不再生效"

echo "③ 幂等：重复跑不重签叶、不重写渲染值"
root="${TMP}/idempotent"
mk_stack "${root}"
run_init "${root}" || no "首跑失败"
json="${root}/configs/light/wist-light-ctrl.value.json"
cr_before="$(openssl x509 -in "${root}/identity/light/server.crt.pem" -noout -fingerprint -sha256)"
val_before="$(cat "${json}")"
run_init "${root}" || no "重复跑失败"
cr_after="$(openssl x509 -in "${root}/identity/light/server.crt.pem" -noout -fingerprint -sha256)"
[[ "${cr_before}" == "${cr_after}" ]] || no "重复跑重签了叶证书"
[[ "${val_before}" == "$(cat "${json}")" ]] || no "重复跑改了渲染值"
ok "幂等"

echo "④ 网关 CA 缺失：不生成身份，也不硬失败"
root="${TMP}/no-ca"
mk_stack "${root}"
rm -f "${root}/identity/gateway/public/gateway-ca.crt.pem"
run_init "${root}" || no "缺 CA 时不该失败：$(cat "${TMP}/init.log")"
json="${root}/configs/light/wist-light-ctrl.value.json"
[[ "$(jget "${json}" identity_enabled)" == 'false' ]] || no "identity_enabled 应为 false"
[[ "$(jget "${json}" center_public_ca_set)" == 'false' ]] \
  || no "缺网关 CA 时 center_public_ca_set 应为 false"
[[ ! -f "${root}/identity/light/server.crt.pem" ]] || no "缺 CA 时不该生成叶证书"
ok "缺 CA 降级"

echo "⑤ 对外地址为 IP 时 SAN 必须用 IP:"
root="${TMP}/ip-host"
mk_stack "${root}"
run_init "${root}" WEB_DOMAIN=10.0.0.5 \
  || no "IP 对外地址场景失败：$(cat "${TMP}/init.log")"
text="$(openssl x509 -in "${root}/identity/light/server.crt.pem" -noout -text 2>/dev/null)"
case "${text}" in *"IP Address:10.0.0.5"*) ;; *) no "IP 对外主机没进 SAN（应为 IP Address）" ;; esac
case "${text}" in *"DNS:10.0.0.5"*) no "IP 主机不能写成 DNS SAN" ;; esac
ok "IP 对外主机进 SAN"

echo "⑤c 缺 gwlinkd 节点身份 / 中心 CA：配置仍渲染，不生成不存在的投影"
root="${TMP}/no-center-identity"
mk_stack "${root}"
rm -f "${root}/identity/gwlinkd/credential.json" "${root}/identity/gwlinkd/control-center.pem"
run_init "${root}" || no "缺中心身份时不该失败：$(cat "${TMP}/init.log")"
json="${root}/configs/light/wist-light-ctrl.value.json"
[[ "$(jget "${json}" center_enabled)" == 'true' ]] || no "中心地址在时 center_enabled 仍为 true"
[[ "$(jget "${json}" center_ca_file)" == 'false' ]] || no "缺 control-center.pem 时 center_ca_file 应为 false"
[[ ! -f "${root}/identity/light/center-credential.json" ]] || no "不该凭空生成 center-credential.json"
[[ ! -f "${root}/identity/light/control-center.pem" ]] || no "不该凭空生成 control-center.pem"
ok "缺中心身份降级"


echo "⑥ compose 接线"
compose="${S}/sys/docker-compose.yml"
grep -q '^  wist-light-ctrl:' "${compose}" || no "compose 缺 wist-light-ctrl 服务"
grep -q '^  wist-light-web:' "${compose}" && no "compose 不应再有 wist-light-web（控制台已并入 gateway-web）"
grep -q './configs/light:/etc/wist-light:ro' "${compose}" || no "ctrl 没挂 configs/light"
grep -q './identity/light:/etc/wist-light-identity:ro' "${compose}" || no "ctrl 没挂 identity/light"
grep -q 'wist-light-ctrl:${LIGHT_TAG}' "${compose}" || no "ctrl 镜像 tag 变量不对"
grep -q 'WIST_LIGHT_CONFIG: /etc/wist-light/wist-light-ctrl.toml' "${compose}" \
  || no "ctrl 配置路径不对"
# 网关管理面代理：配置模板指向 ctrl 的明文内部只读面（19501），不再对外发布控制台端口。
gw_tpl="${S}/sys/configs/gateway/wist-gateway.toml.tpl"
grep -q 'probe_records_url = "http://wist-light-ctrl:19501"' "${gw_tpl}" \
  || no "网关配置模板缺 [light].probe_records_url"
ok "compose 接线"

printf '\n通过 %d，失败 %d\n' "${pass}" "${fail}"
[ "${fail}" -eq 0 ]
