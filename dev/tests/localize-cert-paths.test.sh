#!/usr/bin/env bash
# 回归测试：localize 的证书备料脚本必须在**守护进程的 PATH** 下工作，而不是交互式 shell 的。
#
# 事故背景（2026-10-23，升级 v0.2.5-alpha 失败并回滚）：
#   `init-gateway.sh` 打完两行 CA note 后**静默退 1**，stderr 空白。根因不是证书逻辑，
#   而是 `openssl x509 -ext subjectAltName` —— 那是 OpenSSL 1.1.1 才有的选项，macOS 自带的
#   `/usr/bin/openssl` 是 LibreSSL，**不认**。手工排查时 `openssl` 解析到 Homebrew 的那份
#   （PATH 里 /opt/homebrew/bin 在前）所以「手工跑得过」；而升级流程由 gwlinkd 派生，
#   它的 PATH 里没有 Homebrew 目录 → 解析到 LibreSSL → 管道在 `set -e` + `pipefail` 下退出，
#   `2>/dev/null` 把原因一起吞掉。
#
# 所以这里**所有 case 都用最小 PATH**（≈ launchd/systemd 给守护进程的那份）跑：
#   /usr/bin:/bin:/usr/sbin:/sbin
# 钉住的行为：
#   1. 新装能建出 CA（CA:TRUE 真的生效）+ 叶（由该 CA 签发），exit 0；
#   2. SAN 覆盖域名 → **不重签**（证书 sha256 不变，幂等）；
#   3. 换域名 / 只是子串 / 通配不覆盖两层 → 重签，且 **CA 不变**（锚稳定）；
#   4. 通配 `*.a.b` 覆盖一层（`x.a.b` 命中，`x.y.a.b` 不命中）；
#   5. 证书文件损坏 / 读不出 SAN → 重签（幂等），**不静默退 1**；
#   6. 包不完整（缺 scripts/lib/tls-san.sh）/ 找不到 openssl → **明确报错**，不是空 stderr。
#
#   dev/tests/localize-cert-paths.test.sh
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
for f in scripts/init-gateway.sh scripts/init-web-tls.sh scripts/lib/tls-san.sh; do
  [[ -f "${STACK_ROOT}/${f}" ]] || { echo "找不到 ${STACK_ROOT}/${f}" >&2; exit 1; }
done

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT INT TERM

# 守护进程的 PATH：不含 /opt/homebrew/bin、不含 ~/bin。
MIN_PATH="/usr/bin:/bin:/usr/sbin:/sbin"

sha() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | cut -d' ' -f1
  else
    sha256sum "$1" | cut -d' ' -f1
  fi
}

mk_stack() { # $1=栈根
  local d="$1"
  mkdir -p "${d}/scripts/lib" "${d}/configs/gateway" "${d}/.wist" "${d}/identity"
  cp "${STACK_ROOT}/scripts/init-gateway.sh" "${d}/scripts/"
  cp "${STACK_ROOT}/scripts/init-web-tls.sh" "${d}/scripts/"
  cp "${STACK_ROOT}/scripts/lib/tls-san.sh" "${d}/scripts/lib/"
}

# 在最小 PATH 下跑一个脚本，输出合并到 stdout。
run_min() { # $1=栈根  $2=域名  $3...=脚本与参数
  local d="$1" domain="$2"
  shift 2
  ( cd "${d}" && env -i HOME="${HOME}" PATH="${MIN_PATH}" WEB_DOMAIN="${domain}" "$@" 2>&1 )
}

run_gw() { # $1=栈根  $2=WEB_DOMAIN
  run_min "$1" "$2" bash ./scripts/init-gateway.sh configs/gateway
}

run_web() { # $1=栈根  $2=域名
  local d="$1"
  shift
  ( cd "${d}" && env -i HOME="${HOME}" PATH="${MIN_PATH}" bash ./scripts/init-web-tls.sh "$@" identity/web 2>&1 )
}

san_text() { # $1=证书
  env -i PATH="${MIN_PATH}" openssl x509 -in "$1" -noout -text
}

