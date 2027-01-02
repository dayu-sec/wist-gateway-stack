#!/usr/bin/env bash
# 生成/复用网关运行所需的 **CA / 密钥 / 证书 / 渲染值**（纯宿主 openssl，不依赖 wist-gateway 二进制或镜像）。
#
# 身份模型（重要）：
#   本脚本建立**两把 CA**：
#     - **网关 CA**：网关的**叶证书由它签发**，agent 的信任锚 = 它
#       （wist-gateway.toml 的 agent.trust_bundle_file → identity/public/gateway-ca.crt.pem）。
#     - **agent CA**（identity/{public,private}/agent-ca.*）：专门签发 **agent 的客户端证书**（mTLS）。有了它，注册时
#       网关才会用 agent 交的 CSR 签一张客户端证书，agent 也就能在**换库/丢库后自动重建身份**。
#   两把分开：网关 CA 管「agent 信不信网关」，agent CA 管「网关信不信 agent」。
#   CA 私钥不可再生 —— 丢了：网关 CA = 换锚 = 全队 agent 重装；agent CA = agent 不能自动重建，
#   只能逐个重新注册。两把都要备份。
#
# 幂等：CA 一旦建立绝不重生成；叶证书仅在「缺失 / 与当前 CA 不对应 / SAN 不含域名」时重签。
#
# 用法：
#   scripts/init-gateway.sh [目标目录]        # 默认 configs/gateway
#
# 身份与资源：**证书/私钥**写**站点身份**（栈根 `identity/gateway/{public,private}`，dev/prod 共用）；
#   `configs/gateway/state/` 只剩每部署一份的 store 库（由网关运行时建），不在本脚本职责内。
# 生成物：
#   <栈根>/identity/gateway/public/gateway-ca.crt.pem           # 网关 CA 证书（锚；公开）
#   <栈根>/identity/gateway/private/gateway-ca.key.pem          # 网关 CA 私钥（**务必备份**）
#   <栈根>/identity/gateway/{public,private}/agent-ca.*.pem     # agent CA（签 agent 客户端证书；私钥务必备份）
#   <栈根>/identity/gateway/{public,private}/admin-tls.*.pem    # 网关控制面叶证书（CA 签；可轮换）
#   <栈根>/identity/data-plane/{public,private}/data-plane-tls.*.pem  # 数据面 9443 叶证书（独立私钥，只挂 wparse；SAN 只含 wparse）
#   <栈根>/identity/wparse-admin/{public,private}/wparse-admin-tls.*.pem  # wparse 管理面 19090 叶证书（独立私钥，只挂 wparse）
#   <dir>/wist-gateway.value.json                           # 渲染模板用的值（url / 报告目录 / 验签公钥）
#   <栈根>/.wist/sec-value.yml                                # 密钥文件：admin token（网关 `${SEC_ADMIN_TOKEN}` 的来源）
#
# 注意：**不生成** wist-gateway.toml —— 它由 localize 阶段流程从
#   sys/configs/gateway/wist-gateway.toml.tpl 渲染（gx.tpl）。
#
# 权限/属主：本脚本自己创建的东西按最小权限（私钥与值文件都是 600）；**放给容器的权限不在这里做**
#   —— 由 `gops sys perms --apply`（gops ≥ 2.7）统一对齐：属主=部署账号、属组=容器 gid 999、
#   读写挂载 0660/2770、只读挂载 0640/2750。单独跑本脚本后，记得再跑一次对齐，否则容器读不到私钥。
#   例外是 **密钥文件**：它的模式是 `sys-prj.yml: secrets.mode` 声明的（本栈 0640，容器靠属组读），
#   本脚本按声明写，**不猜容器 gid**（那是 `gops sys perms` / `gops sec fix` 的活）。
#
# 可覆盖 env：
#   WEB_DOMAIN          对外域名：证书 SAN 与 public_base_url 的 host（缺省时依次从已有 value.json、
#                       已有叶证书的 SAN 推断）
#   VICTORIA_METRICS_URL 网关查询观测后端的地址（写进 value.json，供模板渲染 victoria_metrics_url）。
#                       缺省 http://victoria-metrics:8428（发布态 = compose 服务名）。开发态
#                       （网关跑在宿主进程）要改成宿主可达地址，如 http://127.0.0.1:18429。
#   INVESTIGATION_REPORT_DIR  一次性调查报告目录（写进 value.json，供模板渲染 report_dir）。
#                       相对 = 相对网关的 [data_plane] work_dir（`/data-plane`）；缺省 data/out_dat。
#                       必须与数据面 sink 的落点一致（alpha 通道：out_dat，sink 不写 base）。
#   GATEWAY_MODE        部署模式：platform（平台模式，运营平台管理）/ self（自建模式，客户管理）。
#   AGENT_UPLINK_PORT  上送目标端口（写进 value.json 供渲染）。
#                       安装时决定，写进 value.json → 模板渲染 [deployment] mode；缺省 self。
#   CERT_DAYS           叶证书有效期天数（默认 397）
#   CA_DAYS             CA 有效期天数（默认 3650）
#   GATEWAY_CA_CRT / GATEWAY_CA_KEY   复用**外部 CA**（两者都提供才生效；用于既有 CA 或 KMS/HSM 导出的 CA）
#   AGENT_CA_CRT / AGENT_CA_KEY      复用**外部 agent CA**（同上，两者都提供才生效）
#   AGENT_CA_DAYS        agent CA 有效期天数（默认 3650）
set -euo pipefail

