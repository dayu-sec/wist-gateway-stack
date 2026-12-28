# 办公灯塔 wist-light-ctrl 配置模板（handlebars，由 gx.tpl 渲染）。
# src: sys/configs/light/wist-light-ctrl.toml.tpl
# dst: configs/light/wist-light-ctrl.toml（compose 挂到 /etc/wist-light/wist-light-ctrl.toml）
# 渲染值：configs/light/wist-light-ctrl.value.json（scripts/init-light.sh 生成）
#
# 身份材料都在挂载目录 /etc/wist-light-identity（宿主 identity/light/，由 scripts/init-light.sh
# 生成/投影）：
#   server.crt.pem / server.key.pem   灯塔服务端叶证书（网关 CA 签发，SAN 含 WEB_DOMAIN）
#   tenant-agent-ca.pem               本栈 agent CA（agent 客户端证书信任锚）
#   server-ca.pem                     网关 CA（上报给中心，agentd 用它验灯塔服务端）
#   center-credential.json            gwlinkd 节点身份投影（向中心拉许可复用）
#   control-center.pem                中心信任锚（可选；自签中心需要）
# 注释里不要写带花括号的变量占位（渲染器会当真实变量）。

[server]
listen_addr = "0.0.0.0:19500"
health_listen_addr = "0.0.0.0:19501"
public_base_url = "{{public_base_url}}"
# 运维控制台只读 API 的管理令牌：与网关共用 `.wist/sec-value.yml` 的 `admin_token`。
admin_token = "${SEC_ADMIN_TOKEN}"

[vantage]
id = "{{vantage_id}}"
kind = "{{vantage_kind}}"
{{#if light_network_set}}
# 灯塔侧网段（宿主默认路由网卡初值；现场可用 LIGHT_NETWORK_CIDR 覆盖）：用于报告明确「与哪个网络之间」。
network = "{{light_network}}"
{{/if}}

[probe]
connect_timeout_ms = 2000
default_task_ttl_secs = 120
max_task_ttl_secs = 900
max_targets_per_task = 256

# 客户外部地址开放端口扫描（P2）：办公灯塔不接收外部地址（中心只发给 internet 灯塔），
# 本节保留默认配置；无 enabled 开关。
[external_scan]
profile = "common"
concurrency = 16
connect_timeout_ms = 500
max_ports_per_address = 64
interval_seconds = 300

# 每租户 / 每 agent 限流与配额（0 = 不限制）。
[limits]
register_per_tenant_per_minute = 60
claims_per_agent_per_minute = 30
max_active_probes_per_tenant = 4
max_active_probes_per_agent = 2
max_active_tasks_per_tenant = 100
max_active_tasks_per_agent = 8

# 办公灯塔不单设 PG：账本用内存（测试许可短期有效，重启后由中心队列在 TTL 内重拉即可）。
# 不渲染 [storage] -> database_url 为空 -> 内存账本。

{{#if center_enabled}}
# 向中心拉取测试许可（复用本栈 gwlinkd 节点 mTLS 身份；只出站，中心不连灯塔）。
[center]
endpoint = "{{center_endpoint}}"
credential_json_path = "/etc/wist-light-identity/center-credential.json"
{{#if center_ca_file}}
ca_file = "/etc/wist-light-identity/control-center.pem"
{{/if}}
poll_interval_seconds = {{center_poll_interval_seconds}}
timeout_seconds = 10
register_on_start = {{center_register_on_start}}
public_endpoint = "{{center_public_endpoint}}"
{{#if center_public_ca_set}}
public_ca_path = "/etc/wist-light-identity/server-ca.pem"
{{/if}}
{{/if}}

{{#if identity_enabled}}
# 多租户 agent mTLS：租户 ID 必须与 agent 证书 URI SAN 的 tenant 段一致
# （= 网关 identity/gateway/public/wist-gateway-pub.toml 的 [agent].tenant_id）。
[identity]
server_cert_path = "/etc/wist-light-identity/server.crt.pem"
server_key_path = "/etc/wist-light-identity/server.key.pem"

[[identity.tenant_agent_cas]]
tenant_id = "{{tenant_id}}"
ca_path = "/etc/wist-light-identity/tenant-agent-ca.pem"
{{/if}}