set +e
fail=0
chk() { if [[ "$2" == "$3" ]]; then echo "  [OK]   $1"; else echo "  [FAIL] $1（期望 ${2}，实际 ${3}）"; fail=1; fi; }
has() { case "$2" in *"$1"*) echo "  [OK]   $3" ;; *) echo "  [FAIL] $3：$2"; fail=1 ;; esac; }
hasnt() { case "$2" in *"$1"*) echo "  [FAIL] $3：$2"; fail=1 ;; *) echo "  [OK]   $3" ;; esac; }

echo "== 0) 最小 PATH 下解析到的 openssl（记录用，差异就是事故来源）=="
env -i PATH="${MIN_PATH}" sh -c 'command -v openssl; openssl version' | sed 's/^/  /'

echo "== 1) 新装：建 CA + 叶，退出码 0 =="
S="${TMP}/fresh"
mk_stack "${S}"
out="$(run_gw "${S}" "gw.example.test")"; rc=$?
chk "新装 exit 0" "0" "${rc}"
CA="${S}/identity/gateway/public/gateway-ca.crt.pem"
CRT="${S}/identity/gateway/public/admin-tls.crt.pem"
DP_CRT="${S}/identity/data-plane/public/data-plane-tls.crt.pem"
DP_KEY="${S}/identity/data-plane/private/data-plane-tls.key.pem"
WA_CRT="${S}/identity/wparse-admin/public/wparse-admin-tls.crt.pem"
WA_KEY="${S}/identity/wparse-admin/private/wparse-admin-tls.key.pem"
has "已建网关 CA" "${out}" "建出了网关 CA"
has "已用 CA 签发网关叶证书" "${out}" "签出了叶证书"
has "CA:TRUE" "$(san_text "${CA}")" "CA 证书带 basicConstraints CA:TRUE（-addext 真的生效）"
chk "网关 CA 只有一份 Basic Constraints" "1" "$(san_text "${CA}" | grep -c 'Basic Constraints' || true)"
chk "agent CA 只有一份 Basic Constraints" "1" "$(san_text "${S}/identity/gateway/public/agent-ca.crt.pem" | grep -c 'Basic Constraints' || true)"
env -i PATH="${MIN_PATH}" openssl verify -CAfile "${CA}" "${CRT}" >/dev/null 2>&1
chk "叶由该 CA 签发" "0" "$?"
chk "数据面独立叶证书已生成" "1" "$([[ -f "${DP_CRT}" && -f "${DP_KEY}" ]] && echo 1 || echo 0)"
env -i PATH="${MIN_PATH}" openssl verify -CAfile "${CA}" "${DP_CRT}" >/dev/null 2>&1
chk "数据面叶由同一 CA 签发" "0" "$?"
DP_TEXT="$(san_text "${DP_CRT}")"
has "DNS:wparse" "${DP_TEXT}" "数据面叶 SAN 含 wparse"
hasnt "DNS:gw.example.test" "${DP_TEXT}" "数据面叶 SAN 不含站点域名（不能冒充控制面）"
hasnt "DNS:localhost" "${DP_TEXT}" "数据面叶不额外带 localhost SAN"
hasnt "IP Address:127.0.0.1" "${DP_TEXT}" "数据面叶不带宽泛 IP SAN"
has "TLS Web Server Authentication" "${DP_TEXT}" "数据面叶 EKU=serverAuth"
chk "数据面私钥独立于 admin-tls 私钥" "1" "$([[ "$(sha "${DP_KEY}")" != "$(sha "${S}/identity/gateway/private/admin-tls.key.pem")" ]] && echo 1 || echo 0)"
chk "wparse 管理面独立叶证书已生成" "1" "$([[ -f "${WA_CRT}" && -f "${WA_KEY}" ]] && echo 1 || echo 0)"
env -i PATH="${MIN_PATH}" openssl verify -CAfile "${CA}" "${WA_CRT}" >/dev/null 2>&1
chk "wparse 管理面叶由同一 CA 签发" "0" "$?"
WA_TEXT="$(san_text "${WA_CRT}")"
has "IP Address:127.0.0.1" "${WA_TEXT}" "wparse 管理面叶 SAN 含 127.0.0.1"
has "DNS:localhost" "${WA_TEXT}" "wparse 管理面叶 SAN 含 localhost"
hasnt "DNS:gw.example.test" "${WA_TEXT}" "wparse 管理面叶 SAN 不含站点域名"
has "TLS Web Server Authentication" "${WA_TEXT}" "wparse 管理面叶 EKU=serverAuth"
chk "wparse 管理面私钥独立于 admin-tls / data-plane" "1" "$([[ "$(sha "${WA_KEY}")" != "$(sha "${S}/identity/gateway/private/admin-tls.key.pem")" && "$(sha "${WA_KEY}")" != "$(sha "${DP_KEY}")" ]] && echo 1 || echo 0)"
chk "新装 value.json 已生成" "1" "$([[ -f "${S}/configs/gateway/wist-gateway.value.json" ]] && echo 1 || echo 0)"
chk "新装 admin_token 已生成" "1" "$([[ -s "${S}/.wist/sec-value.yml" ]] && echo 1 || echo 0)"