# `set -e` 的静默退出是排查的黑洞：脚本半途死掉、stderr 空白，日志里只剩下最后一行 note。
# 把这个黑洞堵上：任何未被 `if`/`&&` 接住的失败都把**行号**打到 stderr。
# 为什么用 $0 / $? 而不用中间变量：`$(basename "$0")` 是**命令替换**，
# 在同一个字符串里先展开它会把 `$?` 冲成 0（已实测），行号与退出码就都错了。
trap 'echo "$0 失败：第 ${LINENO} 行（退出码 $?）" >&2' ERR

DIR="${1:-configs/gateway}"
mkdir -p "$DIR"
DIR="$(cd "$DIR" && pwd)"
ROOT="$(cd "$DIR/../.." && pwd)"
SEC_DIR="$ROOT/.wist"
SEC_FILE="$SEC_DIR/sec-value.yml"
# 站点身份（dev/prod 共用）：证书/私钥放栈根 `identity/gateway/{public,private}`，**不进资源树**。
# `state/` 只剩每部署一份的 store 库（由网关运行时建），这里仅确保它存在。
IDENTITY="$ROOT/identity/gateway"
PUB="$IDENTITY/public"
PRIV="$IDENTITY/private"
STATE="$DIR/state"
mkdir -p "$PUB" "$PRIV" "$STATE"

CA_KEY="$PRIV/gateway-ca.key.pem"
CA_CRT="$PUB/gateway-ca.crt.pem"
TLS_CRT="$PUB/admin-tls.crt.pem"
TLS_KEY="$PRIV/admin-tls.key.pem"
# 数据面身份与 gateway 容器挂载的 identity/gateway 分开：网关容器看不到数据面私钥。
DATA_PLANE_IDENTITY="$ROOT/identity/data-plane"
DP_PUB="$DATA_PLANE_IDENTITY/public"
DP_PRIV="$DATA_PLANE_IDENTITY/private"
mkdir -p "$DP_PUB" "$DP_PRIV"
DP_TLS_CRT="$DP_PUB/data-plane-tls.crt.pem"
DP_TLS_KEY="$DP_PRIV/data-plane-tls.key.pem"
# wparse 管理面（19090）独立叶证书：不能用网关控制面 admin-tls，否则 wparse 被攻破即拿到
# 控制面服务端私钥。宿主 gwlinkd 走 https://127.0.0.1:<port> + gateway-ca，SAN 需含 127.0.0.1。
WPARSE_ADMIN_IDENTITY="$ROOT/identity/wparse-admin"
WA_PUB="$WPARSE_ADMIN_IDENTITY/public"
WA_PRIV="$WPARSE_ADMIN_IDENTITY/private"
mkdir -p "$WA_PUB" "$WA_PRIV"
WA_TLS_CRT="$WA_PUB/wparse-admin-tls.crt.pem"
WA_TLS_KEY="$WA_PRIV/wparse-admin-tls.key.pem"
VALUE_JSON="$DIR/wist-gateway.value.json"
CERT_DAYS="${CERT_DAYS:-397}"
CA_DAYS="${CA_DAYS:-3650}"
# 网关查询观测后端的地址：随运行形态（容器 / 宿主进程）而变，故进渲染值而非写死模板。
VM_URL="${VICTORIA_METRICS_URL:-http://victoria-metrics:8428}"
# 一次性调查报告目录：与数据面 sink 的落点同一份路径（相对 wparse 工作根）。
# 写进渲染值是为了让网关可覆盖，而不是在模板里再写一份字面量。
REPORT_DIR_VALUE="${INVESTIGATION_REPORT_DIR:-data/out_dat}"
# 允许录入/激活的知识包**成熟度**（网关 `[knowledge] allowed_maturity`，逗号分隔）。
# 两种写法都认，渲染前统一归一成 manifest 的规范值：
#   规范值 `stable` / `preview` / `experimental` / `unknown`；
#   通道名  `beta` = preview、`alpha` = experimental（打包侧 `-beta` / `-alpha` tag）。
# 默认只认 `stable` + `unknown`（`unknown` 给没有该字段的旧包）；测试站要装 `-alpha` 包时
# 把 `experimental`（或 `alpha`）加进来。写错值就地报错，别拖到网关启动才拒。
MATURITY_RAW="${KNOWLEDGE_ALLOWED_MATURITY:-stable,unknown}"
MATURITY_TOML="$(python3 - "$MATURITY_RAW" <<'PY'
import sys

