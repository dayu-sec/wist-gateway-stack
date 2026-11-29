# 由 gx.tpl 渲染 —— 不要手改。
# 模板：`sys/configs/harvest/sources.d/source.toml.tpl`；渲染值：`configs/harvest/harvest.value.json`
#
# 文件名固定 `source.toml`：`gx.tpl` 的 `dst` 不认变量，compose 里 `--source` 写的是同一个名字。
# 数据源的身份是文件里的 `source_code`（下游按它做资源匹配与作用域隔离），不是文件名。
#
# **这里没有客户 / 租户**：一个网关只服务一个客户，客户身份由发送通道在入库时打上
# （wparse 的全局 tag `tenant_id`，来自 gwlinkd 写入的 `WIST_TENANT_ID`），OML 用它拼
# `cust_id`。采集器不认识客户，也就不会把「客户」焊进采集配置。
#
# 关闭态（`HARVEST_ENABLED` 不为 true）渲染成**只有注释**：它是合法 TOML，但不是可用
# 数据源（缺 `source_code`）。于是「绕过 profile 硬起容器」会当场 `source_config` FAIL，
# 而不是拿一个空配置去云上把某个账号采一遍 —— 那种错是静默且彻底的。
{{#if harvest_enabled}}
source_code = "{{harvest_source_code}}"
# 厂商：选择适配器。**必填且显式** —— 不写/写错就启动失败，绝不猜。
# `TENCENT_CLOUD` / `ALIYUN`（由 `HARVEST_VENDOR` 渲染）。
vendor = "{{harvest_vendor}}"
group = "inventory"
env_ref = "{{harvest_env_ref}}"
{{#if harvest_has_billing}}
# 账单账号 ID（阿里云 AccountId / 腾讯云 UIN）：**只有 `cost` 子命令使用**。
# 不配也能采资产，但 `cost` 会明确报缺 `billing_account`。
billing_account = "{{harvest_billing_account}}"
{{/if}}
# 地域：`"auto"` = 运行时用 DescribeRegions 解析；或固定列表（`HARVEST_REGIONS` 逗号分隔）。
regions = {{{harvest_regions_literal}}}

[assets]
cloud_host = true
eip = true
vpc = true
subnet = true

# 凭据只写「从哪读」，永远不写值。
# 与网关共用 `.wist/sec-value.yml`（扁平 YAML，`gops sec` 维护），`:ro` 挂进容器 `/secrets`。
# 键名跟着厂商走（`HARVEST_VENDOR`）：
#   TENCENT_CLOUD → secret_id / secret_key ← toc_secretid / toc_secretkey
#   ALIYUN        → access_key_id / access_key_secret ← ali_secretid / ali_secretkey
# **不要**改成 env —— 那会让密钥出现在 `docker inspect` 里。
[credential]
{{harvest_cred_key_id}} = { file = "/secrets/sec-value.yml", field = "{{harvest_cred_field_id}}" }
{{harvest_cred_key_secret}} = { file = "/secrets/sec-value.yml", field = "{{harvest_cred_field_secret}}" }
{{else}}
# ── 采集未启用（本文件不是可用数据源）────────────────────────────────────
# 原因：`HARVEST_ENABLED` 不是 true。
#
# 注意：服务是**常驻**的，没有 compose profile —— 未启用时容器照样在跑，只是不调度
# （healthcheck 只探活 + 检查 spool/state）。真正“开不开 / 采什么”的真相在网关
# （工作授权 standing，网关信息页「云资产采集」卡），采集器每 30 秒自己来拉一次。
#
# 启用步骤：
#   1. 网关 >= 0.48，`[gateway].endpoint` 指向 `https://<域>:3000`（TLS）
#   2. 同栈部署不用管券：`harvest-bootstrap` 用 `[gateway.admin_token]` 现签一张、当场换证书。
#      跨机部署才需要：网关页「云资产采集」卡签发接入券 → 写进 `<state_dir>/enroll.ticket`（0600），
#      `run` 读到就换证书、**成功即删**；一次性环境变量 `HARVEST_ENROLL_TICKET` 也行。
#      **券是一次性的**（默认 24h），不要写进 `.wist/sec-value.yml`。
#   3. 启动后第一拍 poll 换取客户端证书（落在 state/identity/），再到页面上授权 standing
#   4. 云凭据写进 `.wist/sec-value.yml`：腾讯云 `toc_secretid` / `toc_secretkey`，
#      阿里云 `ali_secretid` / `ali_secretkey`（长期密钥，这里才是对的）
#
# 本文件在当前状态下不渲染（`HARVEST_ENABLED=false` 是本地硬关，容器常驻但不调度）。
{{/if}}
