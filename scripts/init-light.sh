#!/usr/bin/env bash
# 备料办公灯塔（wist-light，集成在本栈的 internal vantage）的**身份材料**与 ctrl 渲染值 ——
# 由 `gx run localize` 调用。
#
# 产物（主机路径 → 容器挂载 /etc/wist-light-identity 与 /etc/wist-light）：
#   identity/light/server.crt.pem / server.key.pem   灯塔服务端叶（网关 CA 签发；SAN 含 WEB_DOMAIN）
#   identity/light/tenant-agent-ca.pem               本栈 agent CA（agent 客户端证书信任锚）
#   identity/light/server-ca.pem                     网关 CA（上报给中心；agentd 用它验灯塔服务端）
#   identity/light/control-center.pem                中心信任锚（有则投影；自签中心需要）
#   identity/light/gateway-client-ca.pem            中心 CA-G 根（证书下发落 identity/gwlinkd 后投影；A 方案灯塔信任锚）
#   identity/light/center-credential.json            gwlinkd 节点身份投影（向中心拉许可复用）
#   configs/light/wist-light-ctrl.value.json         gx.tpl 渲染值
#
# 为什么**投影**而不是直接挂 identity/gwlinkd：gwlinkd 以 root 写 credential.json（0600），
# 容器（999）读不到；投影成部署账号拥有、容器可读的文件（与 init-gwlinkd-pub.sh 的 trust 投影同口径）。
#
# 幂等：CA 不重生成（归 init-gateway.sh）；灯塔叶仅在缺失 / 与网关 CA 不对应 / SAN 缺域名时重签；
# 投影与渲染值内容不变则不碰文件（不改 mtime）。
#
# 用法：scripts/init-light.sh
# 读合并后的系统变量（gops 注入）+ 现场态（identity/gwlinkd/.env、wist-gateway-pub.toml）。
set -euo pipefail

# `set -e` 的静默退出是排查黑洞：任何未被 if/&& 接住的失败都把行号打到 stderr。
trap 'echo "$0 失败：第 ${LINENO} 行（退出码 $?）" >&2' ERR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STACK_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# shellcheck source=lib/tls-san.sh
. "${SCRIPT_DIR}/lib/tls-san.sh"

IDENTITY="${STACK_ROOT}/identity/light"
GATEWAY_IDENTITY="${STACK_ROOT}/identity/gateway"
CONFIG_DIR="${STACK_ROOT}/configs/light"
VALUE_JSON="${CONFIG_DIR}/wist-light-ctrl.value.json"

die() { echo "错误：$*" >&2; exit 1; }
note() { echo "  $*"; }

command -v openssl >/dev/null 2>&1 || die "需要 openssl"
command -v python3 >/dev/null 2>&1 || die "需要 python3"

# ── 入参（合并后的系统变量）─────────────────────────────────────────────────
WEB_DOMAIN="${WEB_DOMAIN:-}"
[ -n "${WEB_DOMAIN}" ] || die "WEB_DOMAIN 为空：灯塔叶证书的 SAN 需要站点域名"
case "${WEB_DOMAIN}" in
  *[!A-Za-z0-9.-]* | .* | *.) die "WEB_DOMAIN 不合法：'${WEB_DOMAIN}'" ;;
esac

VANTAGE_KIND="internal"

API_PORT="${LIGHT_API_HOST_PORT:-19600}"
case "${API_PORT}" in
  '' | *[!0-9]*) die "LIGHT_API_HOST_PORT 必须是端口号：'${API_PORT}'" ;;
esac
if [ "${API_PORT}" -lt 1 ] || [ "${API_PORT}" -gt 65535 ]; then
  die "LIGHT_API_HOST_PORT 必须在 1..65535：'${API_PORT}'"
fi

POLL_INTERVAL=2
REGISTER_ON_START=true