# 归一只做在渲染侧：网关老版本不认 `alpha` / `beta`，写进 value.json 的永远是规范值。
canonical = {
    "stable": "stable",
    "preview": "preview",
    "experimental": "experimental",
    "unknown": "unknown",
    "beta": "preview",
    "alpha": "experimental",
}
items = [item.strip() for item in sys.argv[1].split(",") if item.strip()]
if not items:
    print("KNOWLEDGE_ALLOWED_MATURITY 不能为空（至少 stable）", file=sys.stderr)
    raise SystemExit(2)
bad = [item for item in items if item not in canonical]
if bad:
    print(
        f"KNOWLEDGE_ALLOWED_MATURITY 里有不认识的值：{bad}"
        "（只认 stable / preview（或 beta）/ experimental（或 alpha）/ unknown）",
        file=sys.stderr,
    )
    raise SystemExit(2)
# 别名与规范名可能混写（`beta,preview`），归一后去重。
seen = []
for item in items:
    value = canonical[item]
    if value not in seen:
        seen.append(value)
print(", ".join(f'"{item}"' for item in seen))
PY
)"
# JSON 写法需要的是**转义后的字符串**（TOML 片段里本身带双引号，直接塞进 JSON 会写坏值文件）。
MATURITY_JSON="$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$MATURITY_TOML")"

# 采集授权边界（网关 `[collection] allowed_source_roots`，逗号分隔的绝对路径根）。
# 形状写错在 localize 当场失败，不要拖到“页面填了目录、保存被拒”才发现；
# 与网关侧同一口径：**不收 `/`**（等于放开整个盘，审计上不可取）。
ROOTS_RAW="${ALLOWED_SOURCE_ROOTS:-/var/log,/data,/srv,/opt,/home/logs}"
ROOTS_TOML="$(python3 - "$ROOTS_RAW" <<'PY'
import sys

items = [item.strip().rstrip("/") or "/" for item in sys.argv[1].split(",") if item.strip()]
if not items:
    print("ALLOWED_SOURCE_ROOTS 不能为空（至少一个绝对路径根）", file=sys.stderr)
    raise SystemExit(2)
bad = [item for item in items if not item.startswith("/")]
if bad:
    print(f"ALLOWED_SOURCE_ROOTS 必须是绝对路径：{', '.join(bad)}", file=sys.stderr)
    raise SystemExit(2)
if "/" in items:
    print("ALLOWED_SOURCE_ROOTS 不收 `/`（等于放开整个盘，审计上不可取）", file=sys.stderr)
    raise SystemExit(2)
seen = []
for item in items:
    if item not in seen:
        seen.append(item)
print(", ".join(f'"{item}"' for item in seen))
PY
)"
ROOTS_JSON="$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$ROOTS_TOML")"
# 部署模式：安装时确定（platform / self）；写错就地失败，不拖到网关装载才报。
MODE_VALUE="${GATEWAY_MODE:-self}"
case "${MODE_VALUE}" in
  platform|self) ;;
  *)
    echo "GATEWAY_MODE 只能是 platform（平台模式）或 self（自建模式）：'${MODE_VALUE}'" >&2
    exit 2
    ;;
esac
# 上送目标（网关派生的「数据面在哪」）：**由配置决定、不入库**。
# AGENT_UPLINK_PORT：数据面入口端口（与 WPARSE_PORT / WPARSE_TLS_PORT 对应）；写错就地失败，
# 不拖到网关装载才报。
UPLINK_PORT="${AGENT_UPLINK_PORT:-9000}"
case "${UPLINK_PORT}" in
  ''|*[!0-9]*)
    echo "AGENT_UPLINK_PORT 必须是 1..65535 的整数：'${UPLINK_PORT}'" >&2
    exit 2
    ;;
esac
if (( UPLINK_PORT < 1 || UPLINK_PORT > 65535 )); then
  echo "AGENT_UPLINK_PORT 必须是 1..65535 的整数：'${UPLINK_PORT}'" >&2
  exit 2
fi

command -v openssl >/dev/null 2>&1 || { echo "缺少 openssl，无法生成密钥/证书" >&2; exit 1; }
# python3 也是硬依赖（admin token / 值文件都用它）：早说清楚，别等到第 226 行才以 127 死掉。
command -v python3 >/dev/null 2>&1 || { echo "缺少 python3，无法生成 admin token / 更新值文件" >&2; exit 1; }

# 证书 SAN 的**读取与判定**只实现在 scripts/lib/tls-san.sh：
#   · 它用 `x509 -text` 而不是 `-ext` —— macOS 自带 /usr/bin/openssl 是 LibreSSL，不认 `-ext`；
#     而升级流程由 gwlinkd 派生，PATH 里没有 /opt/homebrew/bin，解析到的正是它。
#   · 「是否覆盖域名」与 tools/stackcheck/src/checks.rs::san_covers 同口径，只留一处实现。
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TLS_SAN_LIB="${SCRIPT_DIR}/lib/tls-san.sh"
if [[ ! -f "$TLS_SAN_LIB" ]]; then
  echo "缺少 ${TLS_SAN_LIB}（安装包不完整）" >&2
  exit 1