echo "== 1b) agent CA CSR：P-384 密钥必须用 SHA-384 签（否则中心签出坏中间证书）=="
CSR="${S}/identity/gateway/public/agent-ca.csr.pem"
AGENT_KEY="${S}/identity/gateway/private/agent-ca.key.pem"
chk "agent CA CSR 已生成" "1" "$([[ -f "${CSR}" ]] && echo 1 || echo 0)"
csr_sig() { env -i PATH="${MIN_PATH}" openssl req -in "$1" -noout -text 2>/dev/null | grep 'Signature Algorithm' || true; }
has "SHA384" "$(csr_sig "${CSR}")" "新装 agent CA CSR 用 SHA-384 签"
csr_good="$(sha "${CSR}")"
out="$(run_gw "${S}" "gw.example.test")"; rc=$?
chk "已有合规 CSR 重跑 exit 0" "0" "${rc}"
chk "已有合规 CSR 不重写（幂等）" "${csr_good}" "$(sha "${CSR}")"
# 存量坏 CSR：P-384 密钥 + 默认 SHA-256 签 → 重跑 localize 必须自动重建为 SHA384。
env -i PATH="${MIN_PATH}" openssl req -new -key "${AGENT_KEY}" -subj "/CN=Wist Agent CA" -out "${CSR}" >/dev/null 2>&1
has "SHA256" "$(csr_sig "${CSR}")" "坏 CSR 已注入（SHA256）"
out="$(run_gw "${S}" "gw.example.test")"; rc=$?
chk "坏 CSR 重跑 exit 0" "0" "${rc}"
has "SHA384" "$(csr_sig "${CSR}")" "坏 CSR 自动重建为 SHA384"

echo "== 2) SAN 覆盖域名 → 不重签（幂等）=="
before="$(sha "${CRT}")"
dp_before="$(sha "${DP_CRT}")"
wa_before="$(sha "${WA_CRT}")"
out="$(run_gw "${S}" "gw.example.test")"; rc=$?
chk "同域名 exit 0" "0" "${rc}"
has "跳过" "${out}" "明确说了跳过"
chk "证书未被重签（sha256 不变）" "${before}" "$(sha "${CRT}")"
chk "数据面证书未被重签（幂等）" "${dp_before}" "$(sha "${DP_CRT}")"
chk "wparse 管理面证书未被重签（幂等）" "${wa_before}" "$(sha "${WA_CRT}")"

echo "== 3) 换域名 → 重签，且 CA 不变（锚稳定）=="
ca_before="$(sha "${CA}")"
out="$(run_gw "${S}" "gw2.example.test")"; rc=$?
chk "换域名 exit 0" "0" "${rc}"
chk "证书已重签" "1" "$([[ "${before}" != "$(sha "${CRT}")" ]] && echo 1 || echo 0)"
has "DNS:gw2.example.test" "$(san_text "${CRT}")" "新 SAN 含新域名"
has "DNS:localhost" "$(san_text "${CRT}")" "新 SAN 保留 localhost"
has "IP Address:127.0.0.1" "$(san_text "${CRT}")" "新 SAN 保留 127.0.0.1"
chk "数据面叶不随域名重签（SAN 只含 wparse）" "${dp_before}" "$(sha "${DP_CRT}")"
chk "wparse 管理面叶不随域名重签" "${wa_before}" "$(sha "${WA_CRT}")"
chk "CA 未被重生成" "${ca_before}" "$(sha "${CA}")"