# ── 现场态：gwlinkd 的 .env（网关标识 / 中心地址）───────────────────────────
# 它是页面接入 / 现场编辑写入的**真值**（升级不重渲），只读它、不改它。
GWLINKD_DIR="${GWLINKD_IDENTITY_DIR:-./identity/gwlinkd}"
case "${GWLINKD_DIR}" in
  /*) ;;
  *) GWLINKD_DIR="${STACK_ROOT}/${GWLINKD_DIR#./}" ;;
esac

site_state_value() { # $1=identity/gwlinkd/.env 里的键名
  local key="$1" file="${GWLINKD_DIR}/.env"
  [ -f "${file}" ] || return 0
  awk -F= -v k="${key}" '
    /^[[:space:]]*#/ || !/=/ { next }
    $1 == k {
      v = substr($0, index($0, "=") + 1)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
      gsub(/^["'\'']|["'\'']$/, "", v)
      print v
      exit
    }
  ' "${file}"
}

GATEWAY_ID="$(site_state_value GWLINKD_GATEWAY_ID)"
[ -n "${GATEWAY_ID}" ] || GATEWAY_ID="${GWLINKD_GATEWAY_ID:-}"
[ -n "${GATEWAY_ID}" ] || GATEWAY_ID="gw-local"

LIGHTHOUSE_ID="internal-${GATEWAY_ID}"
case "${LIGHTHOUSE_ID}" in
  '' | *[!A-Za-z0-9._:-]*)
    die "LIGHTHOUSE_ID 只允许 [A-Za-z0-9._:-]（与中心登记校验同口径）：'${LIGHTHOUSE_ID}'"
    ;;
esac

# 灯塔侧网段（可选）：现场 `LIGHT_NETWORK_CIDR` 优先；否则从**宿主**默认路由网卡取 IPv4 CIDR 初值。
# 不能在容器内自动猜（容器看到的是 docker bridge）；取不到就留空（不渲染 [vantage].network）。
normalize_cidr() {
  local raw="$1"
  python3 - "${raw}" <<'PY'
import ipaddress, sys
try:
    print(ipaddress.ip_interface(sys.argv[1]).network)
except Exception:
    sys.exit(1)
PY
}
resolve_network_cidr() {
  local raw="${LIGHT_NETWORK_CIDR:-}" iface=""
  if [ -z "${raw}" ]; then
    iface="$(ip -4 route show default 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "dev") { print $(i + 1); exit }}' || true)"
    if [ -n "${iface}" ]; then
      raw="$(ip -4 addr show dev "${iface}" 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "inet") { print $(i + 1); exit }}' || true)"
    fi
  fi
  [ -n "${raw}" ] || return 0
  normalize_cidr "${raw}"
}
REQUESTED_NETWORK_CIDR="${LIGHT_NETWORK_CIDR:-}"
if ! LIGHT_NETWORK_CIDR="$(resolve_network_cidr)"; then
  die "LIGHT_NETWORK_CIDR 不是合法 CIDR：'${REQUESTED_NETWORK_CIDR:-（宿主默认路由自动探测）}'"
fi
LIGHT_NETWORK_CIDR_SET=false
[ -n "${LIGHT_NETWORK_CIDR}" ] && LIGHT_NETWORK_CIDR_SET=true

# 租户 ID：取网关归属（[agent].tenant_id）。
# 它**必须**等于本栈网关签发的 agent 证书 URI SAN 的 tenant 段（agent 注册时由网关填）。
TENANT_ID=""
if [ -z "${TENANT_ID}" ]; then
  PUB_FILE="${GATEWAY_IDENTITY}/public/wist-gateway-pub.toml"
  # 用函数包一层 heredoc：macOS 自带的 bash 3.2 在 `$(... <<'PY' ...)` 里会把 heredoc
  # 正文当普通命令解析（引号报 unexpected EOF），顶层函数就没这个问题。
  tenant_from_pub() {
    python3 - "$1" <<'PY'
import re, sys

section = None
try:
    text = open(sys.argv[1], encoding="utf-8").read()
except OSError:
    sys.exit(0)
for raw in text.splitlines():
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    match = re.match(r"^\[([^\]]+)\]$", line)
    if match:
        section = match.group(1).strip()
        continue
    if section == "agent":
        match = re.match(r'^tenant_id\s*=\s*["\']?([^"\']+)["\']?\s*$', line)
        if match:
            print(match.group(1).strip())
            break
PY
  }
  if [ -f "${PUB_FILE}" ]; then
    TENANT_ID="$(tenant_from_pub "${PUB_FILE}")"
  fi
fi
[ -n "${TENANT_ID}" ] ||
  die "推不出 lighthouse 的 tenant_id：请在 ${GATEWAY_IDENTITY}/public/wist-gateway-pub.toml 的 [agent] 段写 tenant_id"

# 中心地址：跟随 gwlinkd 接入的中心（现场态 .env 优先）。
CENTER_ENDPOINT="$(site_state_value GWLINKD_CENTER_ENDPOINT)"
[ -n "${CENTER_ENDPOINT}" ] || CENTER_ENDPOINT="${GWLINKD_CENTER_ENDPOINT:-}"

# 对外报到地址（agentd 关联灯塔用）：按站点域名 + 宿主端口拼。
PUBLIC_ENDPOINT="https://${WEB_DOMAIN}:${API_PORT}"

# ── 身份：网关 CA / agent CA 就绪才生成 ─────────────────────────────────────
CA_CRT="${GATEWAY_IDENTITY}/public/gateway-ca.crt.pem"
CA_KEY="${GATEWAY_IDENTITY}/private/gateway-ca.key.pem"
AGENT_CA="${GATEWAY_IDENTITY}/public/agent-ca.crt.pem"
CERT_DAYS="${CERT_DAYS:-397}"

mkdir -p "${IDENTITY}"
IDENTITY_ENABLED=false
if [ -f "${CA_CRT}" ] && [ -f "${CA_KEY}" ] && [ -f "${AGENT_CA}" ]; then
  IDENTITY_ENABLED=true
else
  note "note: 网关 CA / agent CA 尚未就绪（先跑 scripts/init-gateway.sh）；不渲染 [identity]（agent 认领会被拒）"
fi

# ── 权限契约（与 init-gwlinkd-pub.sh 的 trust 投影同口径）──────────────────
# 只读挂载：Linux 上 `gops sys perms` 期望 0640 / 属组容器 gid 999（目录 2750）；
# macOS / OrbStack 没有 perms，容器经 userns 映射按宿主账号读 —— 公开文件 0644、私钥 0600。
CONTAINER_GID=999
ON_LINUX=0
[ "$(uname -s)" = "Linux" ] && ON_LINUX=1

align_dir() {
  if [ "${ON_LINUX}" = 1 ]; then
    chgrp "${CONTAINER_GID}" "$1" 2>/dev/null ||
      echo "  [WARN] 无法把 $1 的属组设为 ${CONTAINER_GID}（部署账号不在该组？）" >&2
    chmod 2750 "$1" 2>/dev/null || true
  else
    chmod 0755 "$1" 2>/dev/null || true
  fi
}
align_public() {
  if [ "${ON_LINUX}" = 1 ]; then
    chgrp "${CONTAINER_GID}" "$1" 2>/dev/null || true
    chmod 0640 "$1" 2>/dev/null || true
  else
    chmod 0644 "$1" 2>/dev/null || true
  fi
}
align_private() {
  if [ "${ON_LINUX}" = 1 ]; then
    chgrp "${CONTAINER_GID}" "$1" 2>/dev/null || true
    chmod 0640 "$1" 2>/dev/null || true
  else
    chmod 0600 "$1" 2>/dev/null || true
  fi
}

align_dir "${IDENTITY}"

# ── 对外地址的主机部分（可能不是 WEB_DOMAIN，需要进证书 SAN）──────────────────
PUBLIC_HOST=""
public_host_from_url() {
  python3 - "$1" <<'PY'
import sys
from urllib.parse import urlparse

try:
    parsed = urlparse(sys.argv[1])
except ValueError:
    sys.exit(0)
host = parsed.hostname or ""
print(host)
PY
}
PUBLIC_HOST="$(public_host_from_url "${PUBLIC_ENDPOINT}")"
if [ -n "${PUBLIC_HOST}" ]; then
  note "灯塔对外地址：${PUBLIC_ENDPOINT}（host=${PUBLIC_HOST}）"
fi

# 主机名是 IP 还是域名（证书 SAN 的条目类型要分开：`IP:` 不能写 `DNS:`）。
host_kind() {
  case "$1" in
    *[!0-9.]*)
      case "$1" in
        *:*) printf 'ip' ;;
        *) printf 'dns' ;;
      esac
      ;;
    *) printf 'ip' ;;
  esac
}

# 证书 SAN 是否已含指定 IP（0=含 1=不含 2=读不出）。
san_has_ip() { # $1=证书路径 $2=IP
  local text entries ip
  if ! text="$(openssl x509 -in "$1" -noout -text 2>/dev/null)"; then
    return 2
  fi
  entries="$(printf '%s\n' "${text}" | tr ',' '\n' |
    sed -n 's/^[[:space:]]*IP Address:[[:space:]]*//p' | awk '{print $1}')"
  while IFS= read -r ip; do
    [ -n "${ip}" ] || continue
    [ "${ip}" = "$2" ] && return 0
  done <<<"${entries}"
  return 1
}