fi
# shellcheck source=lib/tls-san.sh
. "$TLS_SAN_LIB"

note() { echo "  $*"; }

# 域名：env 优先 → 已有 value.json 的 public_base_url → 已有叶证书的 SAN。
# 都推不出也**不立刻判死**：只有确实要签发/重签或要新建值文件时才需要域名（见 ②/④）。
domain="${WEB_DOMAIN:-}"
if [[ -z "$domain" && -f "$VALUE_JSON" ]]; then
  # 不用 `| head -n1`：`head` 读完第一行就关管道，上游 `sed` 接着写会吃 SIGPIPE（141），
  # 在 `set -e` + `pipefail` 下**整个 localize 就无声退了**。`sed -n '1p'` 会读完全部输入。
  domain="$(sed -n 's/.*"public_base_url"[[:space:]]*:[[:space:]]*"https\{0,1\}:\/\/\([^"\/]*\).*/\1/p' "$VALUE_JSON" | sed -n '1p')"
  domain="${domain%%:*}" # 去掉可能的端口
fi
if [[ -z "$domain" && -f "$TLS_CRT" ]]; then
  # 读不出 SAN 也不能静默：告警后按「推不出域名」继续（只有真要签发时才会判死）。
  san_entries=""
  if ! san_entries="$(wist_san_dns "$TLS_CRT")"; then
    echo "  [WARN] 读不出叶证书 SAN（openssl: $(wist_openssl_desc)）：${TLS_CRT}" >&2
    san_entries=""
  fi
  while IFS= read -r san; do
    if [[ -z "$san" || "$san" == "localhost" ]]; then
      continue
    fi
    domain="$san"
    break
  done <<<"${san_entries}"
  if [[ -n "$domain" ]]; then
    note "域名取自已有叶证书的 SAN：${domain}"
  fi
fi

# 自签 CA：CSR + `x509 -req -signkey -extfile`（不用 `req -x509 -addext`：
# OpenSSL 1.1.1 会从默认配置再塞一份 basicConstraints，重复扩展导致 `openssl verify`
# 报 `unable to get local issuer certificate`）。
make_self_signed_ca() { # key out subject days
  local key="$1" crt="$2" subject="$3" days="$4"
  local ext="${key}.ext.tmp" csr="${key}.csr.tmp"
  cat >"$ext" <<EOF
basicConstraints=critical,CA:TRUE,pathlen:0
keyUsage=critical,keyCertSign,cRLSign
subjectKeyIdentifier=hash
EOF
  openssl req -new -key "$key" -out "$csr" -subj "$subject" >/dev/null 2>&1
  openssl x509 -req -in "$csr" -signkey "$key" -sha384 \
    -days "$days" -extfile "$ext" -out "$crt" >/dev/null 2>&1
  rm -f "$csr" "$ext"
}

# ① 网关 CA（信任锚；只建一次，绝不重生成）
if [[ -n "${GATEWAY_CA_CRT:-}" && -n "${GATEWAY_CA_KEY:-}" ]]; then
  # 导入外部 CA 到 identity/public（配置固定引用 identity/public/gateway-ca.crt.pem，故复制而非外链）
  cp -f "$GATEWAY_CA_CRT" "$CA_CRT"
  cp -f "$GATEWAY_CA_KEY" "$CA_KEY"
  chmod 600 "$CA_KEY"
  note "已导入外部 CA → ${CA_CRT}"
elif [[ -f "$CA_KEY" && -f "$CA_CRT" ]]; then
  note "复用已有 CA：${CA_CRT}"
else
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "$CA_KEY" >/dev/null 2>&1
  make_self_signed_ca "$CA_KEY" "$CA_CRT" "/CN=Wist Gateway CA" "$CA_DAYS"
  chmod 600 "$CA_KEY"
  note "已建网关 CA（信任锚，私钥务必备份）：${CA_CRT}"
fi

# ①b agent CA（签发 **agent 客户端证书** 的专用 CA；与网关 CA **分开两把**）
#     存在它，注册时网关才会用 agent 交的 CSR 签客户端证书（mTLS）；也是「换库/丢库后 agent 能
#     **自动重建**」的前提（网关按证书重建登记）。幂等：只建一次，绝不重生成。
AGENT_CA_KEY_FILE="$PRIV/agent-ca.key.pem"
AGENT_CA_CRT_FILE="$PUB/agent-ca.crt.pem"
AGENT_CA_DAYS="${AGENT_CA_DAYS:-3650}"
if [[ -n "${AGENT_CA_CRT:-}" && -n "${AGENT_CA_KEY:-}" ]]; then
  cp -f "$AGENT_CA_CRT" "$AGENT_CA_CRT_FILE"
  cp -f "$AGENT_CA_KEY" "$AGENT_CA_KEY_FILE"
  chmod 600 "$AGENT_CA_KEY_FILE"
  note "已导入外部 agent CA → ${AGENT_CA_CRT_FILE}"
elif [[ -f "$AGENT_CA_KEY_FILE" && -f "$AGENT_CA_CRT_FILE" ]]; then
  note "复用已有 agent CA：${AGENT_CA_CRT_FILE}"
else
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "$AGENT_CA_KEY_FILE" >/dev/null 2>&1
  make_self_signed_ca "$AGENT_CA_KEY_FILE" "$AGENT_CA_CRT_FILE" "/CN=Wist Agent CA" "$AGENT_CA_DAYS"
  chmod 600 "$AGENT_CA_KEY_FILE"
  note "已建 agent CA（签 agent 客户端证书；私钥与网关 CA 一起备份）：${AGENT_CA_CRT_FILE}"
fi

# ①c agent CA 的 CSR：gwlinkd 拿它向中心 CA-G 签一张中间 CA 证书（`agent-ca.center.pem`），
#     形成 `中心 CA-G → 网关 agent CA → agent leaf` 链（暴露面灯塔 A 方案）。
#     主体必须与既有 agent-ca 证书一致（存量 leaf 的 issuer DN 要对上）。
#     签名摘要必须与密钥曲线匹配：P-384 密钥用 `-sha384` 签 CSR。中心按 CSR 的
#     **签名算法 OID** 推断公钥曲线（rcgen 0.13/0.14）；P-384 密钥用默认 SHA-256 签的
#     CSR 会被签成 `prime256v1` OID + P-384 公钥的不可用中间证书（灯塔 mTLS UnknownCA）。
#     已有的坏 CSR（曲线与摘要不匹配）在这里自动重建（同 key / 同 subject）。
AGENT_CA_CSR_FILE="$PUB/agent-ca.csr.pem"
agent_ca_csr_ok() {
  local text
  text="$(openssl req -in "$1" -noout -text 2>/dev/null)" || return 1
  if printf '%s\n' "${text}" | grep -qE 'Public-Key: \(384 bit\)|P-384|secp384r1' &&
    ! printf '%s\n' "${text}" | grep -q 'SHA384'; then
    return 1
  fi
  if printf '%s\n' "${text}" | grep -qE 'Public-Key: \(256 bit\)|P-256|prime256v1' &&
    ! printf '%s\n' "${text}" | grep -q 'SHA256'; then
    return 1
  fi
  return 0
}
csr_needs_regen=0
if [[ ! -f "$AGENT_CA_CSR_FILE" ]] || ! agent_ca_csr_ok "$AGENT_CA_CSR_FILE"; then
  csr_needs_regen=1
fi
if [[ -f "$AGENT_CA_KEY_FILE" && -f "$AGENT_CA_CRT_FILE" && "${csr_needs_regen}" == 1 ]]; then
  agent_subject="$(openssl x509 -in "$AGENT_CA_CRT_FILE" -noout -subject -nameopt RFC2253 2>/dev/null | sed 's/^subject=//')"
  [[ -n "$agent_subject" ]] || agent_subject="CN=Wist Agent CA"
  if openssl req -new -sha384 -key "$AGENT_CA_KEY_FILE" -subj "/${agent_subject}" -out "$AGENT_CA_CSR_FILE" >/dev/null 2>&1; then
    chmod 644 "$AGENT_CA_CSR_FILE"
    note "已生成 agent CA CSR（gwlinkd 向中心签中间 CA 用）：${AGENT_CA_CSR_FILE}"
  else
    rm -f "$AGENT_CA_CSR_FILE"
    echo "  [WARN] 生成 agent CA CSR 失败，跳过（旧行为：leaf 不带链）" >&2
  fi
fi

# ② 网关叶证书（由 CA 签发；缺 / 与当前 CA 不对应 / SAN 缺域名 → 重签）
#    域名**不是进来就要**：已有叶证书由当前 CA 签、又没指定要换成哪个域名时，本就无事可做。
leaf_ok=0
if [[ -f "$TLS_CRT" && -f "$TLS_KEY" ]] \
  && openssl verify -CAfile "$CA_CRT" "$TLS_CRT" >/dev/null 2>&1; then
  if [[ -z "$domain" ]]; then
    note "已有叶证书由当前 CA 签发（未指定 WEB_DOMAIN，跳过 SAN 校验）：${TLS_CRT}"
    leaf_ok=1
  else
    # SAN 是否覆盖域名：**精确**相等，或 `*.a.b` 只覆盖一层（`x.a.b` 命中，`x.y.a.b` 不命中）。
    #
    # ⚠ 判定实现在 scripts/lib/tls-san.sh，与 tools/stackcheck/src/checks.rs::san_covers
    #   **同口径**（改一边必须改另一边）：口径不一致 → 闸门报 FAIL 而 localize 不重签（死锁）。
    #
    # 不能用 `grep -q "DNS:${domain}"`：`.` 在正则里是通配符，而且整体是**子串**匹配 ——
    # 证书 SAN 为 `gw.example.com.evil.net` 时也会判「已含」，于是**永远不会重签**。
    san_rc=0
    wist_san_covers_domain "$TLS_CRT" "$domain" || san_rc=$?
    case "$san_rc" in
      0) leaf_ok=1 ;;
      # 读不出 SAN 就**不能**认为「已覆盖」：宁可重签（幂等），也不要默默放过。
      # 也别让它静默退 1：`set -e` + `pipefail` 下管道里任一段非零就是这个后果
      # （2026-10-23 升级失败就是「没有任何输出、只有 exit 1」）。
      2) echo "  [WARN] 读不出叶证书 SAN（openssl: $(wist_openssl_desc)），按「缺域名」重签：${TLS_CRT}" >&2 ;;
    esac
  fi