# 旧版数据面证书（SAN 含域名+wparse）必须重签成只含 wparse。
S_DP="${TMP}/dp-legacy"
mk_stack "${S_DP}"
run_gw "${S_DP}" "gw.example.test" >/dev/null 2>&1
DP_CRT_LEGACY="${S_DP}/identity/data-plane/public/data-plane-tls.crt.pem"
cp -f "${S_DP}/identity/gateway/public/admin-tls.crt.pem" "${DP_CRT_LEGACY}"
out="$(run_gw "${S_DP}" "gw.example.test")"; rc=$?
chk "旧数据面 SAN 重签 exit 0" "0" "${rc}"
has "SAN 不是只含 wparse" "${out}" "识别为旧 SAN 并重签"
DP_LEGACY_TEXT="$(san_text "${DP_CRT_LEGACY}")"
has "DNS:wparse" "${DP_LEGACY_TEXT}" "重签后数据面叶含 wparse"
hasnt "DNS:gw.example.test" "${DP_LEGACY_TEXT}" "重签后数据面叶去掉站点域名"

echo "== 4) 子串不算覆盖：SAN 为 gw.example.test.evil.net 时必须重签 =="
S2="${TMP}/substr"
mk_stack "${S2}"
run_gw "${S2}" "gw.example.test.evil.net" >/dev/null 2>&1
CRT2="${S2}/identity/gateway/public/admin-tls.crt.pem"
before="$(sha "${CRT2}")"
out="$(run_gw "${S2}" "gw.example.test")"; rc=$?
chk "子串场景 exit 0" "0" "${rc}"
has "重签" "${out}" "判为不覆盖并重签"
chk "证书已重签" "1" "$([[ "${before}" != "$(sha "${CRT2}")" ]] && echo 1 || echo 0)"
has "DNS:gw.example.test" "$(san_text "${CRT2}")" "新 SAN 精确等于目标域名"

echo "== 5) 通配只覆盖一层：*.example.test 命中 gw.example.test，不命中 a.b.example.test =="
S3="${TMP}/wildcard"
mk_stack "${S3}"
run_gw "${S3}" "*.example.test" >/dev/null 2>&1
CRT3="${S3}/identity/gateway/public/admin-tls.crt.pem"
has "DNS:*.example.test" "$(san_text "${CRT3}")" "已造出通配叶证书"
before="$(sha "${CRT3}")"
out="$(run_gw "${S3}" "gw.example.test")"; rc=$?
chk "通配覆盖一层 exit 0" "0" "${rc}"
has "跳过" "${out}" "通配覆盖一层 → 跳过"
chk "证书未被重签" "${before}" "$(sha "${CRT3}")"
out="$(run_gw "${S3}" "a.b.example.test")"; rc=$?
chk "跨两层 exit 0" "0" "${rc}"
chk "跨两层必须重签" "1" "$([[ "${before}" != "$(sha "${CRT3}")" ]] && echo 1 || echo 0)"

echo "== 6) 证书损坏 → 重签而不是静默退 1 =="
S4="${TMP}/broken"
mk_stack "${S4}"
run_gw "${S4}" "gw.example.test" >/dev/null 2>&1
printf 'not a certificate\n' >"${S4}/identity/gateway/public/admin-tls.crt.pem"
out="$(run_gw "${S4}" "gw.example.test")"; rc=$?
chk "损坏证书 exit 0" "0" "${rc}"
has "重签" "${out}" "识别为不可用并重签"
env -i PATH="${MIN_PATH}" openssl x509 -in "${S4}/identity/gateway/public/admin-tls.crt.pem" -noout -text >/dev/null 2>&1
chk "重签后的证书可解析" "0" "$?"

echo "== 7) 包不完整（缺 lib）→ 明确报错 =="
S5="${TMP}/nolib"
mk_stack "${S5}"
rm -f "${S5}/scripts/lib/tls-san.sh"
out="$(run_gw "${S5}" "gw.example.test")"; rc=$?
chk "缺 lib exit 1" "1" "${rc}"
has "安装包不完整" "${out}" "报错点明包不完整"
hasnt "复用已有 CA" "${out}" "不会先干一半活再死"