# ── 服务端叶证书：网关 CA 签发，SAN 覆盖 WEB_DOMAIN / localhost / 127.0.0.1 / 对外 host ──
TLS_CRT="${IDENTITY}/server.crt.pem"
TLS_KEY="${IDENTITY}/server.key.pem"

if [ "${IDENTITY_ENABLED}" = true ]; then
  leaf_ok=0
  if [ -f "${TLS_CRT}" ] && [ -f "${TLS_KEY}" ] &&
    openssl verify -CAfile "${CA_CRT}" "${TLS_CRT}" >/dev/null 2>&1; then
    ok=1
    for name in "${WEB_DOMAIN}" localhost; do
      san_rc=0
      case "$(host_kind "${name}")" in
        ip) san_has_ip "${TLS_CRT}" "${name}" || san_rc=$? ;;
        *) wist_san_covers_domain "${TLS_CRT}" "${name}" || san_rc=$? ;;
      esac
      [ "${san_rc}" = 0 ] || ok=0
    done
    cert_text="$(openssl x509 -in "${TLS_CRT}" -noout -text 2>/dev/null || true)"
    case "${cert_text}" in
      *"IP Address:127.0.0.1"*) ;;
      *) ok=0 ;;
    esac
    if [ -n "${PUBLIC_HOST}" ] && [ "${PUBLIC_HOST}" != "${WEB_DOMAIN}" ] &&
      [ "${PUBLIC_HOST}" != "localhost" ] && [ "${PUBLIC_HOST}" != "127.0.0.1" ]; then
      case "$(host_kind "${PUBLIC_HOST}")" in
        dns)
          san_rc=0
          wist_san_covers_domain "${TLS_CRT}" "${PUBLIC_HOST}" || san_rc=$?
          [ "${san_rc}" = 0 ] || ok=0
          ;;
        ip)
          san_rc=0
          san_has_ip "${TLS_CRT}" "${PUBLIC_HOST}" || san_rc=$?
          [ "${san_rc}" = 0 ] || ok=0
          ;;
      esac
    fi
    [ "${ok}" = 1 ] && leaf_ok=1
  fi
  if [ "${leaf_ok}" = 1 ]; then
    note "灯塔叶证书已由网关 CA 签发且 SAN 覆盖站点域名，跳过：${TLS_CRT}"
  else
    if [ -f "${TLS_CRT}" ]; then
      note "已有灯塔叶证书与网关 CA 不对应或缺 SAN 域名，重签"
    fi
    if [ ! -f "${TLS_KEY}" ]; then
      openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "${TLS_KEY}" >/dev/null 2>&1
      chmod 600 "${TLS_KEY}"
    fi
    case "$(host_kind "${WEB_DOMAIN}")" in
      ip) san_list="IP:${WEB_DOMAIN},DNS:localhost,IP:127.0.0.1" ;;
      *) san_list="DNS:${WEB_DOMAIN},DNS:localhost,IP:127.0.0.1" ;;
    esac
    if [ -n "${PUBLIC_HOST}" ] && [ "${PUBLIC_HOST}" != "${WEB_DOMAIN}" ] &&
      [ "${PUBLIC_HOST}" != "localhost" ] && [ "${PUBLIC_HOST}" != "127.0.0.1" ]; then
      case "$(host_kind "${PUBLIC_HOST}")" in
        dns) san_list="${san_list},DNS:${PUBLIC_HOST}" ;;
        ip) san_list="${san_list},IP:${PUBLIC_HOST}" ;;
      esac
    fi
    ext="$(mktemp "${IDENTITY}/.leaf.ext.XXXXXX")"
    csr="$(mktemp "${IDENTITY}/.leaf.csr.XXXXXX")"
    cat >"${ext}" <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=${san_list}