fi
if [[ "$leaf_ok" == 1 ]]; then
  note "叶证书已由当前 CA 签发${domain:+且含域名 ${domain}}，跳过：${TLS_CRT}"
else
  if [[ -z "$domain" ]]; then
    echo "需要域名才能（重新）签发叶证书：设 WEB_DOMAIN=<域名> 再跑，或让已有叶证书的 SAN 提供它，或用 \`gops sys localize\` 走部署流程（它会注入 WEB_DOMAIN）" >&2
    exit 1
  fi
  if [[ -f "$TLS_CRT" ]]; then
    note "已有叶证书与当前 CA 不对应或缺域名，重签"
  fi
  if [[ ! -f "$TLS_KEY" ]]; then
    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "$TLS_KEY" >/dev/null 2>&1
    chmod 600 "$TLS_KEY"
  fi
  ext="$PRIV/.leaf.ext"
  csr="$PRIV/.leaf.csr"
  cat >"$ext" <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=DNS:${domain},DNS:localhost,IP:127.0.0.1
EOF
  openssl req -new -key "$TLS_KEY" -out "$csr" -subj "/CN=${domain}" >/dev/null 2>&1
  openssl x509 -req -in "$csr" -CA "$CA_CRT" -CAkey "$CA_KEY" \
    -CAserial "$PRIV/gateway-ca.crt.srl" -CAcreateserial \
    -out "$TLS_CRT" -days "$CERT_DAYS" -sha384 -extfile "$ext" >/dev/null 2>&1
  rm -f "$csr" "$ext"
  note "已用 CA 签发网关叶证书：${TLS_CRT}（SAN: ${domain},localhost,127.0.0.1）"