echo "== 8) 找不到 openssl → 明确报错 =="
S6="${TMP}/noopenssl"
mk_stack "${S6}"
# 造一个「除 openssl 外都有」的 PATH：直接从 /usr/bin、/bin 链过去（注意 /usr/bin 里
# 目录/特殊文件不多，链不过去的忽略）。不能直接空 PATH —— 那样连 bash/mkdir 都找不到，
# 报出来的错就不是脚本自己的判定了。
BIN="${TMP}/bin-nossl"
mkdir -p "${BIN}"
for d in /usr/bin /bin; do
  for f in "${d}"/*; do
    if [[ "${f##*/}" == "openssl" ]]; then
      continue
    fi
    ln -sf "${f}" "${BIN}/" 2>/dev/null || true
  done
done
out="$( cd "${S6}" && env -i HOME="${HOME}" PATH="${BIN}" WEB_DOMAIN="gw.example.test" "$(command -v bash)" ./scripts/init-gateway.sh configs/gateway 2>&1 )"; rc=$?
chk "无 openssl exit 1" "1" "${rc}"
has "openssl" "${out}" "报错提到 openssl"

echo "== 9) web 证书脚本：与网关同口径（幂等 / 换域名重签 / 子串重签）=="
S7="${TMP}/web"
mk_stack "${S7}"
out="$(run_web "${S7}" "web.example.test")"; rc=$?
chk "web 首次 exit 0" "0" "${rc}"
WCRT="${S7}/identity/web/public/web-tls.crt.pem"
WCA="${S7}/identity/web/public/web-ca.crt.pem"
has "已用 web CA 签发叶证书" "${out}" "签出 web 叶证书"
chk "web CA 只有一份 Basic Constraints" "1" "$(san_text "${WCA}" | grep -c 'Basic Constraints' || true)"
env -i PATH="${MIN_PATH}" openssl verify -CAfile "${WCA}" "${WCRT}" >/dev/null 2>&1
chk "web 叶由 web CA 签发" "0" "$?"
before="$(sha "${WCRT}")"
out="$(run_web "${S7}" "web.example.test")"; rc=$?
chk "web 幂等 exit 0" "0" "${rc}"
has "跳过" "${out}" "web 叶证书跳过重签"
chk "web 证书未被重签" "${before}" "$(sha "${WCRT}")"
out="$(run_web "${S7}" "other.example.test")"; rc=$?
chk "web 换域名 exit 0" "0" "${rc}"
chk "web 证书已重签" "1" "$([[ "${before}" != "$(sha "${WCRT}")" ]] && echo 1 || echo 0)"
has "DNS:other.example.test" "$(san_text "${WCRT}")" "web 新 SAN 含新域名"

echo "== 10) 上送目标（AGENT_UPLINK_PORT）渲染值 =="
U="${TMP}/uplink"
mk_stack "${U}"
json_get() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2]))' "$1" "$2"; }
UV="${U}/configs/gateway/wist-gateway.value.json"
( cd "${U}" && env -i HOME="${HOME}" PATH="${MIN_PATH}" WEB_DOMAIN="gw.example.test" \
    AGENT_UPLINK_PORT=9443 \
    bash ./scripts/init-gateway.sh configs/gateway >/dev/null 2>&1 ); rc=$?
chk "上送渲染值：首跑 exit 0" "0" "${rc}"
chk "value.json 记录上送端口 9443" "9443" "$(json_get "${UV}" agent_uplink_port)"
( cd "${U}" && env -i HOME="${HOME}" PATH="${MIN_PATH}" WEB_DOMAIN="gw.example.test" \
    bash ./scripts/init-gateway.sh configs/gateway >/dev/null 2>&1 ); rc=$?
chk "上送渲染值：无变量重跑 exit 0" "0" "${rc}"
chk "无变量 → 默认端口 9000" "9000" "$(json_get "${UV}" agent_uplink_port)"
( cd "${U}" && env -i HOME="${HOME}" PATH="${MIN_PATH}" WEB_DOMAIN="gw.example.test" \
    AGENT_UPLINK_PORT=0 bash ./scripts/init-gateway.sh configs/gateway >"${TMP}/uplink-bad-port.out" 2>&1 ); rc=$?
chk "端口 0 → exit 2" "2" "${rc}"
has "AGENT_UPLINK_PORT" "$(cat "${TMP}/uplink-bad-port.out")" "报错提到 AGENT_UPLINK_PORT"

echo
if [[ "${fail}" == "0" ]]; then
  echo "全部通过"
else
  echo "存在失败项"
  exit 1
fi