EOF
    openssl req -new -key "${TLS_KEY}" -out "${csr}" -subj "/CN=${WEB_DOMAIN}" >/dev/null 2>&1
    openssl x509 -req -in "${csr}" -CA "${CA_CRT}" -CAkey "${CA_KEY}" \
      -CAserial "${GATEWAY_IDENTITY}/private/gateway-ca.crt.srl" -CAcreateserial \
      -out "${TLS_CRT}" -days "${CERT_DAYS}" -sha384 -extfile "${ext}" >/dev/null 2>&1
    rm -f "${csr}" "${ext}"
    note "已用网关 CA 签发灯塔叶证书：${TLS_CRT}（SAN: ${san_list}）"
  fi
  align_public "${TLS_CRT}"
  align_private "${TLS_KEY}"

  # ── 投影：agent CA / 网关 CA（公开）────────────────────────────────────────
  project_public() { # src dst
    local src="$1" dst="$2"
    if [ -f "${dst}" ] && cmp -s "${src}" "${dst}"; then
      align_public "${dst}"
    else
      cp -f "${src}" "${dst}"
      align_public "${dst}"
      note "已投影：${dst} <- ${src}"
    fi
  }
  project_public "${AGENT_CA}" "${IDENTITY}/tenant-agent-ca.pem"
  project_public "${CA_CRT}" "${IDENTITY}/server-ca.pem"