fi

# ②b 数据面叶证书（独立私钥；只挂进 wparse，网关容器不挂载这份私钥）
#     SAN **只含** `wparse`（不含站点域名）：数据面私钥被窃时不能冒充控制面（控制面域名校验）。
#     幂等判据：缺 / 与当前 CA 不对应 / SAN 不是恰好 {wparse} → 重签。
#     判 SAN 是否**恰好**只有 wparse：旧证书带站点域名时也要重签去掉。
dp_san_is_wparse_only() {
  local entries count=0 san
  entries="$(wist_san_dns "$1" 2>/dev/null)" || return 2
  while IFS= read -r san; do
    [[ -z "$san" ]] && continue
    count=$((count + 1))
    [[ "$(printf '%s' "$san" | tr '[:upper:]' '[:lower:]')" == "wparse" ]] || return 1
  done <<<"${entries}"
  [[ "$count" == 1 ]] && return 0 || return 1
}
dp_leaf_ok=0
if [[ -f "$DP_TLS_CRT" && -f "$DP_TLS_KEY" ]] \
  && openssl verify -CAfile "$CA_CRT" "$DP_TLS_CRT" >/dev/null 2>&1; then
  dp_san_rc=0
  dp_san_is_wparse_only "$DP_TLS_CRT" || dp_san_rc=$?
  case "$dp_san_rc" in
    0) dp_leaf_ok=1 ;;
    2) echo "  [WARN] 读不出数据面叶证书 SAN（openssl: $(wist_openssl_desc)），按「SAN 非 wparse-only」重签：${DP_TLS_CRT}" >&2 ;;
  esac
fi
if [[ "$dp_leaf_ok" == 1 ]]; then
  note "数据面叶证书已由当前 CA 签发且 SAN 只含 wparse，跳过：${DP_TLS_CRT}"
else
  if [[ -f "$DP_TLS_CRT" ]]; then
    note "已有数据面叶证书与当前 CA 不对应或 SAN 不是只含 wparse，重签"
  fi
  if [[ ! -f "$DP_TLS_KEY" ]]; then
    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "$DP_TLS_KEY" >/dev/null 2>&1
    chmod 600 "$DP_TLS_KEY"
  fi
  dp_ext="$DP_PRIV/.leaf.ext"
  dp_csr="$DP_PRIV/.leaf.csr"
  cat >"$dp_ext" <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=DNS:wparse
EOF
  openssl req -new -key "$DP_TLS_KEY" -out "$dp_csr" -subj "/CN=wparse" >/dev/null 2>&1
  openssl x509 -req -in "$dp_csr" -CA "$CA_CRT" -CAkey "$CA_KEY" \
    -CAserial "$PRIV/gateway-ca.crt.srl" -CAcreateserial \
    -out "$DP_TLS_CRT" -days "$CERT_DAYS" -sha384 -extfile "$dp_ext" >/dev/null 2>&1
  rm -f "$dp_csr" "$dp_ext"
  note "已用 CA 签发数据面叶证书：${DP_TLS_CRT}（SAN: wparse）"
fi

# ②c wparse 管理面叶证书（独立私钥；只挂进 wparse）
#     宿主 gwlinkd 连 https://127.0.0.1:<port>，用 gateway-ca 验证服务端，SAN 必须含 127.0.0.1。
#     幂等判据：缺 / 与当前 CA 不对应 / SAN 缺 localhost 或 127.0.0.1 → 重签。
wa_leaf_ok=0
if [[ -f "$WA_TLS_CRT" && -f "$WA_TLS_KEY" ]] \
  && openssl verify -CAfile "$CA_CRT" "$WA_TLS_CRT" >/dev/null 2>&1; then
  wa_san_ok=0
  wist_san_covers_domain "$WA_TLS_CRT" "localhost" || wa_san_ok=1
  if [[ "$wa_san_ok" == 0 ]]; then
    wa_text="$(openssl x509 -in "$WA_TLS_CRT" -noout -text 2>/dev/null || true)"
    case "$wa_text" in
      *"IP Address:127.0.0.1"*) ;;
      *) wa_san_ok=1 ;;
    esac
  fi
  if [[ "$wa_san_ok" == 0 ]]; then
    wa_leaf_ok=1
  fi
fi
if [[ "$wa_leaf_ok" == 1 ]]; then
  note "wparse 管理面叶证书已由当前 CA 签发且 SAN 含 127.0.0.1/localhost，跳过：${WA_TLS_CRT}"
else
  if [[ -f "$WA_TLS_CRT" ]]; then
    note "已有 wparse 管理面叶证书与当前 CA 不对应或缺 127.0.0.1/localhost SAN，重签"
  fi
  if [[ ! -f "$WA_TLS_KEY" ]]; then
    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "$WA_TLS_KEY" >/dev/null 2>&1
    chmod 600 "$WA_TLS_KEY"
  fi
  wa_ext="$WA_PRIV/.leaf.ext"
  wa_csr="$WA_PRIV/.leaf.csr"
  cat >"$wa_ext" <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=IP:127.0.0.1,DNS:localhost
EOF
  openssl req -new -key "$WA_TLS_KEY" -out "$wa_csr" -subj "/CN=wparse-admin" >/dev/null 2>&1
  openssl x509 -req -in "$wa_csr" -CA "$CA_CRT" -CAkey "$CA_KEY" \
    -CAserial "$PRIV/gateway-ca.crt.srl" -CAcreateserial \
    -out "$WA_TLS_CRT" -days "$CERT_DAYS" -sha384 -extfile "$wa_ext" >/dev/null 2>&1
  rm -f "$wa_csr" "$wa_ext"
  note "已用 CA 签发 wparse 管理面叶证书：${WA_TLS_CRT}（SAN: 127.0.0.1,localhost）"
fi

# ③ 管理 token 落**密钥文件**（不进配置、不进 value.json）：网关用 `${SEC_ADMIN_TOKEN}` 从它解析
#    （键 `admin_token` → orion-sec 规范成 `SEC_ADMIN_TOKEN`）。**确保该键存在**：
#    文件缺就建、键缺就补（已有的其它键与已有 token 一律保留）。
mkdir -p "$SEC_DIR"
[[ -f "$SEC_FILE" ]] || : >"$SEC_FILE"
python3 - "$SEC_FILE" <<'PY'
import re, secrets, sys
path = sys.argv[1]
with open(path) as handle:
    text = handle.read()
if re.search(r"(?m)^\s*admin_token\s*:", text):
    print("  复用已有 admin_token：", path)
    sys.exit(0)
if text and not text.endswith("\n"):
    text += "\n"
text += f"admin_token: {secrets.token_hex(24)}\n"
with open(path, "w") as handle:
    handle.write(text)
print("  已在密钥文件写入 admin_token：", path)
PY
# 密钥文件的模式是**声明值**（`sys-prj.yml: secrets.mode`，本栈 0640），不是这里拍的数字：
# 写死 0600 会让每次 localize 先把已对齐的文件降级、再靠第 ⑥ 步的 `gops sys perms --apply`
# 修回去；中途失败就留下“容器读不到 token”的状态。
#
# **声明怎么落地不在这里实现**：`gops sec fix` 是 `secrets.mode` 的唯一实现（并且是
# `sys-prj.yml` 的唯一解析方，Linux 上还会顺带对齐属组）。在 shell 里 awk/sed 解析 YAML
# 是另一份推导 —— 格式一变就静默回退到 0600。
# 拿不到 gops（或它拒绝执行，如部署账号不在容器组）就回退到**最保守**的 0600：
# 宁可暂时让容器读不到，也不放宽权限；第 ⑥ 步会把模式收敛回去。
if ! ( cd "$ROOT" && gops sec fix >/dev/null 2>&1 ); then
  chmod 600 "$SEC_FILE"
fi