fi

# ── 投影：中心身份（gwlinkd 节点身份与中心信任锚；有则投影，无则清旧）────────
project_optional() { # src dst kind(private|public)
  local src="$1" dst="$2" kind="$3"
  if [ -f "${src}" ] && grep -q . "${src}"; then
    if [ -f "${dst}" ] && cmp -s "${src}" "${dst}"; then
      "${kind}" "${dst}"
    else
      cp -f "${src}" "${dst}"
      "${kind}" "${dst}"
      note "已投影：${dst} <- ${src}"
    fi
    return 0
  fi
  if [ -f "${dst}" ]; then
    rm -f "${dst}"
    note "源缺失，已移除旧投影：${dst}"
  fi
  return 1
}

center_cred_projected=false
CENTER_CRED_EXISTS=false
CRED_SRC="${GWLINKD_DIR}/credential.json"
CRED_DST="${IDENTITY}/center-credential.json"
if [ -f "${CRED_SRC}" ]; then
  CENTER_CRED_EXISTS=true
  if [ -r "${CRED_SRC}" ]; then
    if project_optional "${CRED_SRC}" "${CRED_DST}" align_private; then
      center_cred_projected=true
    fi
  else
    # gwlinkd 以 root 写 credential.json（0600）：部署账号读不到就无法投影。
    # 新版 gwlinkd 会把这张凭据写成「所在目录属组可读（0640 + 属组 = identity_dir 的组）」，
    # deploy / updater 账号即可读。不能硬失败：localize 不应因此把整栈拦住。
    note "note: ${CRED_SRC} 不可读（属主 root 0600）；需 gwlinkd 把它置为 identity_dir 属组可读（0640）后重新 localize"
  fi
else
  if [ -f "${CRED_DST}" ]; then
    rm -f "${CRED_DST}"
    note "源缺失，已移除旧投影：${CRED_DST}"
  fi
fi
center_ca_projected=false
CA_SRC="${GWLINKD_DIR}/control-center.pem"
CA_DST="${IDENTITY}/control-center.pem"
if project_optional "${CA_SRC}" "${CA_DST}" align_public; then
  center_ca_projected=true