# ④ 渲染值文件（public_base_url / victoria_metrics_url / report_dir / 验签公钥）——**不含 admin token**。
#    victoria_metrics_url 随运行形态（发布态容器 / 开发态宿主进程）而变、public_base_url
#    随 WEB_DOMAIN 而变，两项都**每轮对齐到当前值**，免得「复用已有 value.json」把错值一直
#    带进渲染结果（症状：数据采集页 502；或脚本拿占位域名去 POST）。
if [[ ! -f "$VALUE_JSON" ]]; then
  if [[ -z "$domain" ]]; then
    echo "需要域名才能新建 ${VALUE_JSON}（public_base_url）：设 WEB_DOMAIN=<域名> 再跑，或用 \`gops sys localize\`" >&2
    exit 1
  fi
  cat >"$VALUE_JSON" <<EOF
{
  "public_base_url": "https://${domain}",
  "victoria_metrics_url": "${VM_URL}",
  "investigation_report_dir": "${REPORT_DIR_VALUE}",
  "knowledge_allowed_maturity": ${MATURITY_JSON},
  "allowed_source_roots": ${ROOTS_JSON},
  "gateway_mode": "${MODE_VALUE}",
  "agent_uplink_port": ${UPLINK_PORT}
}
EOF
  chmod 600 "$VALUE_JSON"
  note "已生成值文件：${VALUE_JSON}"
else
  command -v python3 >/dev/null 2>&1 || {
    echo "需要 python3 才能更新 ${VALUE_JSON}" >&2
    exit 1
  }
  python3 - "$VALUE_JSON" "$VM_URL" "$domain" "$REPORT_DIR_VALUE" "$MATURITY_TOML" "$ROOTS_TOML" "$MODE_VALUE" "$UPLINK_PORT" <<'PY'
import json, os, sys, tempfile

path, vm_url, domain, report_dir, maturity, roots, mode, uplink_port = (
    sys.argv[1],
    sys.argv[2],
    sys.argv[3].strip(),
    sys.argv[4].strip(),
    sys.argv[5].strip(),
    sys.argv[6].strip(),
    sys.argv[7].strip(),
    int(sys.argv[8]),
)
with open(path) as handle:
    value = json.load(handle)
# admin token 已迁到密钥文件（`.wist/sec-value.yml`）：就地从 value.json 里清掉。
changed = "admin_api_token" in value
value.pop("admin_api_token", None)
if value.get("victoria_metrics_url", "") != vm_url:
    value["victoria_metrics_url"] = vm_url
    changed = True
# 报告目录也是**派生值**（随变量 / 现场配置），每轮对齐 —— 否则改了变量仍旧渲染旧路径。
if report_dir and value.get("investigation_report_dir") != report_dir:
    value["investigation_report_dir"] = report_dir
    changed = True
# 知识包成熟度白名单：同样是派生值，每轮对齐（否则改了变量后网关还按旧的白名单拒包）。
if maturity and value.get("knowledge_allowed_maturity") != maturity:
    value["knowledge_allowed_maturity"] = maturity
    changed = True
# 采集授权边界同样是派生值：每轮对齐，否则改了变量后页面还按旧 roots 拒目录。
if roots and value.get("allowed_source_roots") != roots:
    value["allowed_source_roots"] = roots
    changed = True
# 部署模式同样是派生值（安装时决定，随变量渲染）：每轮对齐，避免升级/重渲后漂移。
if mode and value.get("gateway_mode") != mode:
    value["gateway_mode"] = mode
    changed = True
# 上送目标（端口）同样是派生值：每轮对齐，避免升级/重渲后漂移。
# （旧版本写过的 `agent_uplink_enabled` 已无对应配置项，顺手清掉。）
value.pop("agent_uplink_enabled", None)
if value.get("agent_uplink_port") != uplink_port:
    value["agent_uplink_port"] = uplink_port
    changed = True
# public_base_url 同样是**派生值**（host = WEB_DOMAIN）：显式给了 WEB_DOMAIN 就对齐。
# 以前只在新建时写，域名一改就永远停在旧值 —— 典型症状是脚本拿着 `gw.example.com`
# 去 POST（占位值不会报错，只会连到不存在的域名）。
if domain:
    want = f"https://{domain}"
    if value.get("public_base_url") != want:
        value["public_base_url"] = want
        changed = True
if not changed:
    print(f"  值文件已是最新（victoria_metrics_url={vm_url!r}），跳过")
    sys.exit(0)
directory = os.path.dirname(os.path.abspath(path))
fd, tmp = tempfile.mkstemp(dir=directory, prefix=".value-", suffix=".json")
with os.fdopen(fd, "w") as handle:
    json.dump(value, handle, ensure_ascii=False, indent=2)
    handle.write("\n")
os.chmod(tmp, 0o600)
os.replace(tmp, path)
print(f"  值文件已更新：victoria_metrics_url={vm_url!r}")
PY
fi

echo "init-gateway 完成：${DIR}（锚 = ${CA_CRT}；agent CA = ${AGENT_CA_CRT_FILE}）"