fi
# 中心 CA-G 根：「证书下发」由 gwlinkd 落到 identity/gwlinkd/gateway-client-ca.pem（已存在则投影）。
# 源缺失时不删旧投影：它可能是人工投放的（与 control-center 的「源缺失清旧」不同）。
CA_G_SRC="${GWLINKD_DIR}/gateway-client-ca.pem"
CA_G_DST="${IDENTITY}/gateway-client-ca.pem"
if [ -f "${CA_G_SRC}" ] && grep -q . "${CA_G_SRC}"; then
  if [ -f "${CA_G_DST}" ] && cmp -s "${CA_G_SRC}" "${CA_G_DST}"; then
    align_public "${CA_G_DST}"
  else
    cp -f "${CA_G_SRC}" "${CA_G_DST}"
    align_public "${CA_G_DST}"
    note "已投影：${CA_G_DST} <- ${CA_G_SRC}"
  fi
fi

CENTER_ENABLED=false
if [ -n "${CENTER_ENDPOINT}" ]; then
  CENTER_ENABLED=true
  if [ "${center_cred_projected}" = false ] && [ "${CENTER_CRED_EXISTS}" = false ]; then
    note "note: 中心地址已就绪，但 ${GWLINKD_DIR}/credential.json 尚未生成（gwlinkd 接入中心后才有）；[center] 先渲染，灯塔进程会重试到身份文件出现（下次 localize 后生效）"
  fi
else
  note "note: 推不出中心地址（GWLINKD_CENTER_ENDPOINT 为空）；不渲染 [center]（办公灯塔不会向中心拉许可）"
fi

# ── 渲染值（gx.tpl 的输入；原子写 + 内容不变不碰 mtime）──────────────────────
CENTER_PUBLIC_CA_SET=false
[ -f "${IDENTITY}/server-ca.pem" ] && CENTER_PUBLIC_CA_SET=true
mkdir -p "${CONFIG_DIR}"
python3 - "${VALUE_JSON}" \
  "${PUBLIC_ENDPOINT}" "${LIGHTHOUSE_ID}" "${VANTAGE_KIND}" \
  "${LIGHT_NETWORK_CIDR}" "${LIGHT_NETWORK_CIDR_SET}" \
  "${IDENTITY_ENABLED}" "${TENANT_ID}" \
  "${CENTER_ENABLED}" "${CENTER_ENDPOINT}" "${center_ca_projected}" \
  "${POLL_INTERVAL}" "${REGISTER_ON_START}" "${CENTER_PUBLIC_CA_SET}" <<'PY'
import json, os, sys, tempfile

path = sys.argv[1]
(
    public_endpoint,
    lighthouse_id,
    vantage_kind,
    light_network,
    light_network_set,
    identity_enabled,
    tenant_id,
    center_enabled,
    center_endpoint,
    center_ca_file,
    poll_interval,
    register_on_start,
    center_public_ca_set,
) = sys.argv[2:15]

value = {
    "public_base_url": public_endpoint,
    "vantage_id": lighthouse_id,
    "vantage_kind": vantage_kind,
    "light_network": light_network,
    "light_network_set": light_network_set == "true",
    "identity_enabled": identity_enabled == "true",
    "tenant_id": tenant_id,
    "center_enabled": center_enabled == "true",
    "center_endpoint": center_endpoint,
    "center_ca_file": center_ca_file == "true",
    "center_poll_interval_seconds": int(poll_interval),
    "center_register_on_start": register_on_start == "true",
    "center_public_endpoint": public_endpoint,
    "center_public_ca_set": center_public_ca_set == "true",
}
text = json.dumps(value, ensure_ascii=False, indent=2) + "\n"
if os.path.exists(path) and open(path, encoding="utf-8").read() == text:
    print(f"  渲染值与当前一致，跳过：{path}")
    sys.exit(0)
directory = os.path.dirname(os.path.abspath(path))
os.makedirs(directory, exist_ok=True)
fd, tmp = tempfile.mkstemp(dir=directory, prefix=".light-value-", suffix=".json")
with os.fdopen(fd, "w", encoding="utf-8") as handle:
    handle.write(text)
os.chmod(tmp, 0o644)
os.replace(tmp, path)
print(f"  已写渲染值：{path}（vantage_id={lighthouse_id} kind={vantage_kind} center={center_enabled} identity={identity_enabled}）")
PY
