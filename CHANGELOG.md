# 更新日志

本文件记录 `wist-gateway-stack` 的所有重要变更。格式遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，
版本号遵循[语义化版本](https://semver.org/lang/zh-CN/)。

## [0.39.0-beta] - 2027-01-03

与 `0.39.0-alpha` 内容相同，推进到 beta 通道（代码与制品内容无变化）。

## [0.39.0-alpha] - 2027-01-03

### 新增

- 新增变量 `AGENT_UPLINK_PORT`（缺省 `9000`），渲染到网关 `[server] agent_uplink_port`：
  Agent 数据面上送目标端口由部署配置决定（机队切到 TLS 入口可设 `9443`），重启网关即生效，
  `agentd` 下一个上报周期（≤30s）自动切换。

### 跟版

- `GATEWAY_TAG` `v0.105.0-alpha` → **`v0.106.0-alpha`**：上送目标改为部署配置派生，
  下线管理面上送写接口（`POST /api/v1/admin/agent/uplink`）与 `agent_uplink` 表（迁移 0062），
  取消部署级上送开关。
- `WEB_TAG` `v0.82.11-alpha` → **`v0.83.0-alpha`**：节点配置页只读展示上送地址与改配置指引
  （同主机只显端口），移除上送设置表单；知识库读取失败时透出底层原因。

### 升级注意

- 以前在管理面录入过上送地址/开关的站点，升级后回到配置派生值；需要指定上送端口请改
  `values/*/sys_value.yml` 的 `AGENT_UPLINK_PORT`。

## [0.38.1-beta] - 2027-01-02

与 `0.38.1-alpha` 内容相同，推进到 beta 通道（代码与制品内容无变化）。

## [0.38.1-alpha] - 2027-01-02

### 跟版

- `WEB_TAG` `v0.82.10-alpha` → **`v0.82.11-alpha`**：暴露面调查结果与外部地址文案统一
  「可达」→「可访问」；「发现快照」页「立即触发」不再把未注册 Agent 的历史行计入待应用。

## [0.38.0-alpha] - 2027-01-02

### 跟版

- `GATEWAY_TAG` `v0.104.1-alpha` → **`v0.105.0-alpha`**：新增 gateway-plane 环回端点
  `POST /api/v1/gateway/agents/{agent_id}/fact-refresh`，复用 agentd 的 `refresh_facts`
  让 Agent 立即重采并上送一帧发现快照；供中心指令 `gateway.agent-fact-refresh` 使用
  （需配套 `wist-gwlinkd` ≥ 0.38.0-alpha）。

## [0.37.1-alpha] - 2027-01-01

### 跟版

- `GATEWAY_TAG` `v0.104.0-alpha` → **`v0.104.1-alpha`**：发现快照管理视图新增 `registered`
  字段，区分仍在注册表的 Agent 与只剩历史设置行的 Agent。
- `WEB_TAG` `v0.82.9-alpha` → **`v0.82.10-alpha`**：「立即触发」只向已注册 Agent 下发
  `refresh_facts`，跳过历史未注册行；404 `agent_not_found` 不再误报成网关旧构建。

## [0.37.0-alpha] - 2027-01-01

### 跟版

- `GATEWAY_TAG` `v0.103.1-alpha` → **`v0.104.0-alpha`**：知识库模式表下发支持
  `server-software.toml` v4 产品层（`products[]` 产品 id / 分类 / 匹配 pattern）。
- `WEB_TAG` `v0.82.8-alpha` → **`v0.82.9-alpha`**：发现快照页新增「立即触发（N 台）」按钮，
  批量下发 `refresh_facts`，让 Agent 重采后立即上送一帧发现快照。
- `KNOWLEDGE_PATH` `v1.1.0-alpha/wist-knowledge-1.1.0-alpha.tar.gz` →
  **`v1.4.0-alpha/wist-knowledge-1.4.0-alpha.tar.gz`**：知识库 1.4.0 的
  `server-software.toml` 升级为产品层（144 个产品），要求 `wist-gateway >=0.104.0`。

### 升级注意

- 先升级网关到 `v0.104.0-alpha`，再上传/激活知识库 1.4.0；旧网关无法解析产品层格式。
- 软件清单上报 `package.product_id` / `package.category` 需要 agentd ≥ 0.93.0，并与
  新网关 + 知识库 1.4.0 一起生效。

## [0.36.1-alpha] - 2026-12-31

### 跟版

- `WPARSE_TAG` `0.44.0-alpha` → **`0.44.1-alpha`**：上游修复 VictoriaMetrics 指标标签名含
  连字符导致记录被丢弃（`wist-gw_id` 归一化为 `wist_gw_id`）；`sys/data-plane/` 配置无需变更。

### 升级注意

- 升级后在栈根执行 `gops sys localize` 把新的 `WPARSE_TAG` 写进 `.env`，再 `gops run start`
  重建数据面容器。

## [0.36.0-alpha] - 2026-12-31

### 新增

- 新增 `scripts/clear-runtime-history.sh`：清除运行历史（数据面输出 / 网关日志 /
  历史安装包缓存 / VictoriaMetrics 指标卷 / harvest 采集历史 / gwlinkd 升级历史），
  默认 dry-run 只列清单与可释放空间；`--apply` 走 `gops run stop` → 清理 → `gops run start`。
  保留 `identity/`、配置、store 库、`install-package/current`、知识库与数据面 `work`；
  支持 `--only` 选类别、`--no-restart` 清理后不自动起；附 `dev/tests` 回归测试与 README 说明。

### 跟版

- `GATEWAY_TAG` `v0.103.0-alpha` → **`v0.103.1-alpha`**：代理维护模式放开发现快照只读与
  安装码签发/作废端点。
- `WEB_TAG` `v0.82.7-alpha` → **`v0.82.8-alpha`**：日志页文件模糊过滤与完整绝对路径，
  调查时间本地化与「查看证据表」按钮不换行。

## [0.35.0-alpha] - 2026-12-30

### 跟版

- `GATEWAY_TAG` `v0.102.0-alpha` → **`v0.103.0-alpha`**：支持部署模式 `[deployment] mode`
  （`self` / `platform`），版本与自述面接口返回 `deployment_mode`。
- `WEB_TAG` `v0.82.6-alpha` → **`v0.82.7-alpha`**：顶栏新增部署模式标识，移除自动刷新/手动刷新。

### 新增

- 新增 `GATEWAY_MODE`（`self` / `platform`，缺省 `self`）并渲染到网关配置 `[deployment] mode`；
  中心 install-all 可在安装时按模式选择对应的 `WPARSE_PROJECT_INFRA_REPO`。

### 升级注意

- 部署模式是安装事实，升级 / 重渲不得随意改写；手工部署请在
  `values/<系统名>/sys_value.yml` 显式设置 `GATEWAY_MODE`。

## [0.34.0-alpha] - 2026-12-30

### 跟版

- `GATEWAY_TAG` `v0.101.2-alpha` → **`v0.102.0-alpha`**：日志采集恢复配置即授权；
  自定义文件指标对齐正式采集面 `ApplicationMetrics`；修复批量安装码多机注册撞号
  （`duplicate_agent_registration`）。
- `WEB_TAG` `v0.82.5-alpha` → **`v0.82.6-alpha`**：指标采集页对齐 `ApplicationMetrics`
  并增加常用应用模板（WarpParse monitor / 含租户网关 / 通用 JSONL）。
- `WPARSE_TAG` `0.43.0-alpha` → **`0.44.0-alpha`**：支持 `monitor.jsonl` 指标文件与
  `time_field = "ts"`。
- `KNOWLEDGE_PATH` `v1.0.0-alpha/wist-knowledge-1.0.0-alpha.tar.gz` →
  **`v1.1.0-alpha/wist-knowledge-1.1.0-alpha.tar.gz`**：知识库 1.1.0 新增采集面
  `ApplicationMetrics`（`catalog_version` 47），要求 `wist-gateway >=0.102.0`。

### 升级注意

- 先升网关再下发/激活新知识包：旧网关 + 新知识包会被拒（`knowledge_package_incompatible`）。
- 指标采集页的模板会填入路径示例、周期与 label 字段（如 `sink_group` / `sink_name`）。

## [0.33.15-alpha] - 2026-12-30

### 跟版

- `GATEWAY_TAG` `v0.101.1-alpha` → **`v0.101.2-alpha`**：修复跨仓知识库目录版本断言
  （`v0.101.1-alpha` 发布门禁未通过、未产出镜像，平台用本版）。

## [0.33.14-alpha] - 2026-12-30

### 跟版

- `GATEWAY_TAG` `v0.101.0-alpha` → **`v0.101.1-alpha`**：管理面新增批量强制续期客户端证书接口
  `POST /api/v1/admin/agents/credentials:refresh`（存量 leaf-only 证书批量补链 / 强制轮换）。
- `WEB_TAG` `v0.82.3-alpha` → **`v0.82.5-alpha`**：新增「客户端证书」页（证书到期时间、剩余天数，
  单台 / 全部「更新证书」；续签后到期时间变化即成功）与机队面板「更新客户端证书」入口。

### 升级注意

- 「更新证书」依赖 `wist-gateway` ≥ 0.101.1；`agentd` 需升级到 0.89.2 才支持缺链证书按
  6 小时冷却自动重试补链。

## [0.33.13-alpha] - 2026-12-30

### 跟版

- `GATEWAY_TAG` `v0.100.1-alpha` → **`v0.101.0-alpha`**：新增
  `POST /api/v1/agent/knowledge-tables:poll`，一次下发 agent 面向知识库模式表
  （`server_software` / `security_libraries` / `governed_software`）。
- `KNOWLEDGE_PATH` `v0.25.0-alpha/wist-knowledge-0.25.0-alpha.tar.gz` →
  **`v1.0.0-alpha/wist-knowledge-1.0.0-alpha.tar.gz`**：知识库 1.0.0 新增三张模式表白名单
  （`server-software.toml` / `security-libraries.toml` / `governed-software.toml`），
  要求 `wist-gateway >=0.101.0`；出厂初始包随栈预置（默认成熟度不放行，需按需启）。

### 升级注意

- 先升网关再下发/激活新知识包：旧网关 + 新知识包的升级计划会被拒
  （`knowledge_package_incompatible`，要求网关 ≥0.101.0）。

## [0.33.12-alpha] - 2026-12-29

### 跟版

- `GATEWAY_TAG` `v0.100.0-alpha` → **`v0.100.1-alpha`**：建升级计划时读取 agentd 可用
  版本不再长时间停在「正在读取可用版本…」（网关把安装包兼容声明落库，列表不再逐包读归档）。

## [0.33.11-alpha] - 2026-12-29

### 跟版

- `WEB_TAG` `v0.82.2-alpha` → **`v0.82.3-alpha`**：调查报告详情识别外部可达性的
  「证明 / 证伪 / 未决 / 证据」行并降一档展示。

## [0.33.10-alpha] - 2026-12-29

### 跟版

- `LIGHT_TAG` `v0.7.0-alpha` → **`v0.8.2-alpha`**：办公灯塔跟版外部探测信标与后台扫描。
- `WEB_TAG` `v0.82.0-alpha` → **`v0.82.2-alpha`**：调查证据表展示外部归属 `not_exposed`、
  `inbound_match` / `marker_hops` / `dscp_cleared`。

## [0.33.9-alpha] - 2026-12-28

### 新增

- 办公灯塔 `wist-light-ctrl` 配置模板新增 `[external_scan]` 默认段（占位；办公灯塔不接收外部地址）。

### 跟版

- `LIGHT_TAG` `v0.5.0-alpha` → **`v0.7.0-alpha`**。
- `WEB_TAG` `v0.81.0-alpha` → **`v0.82.0-alpha`**：调查证据表支持外部地址可达性展示。

## [0.33.8-alpha] - 2026-12-28

### 跟版

- `WEB_TAG` `v0.80.1-alpha` → **`v0.81.0-alpha`**：调查证据表支持报告中英双语展示与暴露面
  本机入站观测展示。

## [0.33.7-alpha] - 2026-12-28

### 跟版

- `HARVEST_TAG` `v0.12.1-alpha` → **`v0.13.0-alpha`**：补齐负载均衡（CLB/SLB）与第一梯队
  网络对象字段（ENI、VPC 对等连接、云联网、NAT、网络 ACL）。

## [0.33.6-alpha] - 2026-12-28

### 跟版

- `WEB_TAG` `v0.80.0-alpha` → **`v0.80.1-alpha`**：调查证据表把 `side_effect=tcp_handshake_only`
  展示为「探测方式：仅 TCP 连接尝试（成功则握手即关，不发送应用层数据）」。

## [0.33.5-alpha] - 2026-12-28

### 跟版

- `LIGHT_TAG` `v0.4.0-alpha` → **`v0.5.0-alpha`**：灯塔侧网段 `[vantage].network` 上报与校验。
- `GATEWAY_TAG` `v0.99.1-alpha` → **`v0.100.0-alpha`**：白名单透传并校验 lighthouse 网段 CIDR。

### 新增

- 办公灯塔配置模板新增可选 `[vantage].network`；`scripts/init-light.sh` 优先取
  `LIGHT_NETWORK_CIDR`，留空时从宿主默认路由网卡探测 IPv4 CIDR（不从容器网卡猜测），
  非法 CIDR 在 localize 阶段直接报错退出；补 `dev/tests/light-config.test.sh` 用例。

## [0.33.4-alpha] - 2026-12-27

### 跟版

- `LIGHT_TAG` `v0.3.0-alpha` → **`v0.4.0-alpha`**：单任务端口上限提升到 256、双栈观测源 IP 归一为 IPv4。

### 变更

- 办公灯塔配置模板 `probe.max_targets_per_task` 从 16 调整为 256。

## [0.33.3-alpha] - 2026-12-27

### 修复

- CA 自签改用 CSR + `x509 -req -signkey -extfile`（不再用 `req -x509 -addext`）：
  避免 OpenSSL 1.1.1 下 basicConstraints 重复导致 `openssl verify` 失败、web 叶证书每次 localize 重签。
  覆盖网关 CA / agent CA / web CA；同步补强证书回归测试。

## [0.33.2-alpha] - 2026-12-27

### 跟版

- `WEB_TAG` `v0.79.0-alpha` → **`v0.80.0-alpha`**：调查证据表结论先行、状态与证据备注可读性整理。

## [0.33.1-alpha] - 2026-12-27

### 修复

- `scripts/init-gateway.sh`：agent CA CSR 改用 `-sha384`（P-384 密钥的签名摘要必须与曲线匹配）；
  已有 CSR 若公钥曲线与签名摘要不匹配则自动重建（同 key / 同 subject）。
  此前 P-384 密钥用默认 SHA-256 签的 CSR 会被中心按签名算法 OID 推断成 `prime256v1`，
  签出 SPKI OID 与公钥（P-384）不符的不可用 `agent-ca.center.pem`，共享灯塔 mTLS
  握手报 `UnknownCA`（`invalid peer certificate: UnknownIssuer`）。

### 升级注意

- 已有栈升级后 `gops sys localize` 会自动重建坏 CSR；还需让 gwlinkd 重签
  `identity/gateway/public/agent-ca.center.pem`（删除旧文件后重启 gwlinkd 或等下一轮重签），
  并让 agent 重新签发/续期客户端证书，才能带上新的中间 CA 链。

## [0.33.0-alpha] - 2026-12-27

### 跟版

- `GATEWAY_TAG` `v0.98.0-alpha` → **`v0.99.1-alpha`**：办公灯塔运行态开关、暴露面等级 0..4，
  弱口令字典包解析限制 tar 成员大小。
- `WEB_TAG` `v0.78.1-alpha` → **`v0.79.0-alpha`**：探测灯塔开关与暴露面等级 Tab。

### 变更

- 精简办公灯塔配置：删除 `LIGHT_VANTAGE_KIND` / `LIGHT_LIGHTHOUSE_ID` / `LIGHT_TENANT_ID` /
  `LIGHT_PUBLIC_ENDPOINT` / `LIGHT_CENTER_ENDPOINT` / `LIGHT_POLL_INTERVAL_SECONDS` /
  `LIGHT_REGISTER_ON_START`；`scripts/init-light.sh` 固定推导 kind / lighthouse_id / tenant /
  public endpoint / center endpoint，并修复 IP `WEB_DOMAIN` 时主 SAN 写成 DNS 的问题。
- `scripts/init-light.sh` 增加中心 CA-G 根投影：`identity/gwlinkd/gateway-client-ca.pem`（「证书下发」落盘）
  → `identity/light/gateway-client-ca.pem`（源缺失时保留旧投影）。

## [0.32.0-alpha] - 2026-12-27

### 跟版

- `GATEWAY_TAG` `v0.97.0-alpha` → **`v0.98.0-alpha`**：agent 证书链支持中心签发的中间 CA
  （`[agent].ca_chain_file`）；`weak-password-dictionary:poll` 响应透传字典制品版本。
- `LIGHT_TAG` `v0.2.0-alpha` → **`v0.3.0-alpha`**：支持以中心网关客户端 CA 作为唯一信任锚
  （A 方案），从中间 CA 读取 `gateway_id` 校验身份；测试许可新增 `gateway_id` 字段。

### 新增

- `scripts/init-gateway.sh` 为网关 agent CA 生成 CSR（`identity/gateway/public/agent-ca.csr.pem`），
  供 gwlinkd（≥ `0.33.0-alpha`）向中心签发中间 CA；网关配置模板新增
  `[agent].ca_chain_file = "identity/public/agent-ca.center.pem"`。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步。

## [0.31.1-alpha] - 2026-12-26

### 跟版：gateway-web 0.78.1-alpha

- `WEB_TAG` `v0.78.0-alpha` → **`v0.78.1-alpha`**：修复中心托管控制台（`/gateways/<id>/console/`）
  代理模式识别（默认 `console-config.js` 注入空对象不再阻断代理前缀推导，修复「Agent 总览」等页面 404）。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步。

## [0.31.0-alpha] - 2026-12-26

### 新增

- **集成办公灯塔（`wist-light-ctrl`，internal vantage）**：新增 `wist-light-ctrl` 服务、
  `scripts/init-light.sh` 与 `sys/configs/light/` 模板，随 `localize` 幂等投影 mTLS 身份；
  网关配置模板固定 `[light].probe_records_url = "http://wist-light-ctrl:19501"`，探测记录经
  网关管理面 `GET /api/v1/admin/light/probe-records` 代理给「灯塔探测」页。
  新增 `LIGHT_*` 变量（`LIGHT_TAG` / `LIGHT_API_BIND_IP` / `LIGHT_API_HOST_PORT` / `LIGHT_VANTAGE_KIND` /
  `LIGHT_LIGHTHOUSE_ID` / `LIGHT_TENANT_ID` / `LIGHT_PUBLIC_ENDPOINT` / `LIGHT_CENTER_ENDPOINT` /
  `LIGHT_CENTER_HOST` / `LIGHT_POLL_INTERVAL_SECONDS` / `LIGHT_REGISTER_ON_START`）。
- **数据面指标帧整对象透传**：WPL 改用 `obj@metric` 捕获整个 metric 对象，OML 以
  `pipe read(metric) | get(key) | starts_with('')` 读取标签并用 `* = read(metric)` 原样透传未知
  label（如 `sink_group`）；`monitor.toml` 新增本地 JSONL 镜像 `monitor-jsonl` 供 agentd 的
  通用 FileMetrics 来源读取。
- 跟版组件：
  - `GATEWAY_TAG` `v0.96.2-alpha` → **`v0.97.0-alpha`**：暴露面等级管理面设置、弱口令字典端点、
    办公灯塔探测记录代理、调查命令透传灯塔通道字段；
  - `WEB_TAG` `v0.77.1-alpha` → **`v0.78.0-alpha`**：暴露面等级卡片、弱口令题面、灯塔探测与发现快照页面；
  - `LIGHT_TAG` → **`v0.2.0-alpha`**：灯塔出站向中心拉许可、发现端口认领与路径绑定验证。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步。

## [0.30.4-alpha] - 2026-12-24

### 跟版：gateway 0.96.2-alpha + gateway-web 0.77.1-alpha

- `GATEWAY_TAG` `v0.96.1-alpha` → **`v0.96.2-alpha`**：代理维护（维护员）开放调查授权与
  处置授权单的签发 / 撤销（不再 403 `admin_role_required`）；维护码过期 / 撤销返回明确
  `admin_credential_expired` / `admin_credential_revoked`，不再累计认证失败或被 429 覆盖。
- `WEB_TAG` `v0.77.0-alpha` → **`v0.77.1-alpha`**：明确展示维护码已被撤销 / 过期 / 不认识，
  中心托管模式引导到「资源管理」更新维护码；限流提示区分代理维护会话。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步。

## [0.30.3-alpha] - 2026-12-24

### 跟版：gateway-web 0.77.0-alpha

- `WEB_TAG` `v0.76.0-alpha` → **`v0.77.0-alpha`**；`GATEWAY_TAG` 保持 `v0.96.1-alpha`。
- gateway-web 0.77.0：中心托管模式下不再本地保存/发送网关维护码（由中心平台托管代发），
  401/403 提示引导联系管理员在「资源管理」更新；同时包含工作区已有的 Windows SysmonFlow / workSpec v2 改动。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步。

## [0.30.2-alpha] - 2026-12-23

### 修复

- `sys/setting/schema.yml` 的 `faces[].bind` 改为引用变量 `VM_BIND_IP`（默认 `127.0.0.1`），
  修复 `gops prj upgrade` 在 `regenerate` 阶段因 `values.schema_refs` 把字面量 `127.0.0.1`
  当成变量名而失败（`check-stack.sh --gate` exit 2）。compose 的 VictoriaMetrics 宿主端口绑定同步使用 `${VM_BIND_IP}`。

## [0.30.1-alpha] - 2026-12-23

### 修复

- `sys-prj.yml: backup` 改为显式收窄现场态清单，排除 `configs/gwlinkd/state`（宿主守护进程瞬态任务 / 升级运行态）与容器 `logs`，
  避免升级前备份因 gwlinkd 并发清理文件报 `No such file or directory` 失败（建议配合 `gops >= 2.12.1-alpha`）。

## [0.30.0-alpha] - 2026-12-23

### 新增

- 网关控制台代理中继：`gwlinkd.toml.tpl` 默认开启 `[gateway_proxy]`，中心可经 gwlinkd 访问本机 gateway-api
  （配套 **`wist-gwlinkd >= 0.31.0-alpha`**，旧版 gwlinkd 会忽略该段）。
- 数据面新增安全入口 `tcp_tls`（容器内 `9443`，宿主 `${WPARSE_TLS_PORT}` 默认 `9443`）：TLS + mTLS，
  服务端用独立叶证书 `identity/data-plane/data-plane-tls.{crt,key}.pem`（`gateway-ca` 签发，
  `EKU=serverAuth`，**SAN 只含 `wparse`**、不含站点域名；私钥只挂进 wparse），
  客户端证书由 `agent-ca` 校验；`tcp_src` 连接器 `allow_override` 支持 `tls`。
- 旧明文入口 `tcp_1`（容器内 `9000`，`${WPARSE_PORT}`）保留作为过渡期兼容入口；
  agentd 已优先走 `9443` 失败时回退 `9000`，机队切换后下线。
- wparse 管理面（容器内 `19090`）改用独立叶证书 `identity/wparse-admin/wparse-admin-tls.{crt,key}.pem`
  （SAN `127.0.0.1`/`localhost`，只挂进 wparse）；wparse 不再挂载网关控制面 `admin-tls` 私钥，
  避免 wparse 被攻破即拿到控制面服务端私钥；`scripts/init-wparse-admin.sh` 自动迁移旧工作根里的
  `wparse.local.toml` 证书路径。
- `harvest` 数据面上送切到 `wparse:9443`（mTLS：CA=`gateway-ca`，客户端证书由 bootstrap 换取）。
- VictoriaMetrics 宿主端口改为只绑 `127.0.0.1:${VM_PORT}:8428`（本栈内部走服务名），避免无认证指标端口对外暴露。
- `GATEWAY_TAG` `v0.94.0-alpha` → **`v0.96.1-alpha`**：维护授权码（`wmg_…`）与管理员 / 维护员两种角色；
  `WEB_TAG` `v0.75.0-alpha` → **`v0.76.0-alpha`**：中心托管控制台（维护授权码 / 代理模式）与独立登录页。
- 配置/部署：`WPARSE_TLS_PORT=9443` 写入 `sys/setting/vars.yml` 与 `schema.yml`；compose 挂载新证书；
  `scripts/init-gateway.sh`/`dev/setup-domain.sh` 签发并幂等重签数据面与管理面叶证书；
  `backup-gateway.sh`、`README.md`、`sys-prj.yml` 同步。

### 注意

- 升级后执行 `gops sys localize` 生成/重签数据面与 wparse 管理面证书并迁移工作根配置，
  再重启 **wparse / gateway / harvest**（证书不热加载）；
- 上线前把 `tcp_tls.toml` 与 `07-tcp_src.toml` 的 `allow_override`（含 `tls`）同步到远端 `wp-infra` 仓，
  否则 `[project_remote.infra]` 整体覆盖会移除或弱化 `9443` 的 TLS 配置；
- 过渡期 `9000` 明文入口与 `syslog 1514` 仅应对受信网段开放，公网只放 `443`/`8443`/`9443`；
  机队升级完成后关闭 `9000`。

## [0.29.0-alpha] - 2026-12-22

### 变更

- 数据面种子初始化改由镜像内的 `wpadm init --work-root /data --seed /seed` 负责（wp-labs/warp-parse#386）：
  受管顶层目录 `conf` / `models` / `topology` / `connectors` 与 `wparse.local.toml` 仅在目标不存在时从只读种子初始化；
  已有目录（包括空目录）保持原样，不补文件、不刷新内容；整个受管目录被删后，下次启动恢复栈默认。
  内容更新仍由 `[project_remote]` 远程发布整体覆盖；纯种子站点升级不会从发布包获得已有目录的新增文件或内容更新。
- 移除 `seed-follow` 机制（清单、入口刷新代码与旧门禁）；新增 `dev/tests/seed-init.test.sh` 钉住 compose 接线、调用顺序与 `WPARSE_TAG` 最低版本。
- `WPARSE_TAG` `0.41.0-alpha` → **`0.43.0-alpha`**：上游 `v0.43.0-alpha` 包含本栈使用的幂等 seed bootstrap 能力；镜像已在 GHCR 与 TCR 确认存在。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。
- `README` 挂载约定与排障表同步。

### 注意

- 升级后先在工作目录执行 `gops sys localize`（把新的 `WPARSE_TAG` 写进 `.env`），再 `gops run start` 重建数据面容器。
- 种子粒度是顶层受管目录：`topology` / `connectors` 父目录存在时，其内部缺失的子目录（如 `topology/sinks`）不会单独补回；需要恢复时删除整个受管目录或由远端重新发布。
- 其余组件镜像 tag 不变（`GATEWAY_TAG` / `WEB_TAG` / `VM_TAG` / `HARVEST_TAG`）。

## [0.28.2-alpha] - 2026-12-22

### 修复

- `HARVEST_TAG` `v0.12.0-alpha` → **`v0.12.1-alpha`**：修复采集器镜像发布标签
  （单架构只按 digest 推送、统一多架构 tag），避免制品分发按 semver 误选
  `-arm64` 单架构 tag；`v0.12.0-alpha` 在 TCR 上缺失导致 `0.28.1-alpha` 升级回滚。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成（一条值）。

## [0.28.1-alpha] - 2026-12-22

### 变更

- `HARVEST_TAG` `v0.11.0-alpha` → **`v0.12.0-alpha`**：第一梯队网络对象采集
  （腾讯云 / 阿里云 ENI、VPC 对等连接、云联网、安全组、NAT 网关、网络 ACL 与统一公网地址），
  类型级 `partial` 成功语义与运行报告失败类别；对齐两云真实 API 与分页响应。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成（一条值）。

### 注意

- 新采集值要等下一轮采集发出快照后才进入 atlas（计算区 `wist-atlas ≥ 0.18.0` 已支持第一梯队对象）。
- 其余组件镜像 tag 不变（`GATEWAY_TAG` / `WEB_TAG` / `WPARSE_TAG` / `VM_TAG`）。

## [0.28.0-alpha] - 2026-12-21

### 变更

- `GATEWAY_TAG` `v0.93.0-alpha` → **`v0.94.0-alpha`**：主机指标列表摘要与详情读出
  `cpu_usage_percent`，Windows 主机（无 load average）可由页面回落展示 CPU 使用率。
- `WEB_TAG` `v0.74.0-alpha` → **`v0.75.0-alpha`**：主机指标页 CPU 卡片/趋势无负载均值时回落
  CPU 使用率；升级任务创建支持按主机当前版本筛选目标；任务知识更新范围扩张改为显式确认；
  已托管包列表只显示最新 10 个版本（在用版本保留）。
- `KNOWLEDGE_PATH` `v0.23.0-alpha` → **`v0.25.0-alpha`**：新增 `windows-host-metrics` 采集单元
  （接入 `windows-base` 基线，要求 `agentd >= 0.75.0`）；`0.25.0` 目录要求 `wist-gateway >= 0.94.0`。
- 配套 Windows 主机 `wist-agentd` **`v0.75.0-alpha`**（逐核 CPU 采集 + 显示名/安装目录统一为
  `Wist Agent` / `C:\Program Files\Wist\WistAgent`，服务名仍为 `wist-agentd`）。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成，与 `sys/setting/vars.yml` 一致。

## [0.27.1-alpha] - 2026-12-21

### 变更

- 修复全新安装首次 `localize` 时数据面自检误报：工作根尚未由容器铺开种子（只有
  `init-wparse-admin` 预建的嵌套挂载点）时不再把空壳当成配置检查，避免 `localize` 被
  `/work/conf/wparse.toml` 读取失败阻断。
- 数据面自检逻辑迁入 Rust（`wist-stackcheck data-plane`，`scripts/check-data-plane.sh` 保留为选平台
  二进制 / `cargo run` 回落的薄壳），原判定分支与退出码语义不变，并补充 26 项 Rust 单元回归测试。
- 工作根先做骨架状态判定：未初始化空壳跳过（种子已单独检查），半初始化、路径不是目录、无权限读取时
  直接明确报错退出；缺失或损坏的种子目录在启动检查容器前拦截，避免 Docker 以 root 在宿主创建同名目录。
- `.env` 读取失败与缺变量分开报错，路径含空格时 `-v` 参数保持完整；
  CI `scripts.yml` 新增 `stackcheck-test` 并纳入 `tools/stackcheck/**` 触发路径。

## [0.27.0-alpha] - 2026-12-20

### 变更

- `GATEWAY_TAG` `v0.91.1-alpha` → **`v0.93.0-alpha`**：Windows 机器远程安装（`install.ps1`、
  `windows_install_code`、zip 安装包身份 / 兼容性解析）；并含 0.92.0 的 `wist-contracts 0.24` /
  `SysmonFlow` 与 `windows-flow` 知识单元配套口径。
- `WEB_TAG` `v0.73.0-alpha` → **`v0.74.0-alpha`**：安装页新增 Windows 栏（PowerShell token / 重装标记，
  重装与批量同形），安装包录入支持 Windows 槽位（可留空），GitHub Release 一键解析覆盖 4 平台。
- `sys/merged_vars.yml` 同步更新（与 `sys/setting/vars.yml` 一致）。

## [0.26.0-alpha] - 2026-12-20

### 变更

- `WEB_TAG` `v0.72.0-alpha` → **`v0.73.0-alpha`**：工作授权页新增「任务知识更新」tab
  （全机队对齐旧版采集目录常驻工作，按 Agent 实例汇总工作/任务与偏离原因）；知识库页移除
  「锁在旧版目录的工作」卡片与「最近切换」区块；采集面大类与平台筛选的选中态增强。
- `GATEWAY_TAG` 保持 `v0.91.1-alpha`。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.25.1-alpha] - 2026-12-20

### 变更

- `GATEWAY_TAG` `v0.91.0-alpha` → **`v0.91.1-alpha`**：P1 契约口径同步（采集日志落盘的
  `family` / `unit` 注释与依赖 `wist-contracts 0.23.1`）。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.25.0-alpha] - 2026-12-20

### 变更

- `GATEWAY_TAG` `v0.90.1-alpha` → **`v0.91.0-alpha`**：目录更新时，已删除采集面的旧常驻工作
  在对齐中归为 `retired` 并自动退场（预演只报告，应用时撤回并通知 Agent）；对齐结果新增
  `retired` 计数与明细。
- `WEB_TAG` `v0.71.0-alpha` → **`v0.72.0-alpha`**：单机「链接」页改名「工作状态」并排第一位，
  新增工作与任务面板（常驻工作 / 本机残留 / 采集任务 / 一次性任务）、更新任务、
  撤销历史任务与单条撤回；主机名统一小写；知识库页旧锁口径修正与 `retired` 展示。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.24.1-alpha] - 2026-12-20

### 变更

- `GATEWAY_TAG` `v0.90.0-alpha` → **`v0.90.1-alpha`**：网关镜像发布改为单一多架构 tag，
  不再发布 `-amd64` / `-arm64` 单平台镜像。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.24.0-alpha] - 2026-12-20

### 变更

- `GATEWAY_TAG` `v0.89.0-alpha` → **`v0.90.0-alpha`**：采集面收敛至 19 面 / 40 单元，
  删除空转与冗余采集面（`MiscSystem` / `NetworkService` / `NetworkFirewall` / `PrivacyTcc` /
  `GatekeeperQuarantine` / `DevToolchain` / `ComputeWorkload` / `BackupJob`）；
  明确 `CrashPanic` / `KernelSystem` / `RebootPower` 归属，新增 `linux-crash-panic-dmesg` 兜底单元，
  下线 `dmesg:nvidia-xid`。
- `WEB_TAG` `v0.70.0-alpha` → **`v0.71.0-alpha`**：采集面分组重组为 5 组
  （主机与操作系统、认证与安全、网络、数据与应用、容器与计算）。
- `KNOWLEDGE_PATH` `v0.21.0-alpha` → **`v0.23.0-alpha`**：知识库目录同步 `catalog_version = 42`，
  19 面 / 40 单元全部 `active`。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.23.0-alpha] - 2026-12-20

### 变更

- `GATEWAY_TAG` `v0.87.0-alpha` → **`v0.89.0-alpha`**：采集正交化收尾与敏感度 v3 物化、
  采集结果去旧 `status` / `detail` 兼容字段、删除 `WorkProposal` / `proposal_id`、
  敏感度租户覆盖变更重算已有工作。
- `WEB_TAG` `v0.68.0-alpha` → **`v0.70.0-alpha`**：采集状态与工作视图对齐新模型，
  去掉旧字段回退与 `proposalId`，补充 D10 `collection_targets` 与采集面正交轴展示。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.22.0-alpha] - 2026-12-19

### 变更

- `GATEWAY_TAG` `v0.86.0-alpha` → **`v0.87.0-alpha`**：知识库旧版目录工作批量对齐接口
  `POST /api/v1/admin/knowledge/locks:reconcile`（`dry_run` 缺省 true；等价只重贴
  `catalog_version` 不打扰 Agent，收缩自动应用，范围扩张需 `allow_expand: true`，
  派生失败保留原锁并给出原因；支持 `agent_id` / `family` 过滤）。
- `WEB_TAG` `v0.67.0-alpha` → **`v0.68.0-alpha`**：知识库页「锁在旧版目录的工作」支持
  预演与一键应用等价/收缩项、列出需确认的扩张项与失败原因；修复调查页无参数题面
  默认携带 `top` 被网关以 `investigation_bad_params` 拒绝，并展示网关 `detail`。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.21.0-alpha] - 2026-12-19

### 变更

- `GATEWAY_TAG` `v0.85.0-alpha` → **`v0.86.0-alpha`**：升级计划支持放弃 / 取消，
  Atlas 数据快照开放读口，审批终端安装包含 `wist-approve-svc`，管理面 TLS 统一 P-384。
- `WEB_TAG` `v0.66.0-alpha` → **`v0.67.0-alpha`**：侧边栏与授权页重排、主机链接页、
  单机调查 / 处置授权、升级新建 / 放弃计划、知识库并入采集指南、`安装包` 改名「制品管理」。
- 栈证书脚本统一 EC P-384（CA / 叶证书，`keyUsage` 仅 `digitalSignature`）。
- 新增 `gx run test` 入口与 `dev/tests/run-all.sh`，统一跑 `dev/tests/*.test.sh`；
  ivsrep 测试在无上游仓时回落栈种子，data-plane 配置测试在 wparse 版本落后时明确跳过。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.20.9-alpha] - 2026-12-18

### 变更

- `GATEWAY_TAG` `v0.84.0-alpha` → **`v0.85.0-alpha`**：调查定义正交化 ——
  调查收敛为 7 个 `EvidenceTable` 题面，迁出诊断 / 限时观测 / 事实抽取三条独立通道，
  并按题面强类型校验参数（拒绝跨题/未知参数）。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

### 注意

- 新迁出通道需配套 `wist-gwlinkd >= 0.28.0-alpha`、`wist-agentd >= 0.70.0-alpha`；
  调查报告新增证据 `kind` 需 `wist-evidence >= 0.10.0-alpha`；
  中心管理面/开放面需 `wist-center >= 0.50.0-alpha`。
- 控制台前端当前仍是 `v0.66.0-alpha`（菜单拆分 P5 尚未发布）：
  旧调查入口会收到网关返回的题面迁移提示。

## [0.20.8-alpha] - 2026-12-18

### 变更

- `WEB_TAG` `v0.65.0-alpha` → **`v0.66.0-alpha`**：调查页与授权页补 `flow-watch`（限时内网流量观测）
  入口与参数表单（`duration_seconds` / `cidrs` / `ports` / `ifname`）。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

## [0.20.7-alpha] - 2026-12-18

### 变更

- `GATEWAY_TAG` `v0.83.0-alpha` → **`v0.84.0-alpha`**：新增限时流量观测调查题目
  `flow-watch`（issue #68），转发 `duration_seconds` / `cidrs` / `ports` / `ifname`
  并在网关侧校验后夹紧下发。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

### 注意

- 限时流量观测需 `wist-agentd ≥ 0.69.2-alpha`（含到期 `partial_reason=expired` 与即时停采修复）
  及 `wist-center ≥ 0.48.3-alpha`（开放面参数前置校验）。

## [0.20.6-alpha] - 2026-12-17

### 变更

- `GATEWAY_TAG` `v0.82.0-alpha` → **`v0.83.0-alpha`**：依赖 `wist-contracts 0.19`，
  内网关注来源 `InternalFlow` 改名 `WatchFlow`（issue #68）。
- `KNOWLEDGE_PATH` `v0.20.0-alpha` → **`v0.21.0-alpha`**：单元改名
  `linux-watch-flow`（`catalog_version 37`），配套 `wist-gateway ≥ 0.83.0`。
- `sys/merged_vars.yml` 由 `gops sys resolve` 重新生成。

### 注意

- 内网关注面采集需 `wist-agentd ≥ 0.68.0-alpha`（授权 `kind = "WatchFlow"`）；
  已授权的旧 `InternalFlow` 工作需重新授权。

## [0.20.5-alpha] - 2026-12-17

### 变更

- `GATEWAY_TAG` `v0.81.0-alpha` → **`v0.82.0-alpha`**：依赖 `wist-contracts 0.18.2`，识别 `InternalFlow`
  内网关注来源（issue #68）。
- `KNOWLEDGE_PATH` `v0.19.0-alpha` → **`v0.20.0-alpha`**：知识库新增 `linux-internal-flow` 单元
  （`catalog_version 36`），配套 `wist-gateway ≥ 0.82.0`。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。
- 移除开发态 `dev/svc.sh` 及 `dev/README.md`、`dev/push-images.sh`，精简 README 与脚本中对其的引用。
- 网关配置模板补充注释掉的 `[open_data]`（第三方只读数据面）示例。

### 注意

- 内网关注面采集需 `wist-agentd ≥ 0.67.0-alpha`；证据存储需 `wist-evidence ≥ 0.9.0-alpha`
  （新增 `internal_flow_session` 表）。

## [0.20.4-alpha] - 2026-12-17

### 变更

- `GATEWAY_TAG` `v0.80.0-alpha` → **`v0.81.0-alpha`**：调查面词表补齐 `process` / `sessions` / `packages`（issue #6）。
- `WEB_TAG` `v0.63.0-alpha` → **`v0.65.0-alpha`**：调查页与授权页支持 `process` / `sessions` / `packages`
  （并包含 `logins`），采集记录改为自动/手动统一时间线。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成。

### 注意

- 配套 `wist-agentd ≥ 0.66.0-alpha`（产出进程扩展事实）与 `wist-atlas ≥ 0.17.0-alpha`
  （接收 `atlas.in.extfact.v1` 并合并进进程视图）。

## [0.20.3-alpha] - 2026-12-16

### 变更

- `GATEWAY_TAG` `v0.78.0-alpha` → **`v0.80.0-alpha`**：
  - 调查面新增 `logins`（登录历史调查）；
  - 调查下发支持 `on_busy=queue`：同一主机已有未回执调查时按 FIFO 排队（最多 3 条等待，
    不取代在飞那条），队列满仍回 409；
  - `409 investigation_in_flight` 带 `retry_after_seconds` 与在飞命令；`202/409/429` 统一带
    `quota.limit / remaining / reset_at`；机队视图新增 `investigation_runtime`。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成（`GATEWAY_TAG`）。

### 注意

- 宿主侧 `wist-gwlinkd` 不在本栈内：要让中心透传 `on_busy` 与调查运行态，需同时升级
  `wist-gwlinkd ≥ 0.27.0-alpha`；旧 gwlinkd 忽略新字段，不影响基础调查。

## [0.20.2-alpha] - 2026-12-15

**云资产采集页显示上次 / 下次自动采集时间。**

### 变更

- `GATEWAY_TAG` `v0.77.0-alpha` → **`v0.78.0-alpha`**：新增采集器调度状态上报端点
  `POST /api/v1/harvest/schedule:report`（mTLS，独立端点不改 v1 既有报文）；
  `harvest_worker` 记录 `last_auto_run_*` / `next_auto_run_at` / `schedule_reported_at`，
  由 `GET /api/v1/admin/harvest/workers` 返回。
- `WEB_TAG` `v0.62.2-alpha` → **`v0.63.0-alpha`**：「云资产采集」页 Worker 表新增
  「自动采集」列，展示上次自动轮次时间 / 成功失败 / 失败原因与下次自动采集时间。
- `HARVEST_TAG` `v0.10.0-alpha` → **`v0.11.0-alpha`**：常驻调度上报上次自动轮次
  （定时 / 重试，不含手动）与下次定点（含抖动）；旧网关 404 时静默降级。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成（三条值）。

### 注意

- 三个组件一起跟版；采集器升级后首次上报会刷新下次时间，上次时间在完成一轮自动采集后出现。
- 其余组件镜像 tag 不变（`WPARSE_TAG` / `VM_TAG` / `KNOWLEDGE_PATH`）。

## [0.20.1-alpha] - 2026-12-15

**跟版采集器 0.10.0：腾讯云子网补齐 NetworkAclId。**

### 变更

- `HARVEST_TAG` `v0.9.0-alpha` → **`v0.10.0-alpha`**：
  - 腾讯云 `DescribeSubnets` 对部分子网不返回 `NetworkAclId`（如关联默认 ACL）时，
    每个地域额外分页调用 `DescribeNetworkAcls`，用 ACL 的 `SubnetSet` 反查补全；
    子网响应自带的值优先，兜底失败只告警不阻断库存；
  - 同步补充阿里云账号开通文档（RAM 策略与分域错误码）。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成（一条值）。

### 注意

- 新采集值要等下一轮采集发出快照后才进入 atlas（计算区 `wist-atlas ≥ 0.13.0` 已支持该字段）。
- 其余组件镜像 tag 不变（`GATEWAY_TAG` / `WEB_TAG` / `WPARSE_TAG` / `VM_TAG`）。

## [0.20.0-alpha] - 2026-12-13

**跟版网关 0.77.0 / 知识库 0.19.0：Windows Server 主机进内容层。**

此前 Windows 主机接入后“装上了、数据也上报了，但一个采集面都不开”—— 内容层的平台闭集
只有 macos / linux。这一版把网关与知识库一起跟到位。

### 变更

- `GATEWAY_TAG` `v0.76.1-alpha` → **`v0.77.0-alpha`**：
  - 内容平台闭集直接取契约 `DISCOVERY_PLATFORMS`（内容与发现同一份词表），
    family / unit / pack / template / 采集就绪度一起认识 `windows`；
  - 机器类别加 `WindowsServer`，windows 的基线类别落到它；
  - 用途规则表的平台闭集复用同一份（手抄数组会让知识库补 windows 用途册时拒载整包）；
  - 「每个平台必须有基线包」放宽为「**有单元的**平台必须有基线包」。
- `KNOWLEDGE_PATH` `v0.18.0-alpha` → **`v0.19.0-alpha`**（顺带跨过 0.18.1）：
  - windows：三个事件日志单元（System / Application / Security，进程内 EvtApi）、
    `windows-base` 基线包、`windows-server` 模板、`windows-v1` 用途册；
  - 0.18.1：覆盖网全流量面的网卡改成 `target = "platform"`（由网关按主机替换成 `iface:<名>`）。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成（两条值）。

### 注意

- **Windows 主机需要 `wist-agentd ≥ 0.62.0`**（Windows v1 首次发布在 0.62.0，最新 0.62.1）。
  本栈不钉 agentd，走现有升级通道。
- 初始知识包是 `-alpha`（成熟度 experimental），而 `KNOWLEDGE_ALLOWED_MATURITY` 产品默认
  是 `stable,unknown` —— 要激活这份内容，在**站点覆盖层** `values/<system>/sys_value.yml` 里
  加 `stable,unknown,alpha`（生产站请按需评估，不要盲改产品默认）。
- `WEB_TAG` 不动（`v0.62.2-alpha` 已是最新）；`WPARSE_TAG` 不动。

## [0.19.69-alpha] - 2026-12-11

**跟版网关 0.76.1 / 前端 0.62.2：改指定网卡当场生效，流面不再谎报。**

### 变更

- `GATEWAY_TAG` `v0.76.0-alpha` → **`v0.76.1-alpha`**：`flow-interface` 写入/删除后**当场重算**
  `NetworkFlow` 工作参数（不再只排 `refresh(facts)`，也不再只碰 `auto:baseline` 的面），并覆盖
  `paused` 的面。已配网卡的机器再保存一次同名网卡是幂等的，不会多 bump `plan_version`。
- `WEB_TAG` `v0.62.1-alpha` → **`v0.62.2-alpha`**：`InterfaceFlow` 重新算可采（不再显示
  「未接 · 未知类型」），流面单独一行「常驻观测 · 公网面 / 全流量面（wt0）」
  （不再报「在采（0）— 没有今天能采的日志文件」）。
- `sys/merged_vars.yml` 由 `gops sys update` 重新生成（两条 tag）。

### 注意

- **指标要等 agentd 升级**：`system_network_interface_*` 需要 `wist-agentd ≥ 0.61.3`
  （依赖 `wist-metrics 0.24.2`）。本栈不钉 agentd，走现有的升级通道。
- 流记录本身不受影响：`wist.nic_flow/v1` 在 0.61.0 起就有。

## [0.19.68-alpha] - 2026-12-11

**跟版前端 0.62.1：指定网卡可选可填。**

### 变更

- `WEB_TAG` `v0.62.0-alpha` → **`v0.62.1-alpha`**：候选网卡取自本机事实摘要
  （`network_addresses` 第一段），输入框带 `datalist` 提示，仍允许手填。
- `sys/merged_vars.yml` 由 `gops sys resolve` 重新生成（只有 `WEB_TAG` 一条）。

## [0.19.67-alpha] - 2026-12-11

**跟版前端 0.62.0：全流量面的「指定网卡」在页面上可配。**

### 变更

- `WEB_TAG` `v0.61.1-alpha` → **`v0.62.0-alpha`**：Agent 详情的 `NetworkFlow` 卡片展开后
  新增「指定网卡（全流量面）」（读写 `…/agents/{id}/flow-interface`，网关 0.76+）。
- `sys/merged_vars.yml` 由 `gops sys resolve` 重新生成（只有 `WEB_TAG` 一条）。
- `GATEWAY_TAG` 已是 `v0.76.0-alpha`（0.19.66 起的），本版不改。

### 顺序

- 前端新字段依赖网关 0.76 的端点：旧网关（<0.76）上该字段会显示读取错误，其余采集面不受影响；
  本栈两个 tag 同一次发版，拉起时网关已是 0.76。

## [0.19.66-alpha] - 2026-12-11

**跟版：网关 0.76.0 —— 全流量面的网卡按主机指定（`InterfaceFlow:platform`）。**

### 变更

- `GATEWAY_TAG` `v0.75.2-alpha` → **`v0.76.0-alpha`**：新增
  `GET/PUT/DELETE /api/v1/admin/agents/{id}/flow-interface`，派活时把目录里的
  `target = "platform"` 落实成 `iface:<本机配置的名字>`；没配就不派（待配置，不是失败）。
- `sys/merged_vars.yml` 由 `gops sys resolve` 重新生成（只有 `GATEWAY_TAG` 一条）。

### 兼容与顺序

- 目录**还没**改成 `platform`（知识库 0.18.1 才改）：本版先上镜像，现有 `linux-overlay-flow`
  继续按 `iface:wt0` 派（行为不变）。
- 旧网关 0.75.2 不认识 `flow-interface` 端点（404），但派活行为正确 —— 回滚只需把
  `GATEWAY_TAG` 改回去再 localize + 重启。

## [0.19.65-alpha] - 2026-12-10

**跟版：网关 0.75.2 / 知识库 0.18.0 —— 覆盖网接口（`wt0`）全流量采集面。**

### 变更

- `GATEWAY_TAG` `v0.75.1-alpha` → **`v0.75.2-alpha`**。网关本身只升了依赖
  （`wist-contracts` 0.17.5）：来源词表与 target 语法都在契约里，网关不手抄，所以
  零代码改动就认得新采集面 `InterfaceFlow`。
- `KNOWLEDGE_PATH` `v0.17.0-alpha` → **`v0.18.0-alpha`**：目录新增单元 `linux-overlay-flow`
  （`InterfaceFlow:iface:wt0`，事实门 `/sys/class/net/wt0`，`catalog_version` 32）。
- `sys/merged_vars.yml` 由 `gops sys resolve` 重新生成（只有这两条变）。

### 顺序与兼容

- **网关必须先于知识库**：旧网关在**装载期**校验来源词表，遇到 `InterfaceFlow` 会把整份目录
  判为失败（unknown source kind），不是静默丢那一条。本栈两个变量同一次发版，容器拉起时
  网关已是 0.75.2，顺序满足；但**已部署的其他站点**升级时也要先换网关镜像再激活新包。
- 知识库包的 `compat.json` 已声明 `requires.wist-gateway >= 0.75.2`（网关装载时按它挡）。
- `KNOWLEDGE_ALLOWED_MATURITY` 仍是 `stable,unknown`：`-alpha` 包**预置但默认不可激活**，
  测试 / 演示站按原约定覆盖成含 `alpha` 后才会生效。
- 采集侧要求 agentd **≥ 0.61.1**（单元级 `min_agentd_version`）：旧 agentd 在预检就判
  `agent_too_old`，不会被派下去再报 `unsupported`。
- 口径：覆盖网记录正文是 `wist.nic_flow/v1`，指标走 `system_network_interface_*`，
  **不进** `system_network_internet_*`；两族不得相加。

## [0.19.64-alpha] - 2026-12-10

**跟版核心引擎 `wist-stackcheck-core` 0.3.2：栈结构也是数据，tls / prereq / 挂载源判据合一。**

### 变更（跟版 `wist-stackcheck-core` 0.3.0 → 0.3.2）

- **`tools/stackcheck/src/profile.rs` 已删**：渲染对 / 占位值文件 / 密钥文件 / 私钥根 /
  项目名回落搬进 `sys/setting/schema.yml`；判据本体仍在本栈 `checks.rs`。
- `tls.san_covers_domain` 改用共享实现（证书路径从 `configs/gateway/wist-gateway.toml`
  的 `[server].tls_cert_file` 读，`search` 声明 `/config/...` ↔ 宿主的候选路径）。
  同时修正：`CENTER_API_DOMAIN` / `GIT_PROXY_DOMAIN` 标了 `san: false` —— 它们只给
  wparse 容器做 `extra_hosts`，不在网关叶证书里。
- `prereq.toolchain` 改用共享实现：要哪些命令由 `schema.yml` 的
  `prereq.commands` / `prereq.any_of` 声明（`bash` / `openssl` / `python3` /
  `sha256sum|shasum`）；「当前 PATH 阻断、守护进程 PATH 只 WARN」的口径不变。
- `prereq.container_gid` 与 `layout.bind_source_type` 已上提（core **0.3.1**）：
  compose 块解析 / 挂载源类型这些助手一并搬进共享引擎，本栈 `checks.rs` 只剩
  package / knowledge / identity / wparse 配置 / SAN 读脚本这些真专属判据。
- **这两条判据跟着 core 0.3.2 修了 4 处 compose 解析缺陷**（本栈是主要受益者 —— 它确实跑
  `prereq.container_gid` 与 `layout.bind_source_type`）：
  - 长语法字段顺序（`- source:` 开头的写法）以前整条挂载会被丢掉 → gid 判据还会把该服务
    当成「没有 bind 挂载」而跳过；
  - 服务名 / `user:` 的**行尾注释**会让整块服务或 `user:` 被误判；
  - 带引号的服务名不再把引号带进输出；
  - `user: "1000"`（只有 uid）的文案从「非数字」改为「推不出 gid」。

---

**接入共享引擎的新判据组（`values` / `stamp` / `port.unique` / `dns.face`）。**

### 新增

- `sys/setting/schema.yml`：本栈的变量契约与「面 / 域名」数据（判据逻辑在
  `wist-stackcheck-core`）。`site_required` 先只钉了 `WEB_DOMAIN`；
  `GWLINKD_LINK_TOKEN` 属于现场态（写在 `identity/gwlinkd/.env`），列在 `not_stack_vars`。
- `retired`：`CENTER_ENDPOINT` / `TRUST_BUNDLE` 在 **0.1.34** 已改名为 `GWLINKD_*`，但旧名写在
  现场值里一直没人拦（gops 对未声明的键静默忽略 —— 看着像信任锚没配，实际生效的是新键）。
  现在 `values.unknown` 直接报错并给出替代名；本机 `values/*/sys_value.yml` 里那个死键已删。
  域名清单也只在 `schema.yml` 的 `domains` 写一份（`profile.rs` 里的 Rust 常量已删，
  与 center-stack 同一形态）。
- 新判据：`values.unknown`（现场值里的键拼错 / 旧名 / 已删）、`values.site_required`、
  `values.schema_refs` / `values.undeclared`（契约与模板引用自检）、
  **`port.unique`**（宿主端口冲突）、`dns.face`（对外域名能否解析，`--only dns`）。
  `exposure.public_surface` 在本栈是**跳过的**：本栈 web 的绑定写死在 compose 里，
  没有绑定变量可给，契约就不声明 `public_surface` —— 不再去猜一个 `WEB_BIND_IP`。
- `scripts/deploy-stamp.sh` + `flow start`：把「本次 localize 产出了什么」固化成逐文件
  sha256（`.run/deploy.json` + `.env` 的 `WIST_DEPLOY_STAMP`），`gx run start` 先对盘再启动。
  `identity/gwlinkd/credential.json` 读不到时记为 `!unreadable`（不静默跳过、也不崩）。
- `flow diagnose` 改成三轮：`--only stamp` → `--only dns` → 全量（跳过 stamp，避免重复 code）。

### 依赖

- `wist-stackcheck-core` → **0.2.0**（本地联调期先用 `[patch.crates-io]` 指路径，发版后删掉）。

> 本地 `bin/<triple>/wist-stackcheck` 是旧预编译件；开发态想让新判据生效，
> 删掉它让 `check-stack.sh` 回落 `cargo run`（发布包会带新的预编译件）。

### 依赖

- `wist-stackcheck-core` → **0.2.1**（crates.io registry）。本地联调用的 `[patch.crates-io]`
  本地路径已删 —— 否则发布包里的 `Cargo.toml` 会指向一个不存在的相对路径。

## [0.19.63-alpha] - 2026-12-09

**跟版网关 0.75.1 / 前端 0.61.1：调查页多了个题目 `diagnose`（把 `agentd diagnose` 搬到网关上跑）。**

### 变更

- `GATEWAY_TAG` → **`v0.75.1-alpha`**：调查题目词表新增 `diagnose`（`[investigations] allowed_topics`
  不配 = 全开放，与其它题一致）。
- `WEB_TAG` → **`v0.61.1-alpha`**：调查页与「调查授权」面板的下拉框出现
  `diagnose（全量本机诊断）` / `全量本机诊断`。
- `VM_TAG` / `WPARSE_TAG` 不变。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步抬档。

### 升级注意

- **题目能不能用取决于 agentd**：`capabilities.surfaces` 里要有 `diagnose`，即 agentd ≥ **0.59.1**。
  栈不包含 agentd，它要单独升。旧 agentd 上页面会如实说「这台 Agent 不支持这个调查面」。
- 调查授权**默认全关**：先在「调查授权」里给目标机器勾上 `diagnose`，否则下发会被拒（403）。
- 调查有每机每小时配额（`[investigations] max_per_agent_per_hour`）。

### 升级后验证点

1. 页面角落版本号：网关 `0.75.1` / 前端 `0.61.1-alpha`，栈 `0.19.63`；
2. `/api/v1/version` → `0.75.1` / `0.19.63`；
3. 调查页下拉框出现 `diagnose（全量本机诊断）`；
4. 对已升级 agentd（≥ 0.59.1）的机器下发后，报告里 `主机流记录` 一节就是 `agentd diagnose`
   的 `flows.status`（采集态 / scope / 网卡 / collected / sent / pending / 丢弃拆分 / 内核丢包 / last_error）。

## [0.19.62-alpha] - 2026-12-09

**跟版网关 0.75.0 / 前端 0.61.0：总览页能看见「流量数据缺了多少」。**

### 变更

- `GATEWAY_TAG` → **`v0.75.0-alpha`**：`/api/v1/admin/agents/overview` 每台 agent 新增
  `selfObservation.flowDelivery` —— 近 1 小时的 `collected` / `sent` / `retried` / `dropped` 增量，
  以及此刻的 `pendingRecords` / `pendingBytes` / `pendingOldestAgeSeconds`。
  四个数缺一不可：只有「丢了多少」没有分母时，判断不了这算不算事故；
  不变量 `collected = sent + pending + dropped`（重发只在 `pending → sent` 移动，**不进** `collected`）。
- `WEB_TAG` → **`v0.61.0-alpha`**：机队卡片多一行「流量投递」（送达/采集 · 重发 · 丢弃 · 待发）；
  机队表格「采集 / 上送」列新增 `流量丢弃 N` / `流量待发 N` 胶囊；
  「需要关注」新增「近 1 小时丢弃了 N 条流量记录」。
- `VM_TAG` / `WPARSE_TAG` 不变。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步抬档。

### 升级注意

- **这些数字来自 agentd 0.59.0-alpha 的 `agent_flow_*` 指标**。栈只装网关与前端，
  agentd 要单独升到 `0.59.0-alpha`；否则卡片那行显示「—」（老 agentd 没有这些序列），不是坏了。
- 页面读数经 VictoriaMetrics 查询；VM 不可达时同样显示「—」。

### 升级后验证点

1. 页面角落版本号：网关 `0.75.0` / 前端 `0.61.0-alpha`，栈 `0.19.62`；
2. `/api/v1/version` → `0.75.0` / `0.19.62`；
3. 总览页卡片出现「流量投递」行（agentd 已升级且近 1 小时有流量时）；全 0 时不显示属正常；
4. 目标机 `agentd diagnose` 的 `flows.status` 出现 `pending=` / `retried=` / 三个丢因，
   可当场核 `collected = sent + pending + dropped`。

## [0.19.61-alpha] - 2026-12-08

**跟版网关 0.74.0：高频运行态进内存，状态心跳不再写 SQLite（写量 ≈ -93%）。**

### 变更

- `GATEWAY_TAG` → **`v0.74.0-alpha`**：
  - agent 心跳 / 机器画像 / 证书状态 / 网关自观测采样 / gwlinkd 心跳轨迹 全部改走内存；
    `agent_instances`、`agent_certificate_status`、`gateway_self_state_history`、
    `gateway_linkd_status(_history)` **停写但保留**（回滚安全，0.75 再删）。
  - 命令队列 / 事实摘要 / 工作序号 仍落库（重启不能丢 / 体积太大 / 必须单调）。
  - 重启后最多 30s 页面恢复；期间显示库里的「上次已知」，不闪空白。
  - 过期命令清理节流到 5 分钟一次（TTL 是 60 分钟）。
  - 前端不变（仍 `v0.60.2-alpha`）。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步抬档。

### 升级后验证点

1. `/api/v1/version` → `0.74.0` / `0.19.61`；
2. 页面「网关自观测」「互联」曲线**从重启时刻重新开始**（预期，不是故障）；
3. agent 列表的版本/CPU/最后在线仍每 30s 刷新（读来自内存 overlay）；
4. 重启后 ≤30s 内在线数会先显示上次已知，不是 0。

## [0.19.60-alpha] - 2026-12-08

**跟版网关 0.73.3：修状态心跳被 SQLite `SQLITE_BUSY_SNAPSHOT`（517）打成 500。**

### 变更

- `GATEWAY_TAG` → **`v0.73.3-alpha`**：状态上报的短写事务改 `BEGIN IMMEDIATE`（`begin_write`），
  现场累计 19,977 条 `database is locked`（517）消失；新增 **7 条**用例（并发与排队两类
  对旧代码必红），并补上等锁 ≥1s 的告警行。前端不变（仍 `v0.60.2-alpha`）。
- `sys/merged_vars.yml` 与 `sys/setting/vars.yml` 同步抬档。

## [0.19.59-alpha] - 2026-12-08

**跟版网关 0.73.2 / 前端 0.60.2：补丁轮（一个行为补全 + 文案与日志）。**

### 变更

- `GATEWAY_TAG` → **`v0.73.2-alpha`**：
  - **方案 A 补全**：自动开的面在**事实内容变了**时重算 spec（机器后来装了 k8s、
    spec 还指着 docker 目录的那类“静默采不到”）；变了才落库 + `plan_version + 1`，
    没变不落库、不 bump 序列。人工 / 关键服务开的、暂停、撤回的行一律不动。
  - 「还没上报事实」的结论不再叫人点『预检』（没事实时探测命令入不了队，点了不会有事发生）；
  - 自动开面的日志改成「真开通时一条汇总」，`409` 降 `debug`、`5xx` 打 `warn`；
  - 新增 10 条用例钉住方案 A 的边界（判重路径开面、幂等、半途自愈、暂停不被恢复、
    服务面不自动开、平台不受支持不动作、spec 跟随事实、spec 未变不抬版本、人工/暂停不刷新）。
- `WEB_TAG` → **`v0.60.2-alpha`**：
  - 类别兜底收成一份 `effectiveMachineClassForHost`（分类行与已观测平台矛盾时信事实）；
  - 「没拿到平台事实」的提示同源修正。
- `sys/merged_vars.yml` 由 `gops sys resolve` 重新生成。

### 升级

现场无需改配置；知识库仍是 0.16 / 0.17 都行。

## [0.19.58-alpha] - 2026-12-08

**跟版网关 0.73.1 / 前端 0.60.1：修「agentd 在报、采集页却说没上报过」；基线面改为自动开通。**

### 变更

- `GATEWAY_TAG` → **`v0.73.1-alpha`**：
  - 修 0.73.0 的回归 —— 「自动落基线类别」只写在新内容路径，升级后存量机器（摘要未变、
    一直走判重）永远拿不到类别，页面因此把可派面全藏掉；判重路径现在也落类别。
  - **方案 A**：开箱状态的机器首次上报事实后，自动开通该平台**基线包**里采集就绪的面
    （Linux 11 / macOS 5）。服务面（DB / MQ / 网络服务）在 Feature 包里，**不会**被自动开；
    撤回是粘的（不会被下一轮上报复活），补到一半失败可下轮自愈。
- `WEB_TAG` → **`v0.60.1-alpha`**：没有分类行时用平台事实兜底到平台基线类别，
  「按采集面授权」页同源问题一并修。

### 升级后应当看到

- 从来没派过活的机器（如 `ent-bas-datafield-01`）**不需要人工点**：下一轮上报后
  自动出现 11 个系统面，agentd ≤ 30s 开始上送。
- 存量机器（已有工作）不受影响。
- macOS 只自动开 5 个（其余仍然 draft）。

## [0.19.57-alpha] - 2026-12-08

**跟版网关 0.73 + 知识库 0.17：采什么由事实决定，页面上的「用途判定」前置步骤消失。**

### 变更

- `GATEWAY_TAG` → **`v0.73.0-alpha`**：平台取自事实，模板按平台一份；已判成旧类别
  （`LinuxData` / `LinuxCompute` / `MacDev`）的机器回退到平台基线模板，**不需要重判**；
  首份事实到达即自动落基线类别，用途建议停产。
- `WEB_TAG` → **`v0.60.0-alpha`**：「归档用途判定」面板下线；类别 → 模板查找加平台基线回退，
  旧类别的机器不会再显示「没有任何可采的采集面」。
- `KNOWLEDGE_PATH` → **`v0.17.0-alpha/wist-knowledge-0.17.0-alpha.tar.gz`**：模板 5 → 2
  （`linux-host` + `macos`），面由单元的事实门裁剪；`requires.wist-gateway >=0.73.0`。

### 升级注意

- **三个 pin 必须一起升**：知识库 0.17 声明 `requires.wist-gateway >=0.73.0`，
  先上网关镜像再换知识库包（栈内一次 `gops prj upgrade` 会按顺序落地）。
- 升级后首轮会补一次路径探测（macOS/Linux 的 dev 包路径进了白名单），属正常现象。
- 页面上的机器类别只会显示 `LinuxHost` / `MacDaily`（平台基线）；旧判定记录不再影响采集范围，
  随「删除用途判定体系」一起下线。

## [0.19.56-alpha] - 2026-12-08

**跟版前端 0.59.0：Ubuntu 上不会再出现一堆假「部分失败」。**

### 变更

- `WEB_TAG` → **`v0.59.0-alpha`**：采集卡的「采集结果」不再把「本机没有这个路径」
  （跳发行版清单里的 RHEL 路径）画成问题；「在采（N）」扣掉不适用的来源，单列一句
  「本机无此路径（不适用）」。
- `GATEWAY_TAG` / `VM_TAG` / `WPARSE_TAG` 不变。

### 升级注意

- 本次只换前端镜像。前端的口径修复需要 agentd **≥ 0.58.4** 才会生效：旧 agentd 仍会把
  「本机没有这个路径」报成失败，页面就会继续显示黄灯。agent 的升级走网关的安装包 /
  升级通道，不随本次栈升级自动完成 —— **先升 agentd，再升栈**。

## [0.19.55-alpha] - 2026-12-07

**跟版前端 0.58.0：服务列表端点列不再撑破表格，上送失败不再标红。**

### 变更

- `WEB_TAG` → **`v0.58.0-alpha`**：端点列改一行一条（最多两行，其余折成「+N」），
  同一宿主发布多个端口时不再把最右边的「操作」列挤出视口；已有待审批采集单的实例
  改为提示 + 跳审批页（不再红错栏），动作位显示「待审批 / 待签发」；审批页安装命令
  默认预选 Linux x86_64；「近 1 小时指标帧上送失败」降为琥珀色，不再与真故障同色。
- `GATEWAY_TAG` / `VM_TAG` / `WPARSE_TAG` 不变。

### 升级注意

- 只换前端镜像，无配置项变化。`gops prj upgrade -v 0.19.55-alpha` 后前端容器会按新的
  `WEB_TAG` 重建；打开页面后核对角落版本号为 `0.58.0-alpha`。

## [0.19.54-alpha] - 2026-12-07

**数据库 / 中间件指标的序列 label 不再被数据面静默丢掉。**

### 修复（OML 的 label 白名单落后于指标定义）

- `agent_uplink_metrics_frame` 的 OML 把可透传的序列 label 一个个列出来，但漏了
  `op` / `backend` / `wait_type` / `table` / `slot` / `group` / `topic` / `user` /
  `replica` / `pid`。现场表现：agentd 上送 42 条
  `pg.io.bytes.total{op,backend}`，VictoriaMetrics 里只剩 1 条、且没有任何 label
  （后写覆盖前写）。
- 一类指标全中招：PG 的 IO 字节 / 等待事件 / 死元组 TopN / 复制槽，Kafka 的
  分组·主题·用户，以及多副本的 `replica`。
- `dev/tests/agent-uplink-metric-labels.test.sh` 的契约表（`CANON`）与「满字段帧」同步补齐
  —— 之前那份表本身就缺这 10 个键，所以门禁一直是绿的。

### 升级注意

- 生效只需要重启 `wparse`（`gops run start` 已包含）；**不接受**旧序列的 label 回填：
  被塔成一条的历史点是只读的，新点在升级后才是多序列。
- 后续给指标新增 label 时，`adm.oml` 与上面那份契约表必须一起改，否则门禁不会提醒。

## [0.19.53-alpha] - 2026-12-07

**跟版网关 0.72.1：开通成功回执终于能把实例置为「已授权」。**

### 变更

- `GATEWAY_TAG` → **`v0.72.1-alpha`**：开通成功回执改用 `action_id` 认审批单。
  原来拿 agentd 的 `fnv64:` 摘要去比审批单的 `plan-v1:sha256:` 摘要，永远不相等，
  于是凭据已落地、采集已跑起来，实例却一直停在「未授权」，页面显示「已开通 · 等待上报」。

### 升级注意

- 已经签发并执行成功、但卡在「未授权」的实例不会自动回补：对它们做一次实例级「授权」
  即可（页面上的「授权」或 `POST /api/v1/admin/key-services/grants`），采集会立刻上报。
  凭据不用重投，也不用重新审批。

## [0.19.52-alpha] - 2026-12-07

**跟版网关 0.72.0：容器凭据目录口径升级后，现场不需要一台台手工重新授权。**

### 变更

- `GATEWAY_TAG` → **`v0.72.0-alpha`**：
  - 关键服务视图新增 `migration`：实例的凭据目录换过口径时，带出历史单的
    `from_credential_key` / `approval_id`。
  - 「申请采集」对迁移过来的实例自动带 `rotate_existing = true`：一次审批签发就能轮换库里
    那个旧的 `wist-probe` 密码，不再需要「申请两次」。首次开通仍然不轮换。
  - 同一个库换 key 形状后不再残留两条记录：同一容器实体的新 key 一在场，旧记录立即淘汰。

### 升级注意

- 需要宿主侧 `wist-agentd` ≥ **`0.58.1-alpha`**（容器名口径 + MySQL 自探握手修复）。
- 已授权但一直未采的容器库：升级后旧行会自动消失，对新条目做一次「申请采集」+ 审批签发即可。

## [0.19.51-alpha] - 2026-12-07

**跟版网关 0.71.0 / 前端 0.57.0：一套身份、一套发现、一套验签。**

### 变更

- `GATEWAY_TAG` → **`v0.71.0-alpha`**：
  - 新装机器初始 `agentd.toml` 不再写 `[discovery]` 段（发现探针恒开，无开关）。
    旧模板里写死的 `container_enabled = false` 就是「容器里的库推不出凭据身份」的源头。
  - 审批计划的 `credential_key` 与观测 join 改用 `wist-contracts` 的 `credential`
    （与 agentd 同一份）：k8s `pod-<ns>-<pod>` → 容器名 `container-<name>` →
    容器 ID `container-<id>`（降级）→ 宿主 `port-<port>`。
  - `[plan_signing]` 配了公钥却没有登记为审批公钥时，启动打
    `event=PlanSigningKeyNotDistributed`。
- `WEB_TAG` → **`v0.57.0-alpha`**：审批单已签发但还没有一手观测时显示
  「已开通 · 等待上报」，不再落到兜底文案「未采 · 待下发」；采集指南的凭据口径
  同步为容器名 → 容器 ID（降级），并补 k8s `pod-<namespace>-<pod>` 目录示例。

### 升级注意

- 本版要求宿主侧 `wist-agentd` ≥ **`0.58.0-alpha`**。旧 agentd 仍按
  `addr-<ip>-<port>` 找凭据目录、并且带着 `container_enabled` 等已被删除的配置键，
  会出现「页面已开通 / 机器永远读不到密码」。
- agentd 升到 0.58.0-alpha 时会在加载配置阶段**自动摘掉** 8 个已废弃开关并落盘
  （`host/network/endpoint/process/container_enabled`、`source_resolve`、
  `kafka_discovery`、`[attestation] enforced`），不需要逐台改 `agentd.toml`。
- 升级后**旧的 `issued` 审批单不会自动作废**（只有 `pending/approved` 会被超时清理），
  按旧口径投放的凭据需要重新走一次「申请采集」。

## [0.19.50-alpha] - 2026-12-06

### 变更

- `GATEWAY_TAG` → **`v0.70.0-alpha`**：新增环回端点
  `POST /api/v1/gateway/approver-package`（loopback-only），接收 gwlinkd 交付的
  `wist-approve` 三平台包并写入「审批终端安装包」管理。

### 升级注意

- 「审批终端包下发」需要网关 ≥ `v0.70.0-alpha`，且宿主侧 `wist-gwlinkd` ≥ `0.26.0-alpha`
  （由它处理 `push-approver-package` 并环回交付）。旧 gwlinkd 会把该动作跳过并留痕。

## [0.19.49-alpha] - 2026-12-06

**跟版网关 0.69.0 / 前端 0.56.0：可达性三态，容器里的库 / 队列不再被判「不可达」。**

- `GATEWAY_TAG` → **`v0.69.0-alpha`**：`exposure` 新增 `container`（无宿主端口、有容器身份），
  `collectable` 与采集面开启判定同口径放宽 —— agentd 读 `/proc/<pid>/net` 直采容器网络，
  不需要宿主发布端口；Kafka 等无开通流程的类型报 `provisioning.state = not_required`。
- `WEB_TAG` → **`v0.56.0-alpha`**：可达性筛选变三态（宿主端口 / 容器网络 / 不可达），
  新增「容器网络」徒标；采集列兜底文案改为「未采 · 采不到（无宿主端口，也不是容器）」。
- 升级后未发布端口的 compose 数据库会从「不可达」变成「可达（容器网络）」；
  已授权实例会在下一拍自动开 `DatabaseMetrics`，未授权的仍需走审批投放凭据。

## [0.19.48-alpha] - 2026-12-06

**跟版前端 0.55.0：新增观测「服务列表」页与筛选。**

- `WEB_TAG` → **`v0.55.0-alpha`**：
  - 侧边栏「观测 → 服务列表」（`/key-services`）汇总整个机队识别出的关键服务，
    按主机展示并支持批量 / 行内授权；
  - 新增「可达性」（可达 / 不可达 = 仅容器内网）与「服务类别」（数据库 / 缓存 /
    消息中间件 / Web 代理 / 其他）筛选；服务类型下拉按类别分组；
  - 数据库实例即使已直接授权，也可再发起采集审批（补投放凭据）；
  - 「未采 · 宿主不可达」改名为「未采 · 无宿主端口 / 仅容器内网」。
- `GATEWAY_TAG` 保持 `v0.68.0-alpha`。

## [0.19.47-alpha] - 2026-12-06

**跟版前端 0.54.1：修正「服务采集」卡片的布局与状态。**

- `WEB_TAG` → **`v0.54.1-alpha`**：
  - 卡片底部「查看 N 个实例 →」贴到底边，同行卡片的下钻入口终于对齐；
  - 实例行只在**真失败**时贴 agentd 的错误文本 ——「未开通 · 上次申请已驳回」下面不再拖
    一大段红色「读不到密码文件（该实例未投放凭据）」。
- `GATEWAY_TAG` 保持 `v0.68.0-alpha`。

## [0.19.46-alpha] - 2026-12-06

**跟版网关 0.68.0 / 前端 0.54.0：采集开通闭环 + 服务采集按实例展示。**

- `GATEWAY_TAG` → **`v0.68.0-alpha`**：
  - 新增 `POST /approvals/{id}/redispatch`：已签发但下发失败的计划可**重投**（不重新签名）；
  - 陈旧占位单（冻结的 `credential_key` 与当前口径不一致）不再把实例卡在 409，自动作废；
  - `GET /key-services` 新增 `provisioning`（待审批 / 待签发 / 已签发 / 已驳回 / 已过期）。
- `WEB_TAG` → **`v0.54.0-alpha`**：
  - 「服务采集」卡片按实例展开，失败原因逐实例显示；
  - 「N 采集中」改用 agentd 实测口径（此前恒为 0）；
  - 新增「待审批 / 待签发 / 未开通」状态，不再把「凭据未投放」显示成「采集失败」。
- 升级注意：数据库指标采集需要 **agentd ≥ 0.54.0-alpha**（本版已发布）。
  0.54.0 修复了采集线程 runtime 缺 `enable_io()` 的问题 —— 在此之前 MySQL / PostgreSQL /
  Doris / Kafka 的**指标从未通过守护进程采成功过一轮**。

## [0.19.45-alpha] - 2026-12-06

**跟版网关 0.67.1 / 前端 0.53.0：信任锚下发响应带契约版本。**

- `GATEWAY_TAG` → **`v0.67.1-alpha`**：`attestation-keys:poll` 响应新增
  `schema = "wist.attestation_keys/v1"`，并把响应形状用 shared golden 夹具钉死；
  新 agentd 对**缺失** `schema` 视为 v1，因此与 0.67.0 可共存（滚动升级安全）。
- `WEB_TAG` 保持 **`v0.53.0-alpha`**（无改动）。
- 升级注意：信任锚自动同步仍需 **agentd ≥ 0.54.0-alpha**（尚未发布，当前为本地手工安装）。

## [0.19.44-alpha] - 2026-12-06

**跟版网关 0.67.0 / 前端 0.53.0：审批公钥自动下发 + 容器实例开通采集修复。**

- `GATEWAY_TAG` → **`v0.67.0-alpha`**：
  - 新增 `POST /api/v1/agent/attestation-keys:poll`：把网关登记的审批人公钥下发给 agent，
    不再逐台手工改 `agentd.toml`；吊销后 agent 下一次拉取会删掉本地对应文件。
  - 「申请采集」给容器实例推导 `service_key` 改为**容器名**（原来用容器 ID），
    修掉「已开通却读不到密码文件」的根因。
- `WEB_TAG` 保持 **`v0.53.0-alpha`**（无改动）。
- 升级注意：信任锚自动同步需 **agentd ≥ 0.54.0-alpha**（它会拉这个新端点）。
  只升网关时，旧 agentd 仍会以 `unknown_signing_key` 拒签。
- 曾对容器实例提交过「申请采集」但开通失败的，升级后需**重新提交一次**
  （旧计划里的凭据 key 是错的）。

## [0.19.43-alpha] - 2026-12-06

**跟版网关 0.66.0 / 前端 0.53.0：关键服务的「采集」列显示每个实例的真实状态。**

- `GATEWAY_TAG` → **`v0.66.0-alpha`**：关键服务实例视图新增 `observed_collection`，
  按目标把 agentd 上报的采集结果 join 回实例（`succeeded` / `failed` + 原因 / `pending`）。
- `WEB_TAG` → **`v0.53.0-alpha`**：「采集」列优先显示实测结果，
  `采集中` / `采集失败：<原因>` / `采集准备中`；旧网关或没上报时仍显示原有文案。
- 升级注意：**先升主机上的 agentd（≥ 0.53.0-alpha），再升网关/前端**。
  只升网关时列会回落为「未采 · 待下发」（agentd 还不发逐目标结果）。

## [0.19.42-alpha] - 2026-12-05

**跟版网关 0.65.0 / 前端 0.52.0：数据库采集审批 + 只允许外部签发。**

- `GATEWAY_TAG` → **`v0.65.0-alpha`**：新增数据库采集审批
  （`POST /api/v1/admin/key-services/collection-requests`）；`db.provision.apply` 只接受
  外部签发，直发 / 授权单路径拒绝；撤销优先，不覆盖人工 deny。
- `WEB_TAG` → **`v0.52.0-alpha`**：数据库实例「申请采集」改为提交审批，实例页提示
  审批需外部签名（网关不自签）。
- 升级注意：采集审批需用 `wist-approve ≥ 0.59.0-alpha` 签发；对应主机需 agentd
  **≥ 0.52.0-alpha**（`db.provision.*` + P1 指标）。

## [0.19.41-alpha] - 2026-12-05

**跟版网关 0.64.0 / 前端 0.51.1：删除预授权策略，采集面分系统/服务两个 tab。**

- `GATEWAY_TAG` → **`v0.64.0-alpha`**：删除预授权策略机制（`policies.json`、
  `/key-collection-policies`、视图的 `grant_source` / `policy_id`）；授权只剩实例级
  人工决定，`inherit` 回「未表态」。旧 `registry.json` 的 `policy_id` 仍可读入。
- `WEB_TAG` → **`v0.51.1-alpha`**：采集授权页与知识库「采集面」页改为系统/服务两个 tab；
  删除「用途」页与机队级「关键服务」页（`/purpose`、`/key-services` 改为重定向）；
  关键服务实例表去掉行内操作列（只留批量条）；首页卡片重组 + agentd 自观测读数。
- 两个 tag 必须**一起**升：新网关不再返回 `grant_source`，旧前端会把人工授权显示成
  「已授权（默认）」，且「采集默认」tab 会因接口下线报 404。

## [0.19.40-alpha] - 2026-12-04

**跟版网关 0.63.0 / 前端 0.51.0：实例级授权 + 默认不采。**

- `GATEWAY_TAG` → **`v0.63.0-alpha`**：`POST /key-services/grants`（允许/禁止/恢复默认，批量）、
  `grants.json` 实例级例外、`grant_source` / `collectable`；内置默认集清空（默认不采）。
- `WEB_TAG` → **`v0.51.0-alpha`**：行内与批量授权、7 列布局、采集列合并、操作列 sticky。

## [0.19.39-alpha] - 2026-12-04

**前端跟版 0.50.4：关键服务展示口径修正。**

- `WEB_TAG` → **`v0.50.4-alpha`**：阶段 `active` 改显示「在用」（不再与实际采集列矛盾）；
  内部资源在端点列显示容器名，同镜像多实例可以区分。

## [0.19.38-alpha] - 2026-12-04

**跟版网关 0.62.8 / 前端 0.50.3：内部资源可见，容器数据库不再丢。**

- `GATEWAY_TAG` → **`v0.62.8-alpha`**：关键服务 API 新增派生 `exposure`（`published` / `internal`）；
  内部资源（只在容器内网）不再驱动采集面；跟版 `wist-contracts 0.17.2`（容器名定位符）。
- `WEB_TAG` → **`v0.50.3-alpha`**：主机详情页新增「关键服务」tab；内部资源显示
  「内部资源」徒标 + 「容器内网」端点文案。
- **配合 agentd 0.51.5**：容器发布端口不再被当作临时端口（高位发布 PG 可见）、digest 镜像
  回退 `Config.Image`、无发布端口容器进治理清单。

## [0.19.37-alpha] - 2026-12-04

**跟版网关 0.62.7 / 前端 0.50.2：关键服务发现与采集授权。**

- `GATEWAY_TAG` → **`v0.62.7-alpha`**：DSNAP 文件订阅 + 关键服务状态机（快增慢减）+
  采集面下发（PG/MySQL/Doris → `DatabaseMetrics`，Kafka → `MessageQueueMetrics`）；
  新增 `/api/v1/admin/key-services[/candidates]` 与预授权策略 CRUD（依赖 contracts 0.17.1）。
- `WEB_TAG` → **`v0.50.2-alpha`**：新增「关键服务」页（`/key-services`，采集组）——
  待授权候选（逐行批准写主机级策略）/ 全部实例（授权 vs 实际采集）/ 预授权策略管理。
- `VM_TAG` / `WPARSE_TAG` / `HARVEST_TAG` 不变。
- `sys/merged_vars.yml` 已随 `gops sys update` 重新解析（入库）。

## [0.19.36-alpha] - 2026-12-02

**修复「改了内容的种子模型永远到不了已有站点」：入口按声明清单 `seed-follow` 刷新工作根。**

- 根因：工作根是 `cp -R --update=none`（只补缺失，设计上保护站点自定义）——
  **新增**文件能自动补上，但**改过内容**的文件永远不会覆盖。历史上一律靠发布说明让人
  手工 `rm` + `gops run start`（0.19.15 的 `parse.wpl`、0.19.34 的 `adm.oml`）；
  漏一次，站点就静默跑旧模型（典型症状：新字段 / 新 label 一直为空，没有任何报错）。
- 修复：新增 `sys/data-plane/seed-follow.txt`（产品内容清单），wparse 入口在
  `--update=none` 之后按清单 `cp -f` 刷新这些文件：内容相同就跳过，清单里缺文件只 warn
  不中断。**不做整目录覆盖** —— 站点自己在工作根放的模型/配置不受影响。
- 清单首条：`models/oml/agent_uplink/agent_uplink_metrics_frame/adm.oml`（0.19.34 加的
  `disk_kind` 透传）。接 `[project_remote]` 的在线站点整目录镜像 `wp-rules`，刷新后会被
  镜像盖掉，无副作用；wp-rules 仓库为空时正好当兜底。
- 新增门禁 `dev/tests/seed-follow.test.sh`：清单格式 / 相对路径 / 文件存在，并把 compose
  里那段入口代码**原样抽出来**在沙箱里跑（覆盖、跳过、未列文件不动、缺文件只 warn）。
- 文档：`README` 的挂载约定补 `seed-follow` 一句话；`WPARSE_TAG` 当前值更正为 `0.41.0-alpha`。

### 升级注意

- **在线站点**（`[project_remote] enabled = true`）：`models/` 以 `wp-rules` 镜像为准。
  要让某条模型修正在这些站点生效，必须由 **wp-rules** 带上该变更（本包的种子只是兜底）。
  判定方法：看 `data-plane-run/work/models/version.txt` 与目标文件里有没有新内容。
- **离线站点**（未接 Center / `project_remote` 关闭）：本版起自动刷新清单内的文件，
  不需要再手工 `rm`；升级后 `gops run start` 即可，日志里会有
  `info: seed-follow 已更新 <路径>`。
- 0.19.34 / 0.19.35 的站点升级到本版后可自动收敛，无需额外操作。

## [0.19.35-alpha] - 2026-12-02

**数据面引擎 `WPARSE_TAG` 0.38.2-alpha → 0.41.0-alpha（三个版本）。本栈无需改配置。**

- `WPARSE_TAG` `0.38.2-alpha` → **`0.41.0-alpha`**，对使用者的变化：
  - **0.39.0**：修正 VictoriaMetrics 写入的**时间戳参数名**（`time_stamp` → `timestamp`）——
    回填、补数与多实例时序对齐不再错位（此前写进去的点可能带错时间）；
    新增 OML 脱敏统计指标（`mask` / `mask_text` / `hash` / `tokenize` 的处理量，启动即导出 0 线，
    无需配置）；`mask_text(domain)` 对已脱敏的值不再叠加前缀、重扫不重复计数。
  - **0.40.1**：同一个 OML set 的多个 `[[item]]` 分属不同 `sink_group` 时**每个组都能收到**
    （此前只有一个组有数据）；`parallel > 1` 不再对同组副本重复投递；等长 `oml` matcher 冲突
    由 `wpadm project check --what oml` 报 `OmlBindingConflict`，不再静默按加载顺序择一。
  - **0.41.0**：新增 UDP 输出（`type = "udp"`）。**本栈 sink 全是 file / gateway / vm，用不到。**
- 已验证：`./scripts/check-data-plane.sh --image ghcr.io/wp-labs/warp-parse:0.41.0-alpha`
  用**新镜像**跑过种子与运行态工作根，退出 0（WPL/OML 解析与 sink 路由校验全过）。
- 镜像已在 TCR：`dy-sec.tencentcloudcr.com/cloud/warp-parse:0.41.0-alpha`
  （`docker manifest inspect` 与本地 dry-run 都是「已存在且一致」）。
- `GATEWAY_TAG` / `WEB_TAG` / `VM_TAG` / `HARVEST_TAG` 不变。

## [0.19.34-alpha] - 2026-12-02

**数据面 OML：指标帧透传 `disk_kind`（文件系统介质）。**

- `sys/data-plane/models/oml/agent_uplink/agent_uplink_metrics_frame/adm.oml`（`sys/data-plane-dev`
  同内容）：`metric` 对象增加 `disk_kind`。agentd 新增的
  `system_filesystem_info{mountpoint,fstype,device,disk_kind}` 靠它把介质标签带到落库；
  OML 不读的键会被丢掉，漏了就是「指标看着在、`disk_kind` 永远空」。
- 契约测试 `dev/tests/agent-uplink-metric-labels.test.sh`：满字段帧与负例同步覆盖该键
  （键集规范表 `CANON` 也加了，防止两边漂移）。
- 标签是加性的：站点不需要改配置，跟版升级后新的帧自然带上；旧帧只是没这个键。

## [0.19.33-alpha] - 2026-12-01

**跟版：网关 0.62.6（安装包列表缓存）、前端 0.50.1（采集面分组 / 解析规则修复）。**

- `GATEWAY_TAG` → `v0.62.6-alpha`：安装包历史列表不再每次把 1.2 GB 包装全读一遍
  （缓存 + 并发度 8 分批读），升级页的「目标版本」下拉从 ~6 秒降到 ~1 秒，之后即时。
- `WEB_TAG` → `v0.50.1-alpha`：采集面按被采对象分 7 组；解析规则卡片不再被横切；
  云资产采集页与 Kafka 指南去掉铺垫文字；升级页目标版本字段不再等数据回来才出现。
- 升级：`gops prj upgrade wist-gateway-stack 0.19.33-alpha`（只重建 gateway / web）。


## [0.19.32-alpha] - 2026-12-01

**应用日志从安全日志池里拆出来：独立的 `application_log` sink。**

- 新增 `business.d/log_application.toml`：`oml = ["application_log"]` → `application_log.json`，
  **不再落进 `log_std`（`oml = ["*"]`）的 `sec_log.json`** ——
  应用日志是业务日志，不该和安全日志共用一个轮转池（否则会被应用日志量挤掉）。
- `dev/tests/application-log.test.sh` 改为断言：进 `application_log.json`，且
  `sec_log.json` / `raw_log.json` 都收不到；`data-plane-config.test.sh` 必备分组加 `log_application`。
- 只动 sink 拓扑，**模型包不变**（仍 `1.4.0`）。

## [0.19.31-alpha] - 2026-12-01

**默认采集范围补上 macOS 家目录根 `/Users`。**

- `ALLOWED_SOURCE_ROOTS` → `/var/log,/data,/srv,/opt,/home,/root,/Users`（原为五项）。
- `GATEWAY_TAG` → **`v0.62.5-alpha`**：网关内置默认 roots 同步。

## [0.19.30-alpha] - 2026-12-01

**采集目录表单精简 + 非文本文件自动过滤。**

- `WEB_TAG` → **`v0.49.3-alpha`**：新增表单去掉「排除的绝对路径 glob」与「噪音行子串」，
  只留目录 / 后缀 / 读法 / 备注。
- 建议同批升 `agentd` → **`0.48.4`**：`.gz` / `.tar` / `.pcap` / 可执行等**非文本文件自动跳过**
  （扩展名 + 首字节魔数/NUL），不再需要人去写排除项；`supports.wist-agentd` 抬到 `>=0.48.4`。

## [0.19.29-alpha] - 2026-12-01

**采集路径：家目录可采，黑名单只拦凭据材料。**

- `ALLOWED_SOURCE_ROOTS` 默认值 → `/var/log,/data,/srv,/opt,/home,/root`：
  客户把日志放在 `/home` 或 `/root` 下是真实布局。
- `GATEWAY_TAG` → **`v0.62.4-alpha`**：目录级黑名单移除 `/root`，仅保留凭据目录 / 伪文件系统 /
  系统口令等前缀；文件级（`id_rsa` / `*.pem` / 历史命令等）由 agentd 拦。
- 建议同批升 `agentd` → **`0.48.3`**（补历史命令文件），`supports.wist-agentd` 抬到 `>=0.48.3`。

## [0.19.28-alpha] - 2026-12-01

**采集路径加硬黑名单（不可配）：凭据目录/文件永不采。**

- `GATEWAY_TAG` → **`v0.62.3-alpha`**：写入时按**真实路径**拒绝
  `.ssh` / `.gnupg` / `.aws` / `.kube` / `.docker` / `.password-store` 目录段，以及
  `/proc` `/sys` `/dev` `/run/secrets` `/root` `/etc/shadow*` `/etc/gshadow*` `/etc/sudoers*`
  `/etc/ssh` `/var/lib/docker` 前缀 —— **即使落在 `allowed_source_roots` 内**。
- 建议同批把 `agentd` 升到 **`0.48.2`**：发现阶段对具体文件再拦一道
  （`id_rsa*` / `*.pem` / `*.key` / `*.env` / `.pgpass` 等）—— 目录里同时有业务日志与
  凭据材料时，只有这一层能拦住后者。`compat.json` 的 `supports.wist-agentd` 同步抬到 `>=0.48.2`。

## [0.19.27-alpha] - 2026-12-01

**自定义采集目录不再要求人填 `source_id`。**

- `GATEWAY_TAG` → **`v0.62.2-alpha`**：新增 `POST /custom-log-sources`，`source_id` 由网关
  按目录派生（`/home/logs/myproj` → `home-logs-myproj`）；同一目录再提交幂等，
  不同目录撞名时追加序号。`PUT /{id}` 仅用于编辑（id 不允许改）。
- `WEB_TAG` → **`v0.49.2-alpha`**：「新增采集目录」表单去掉 `source_id`；列表改用**目录**
  作为识别列，id 只在内部使用。

## [0.19.26-alpha] - 2026-12-01

**采集目录的授权边界可配置，默认放行 `/home/logs`。**

- 新增变量 `ALLOWED_SOURCE_ROOTS`（逗号分隔的绝对路径根，默认
  `/var/log,/data,/srv,/opt,/home/logs`）：`scripts/init-gateway.sh` 校验形状后写进渲染值，
  `sys/configs/gateway/wist-gateway.toml.tpl` 渲染成 `[collection] allowed_source_roots`。
  以前模板**不渲染**这一项，网关回落到内置默认（不含 `/home`）—— 客户把日志放在
  `/home/logs` 时，管理面「新增采集目录」会直接拒掉，且页面看不出是模板没渲染。
- 校验：相对路径与 `/` 在 `gops sys localize` 当场失败（`/` 等于放开整个盘，审计上不可取）。
- 新门禁 `dev/tests/allowed-source-roots.test.sh`：模板接线 + 默认值 + 拒绝 `/` 与相对路径。

## [0.19.25-alpha] - 2026-12-01

**应用日志闭环：数据面接得住，且走标准受权流。**

### 新增（数据面 `ApplicationLog`）

- `sys/data-plane/models/wpl/application_log/parse.wpl`：按信封 `family = ApplicationLog`
  守卫命中，正文整段进 `raw`（应用日志没有固定字段，与 `raw_log` 一样保留原文）。
- `sys/data-plane/models/oml/application_log/application_log/adm.oml`：产出
  `log_type = application_log`，并透出信封里的 `family` / `unit` / `agent` ——
  补上 0.19.24「采到了、但认不出是谁」的缺口（不再落 `raw_log` 兜底）。
- 模型包版本 1.3.0 → 1.4.0（新增规则，非 breaking）。
- `dev/tests/application-log.test.sh`：真 `wparse batch` 回归 —— 一帧进、`sec_log.json` 出，
  断言 `log_type` / `family` / `unit` / `agent` / 原文都在，且 `raw_log` 兜底**收不到**。

### 变更（组件）

- `GATEWAY_TAG` → **`v0.62.1-alpha`**：`ApplicationLog` 改走**标准受权流**
  （`POST /work`，`family = ApplicationLog`）；配置（`/custom-log-sources`）不再自动派活，
  未授权时只落配置。`families[]` 新增 `host_configured`。
- `WEB_TAG` → **`v0.49.1-alpha`**：采集面全景显示「按主机配置」而不是「未建单元」；
  采集工作页把这一面列入可授权清单。
- `agentd` 建议同批升到 **`0.48.1`**：收回本机配置里的 `suffixes` 入口（只认网关下发，
  配置里写会直接报错）；采集本身不依赖 agentd 配置。

## [0.19.24-alpha] - 2026-11-30

**接入「自定义采集目录」：网关/前端/知识库三件套升版，采集面新增 `ApplicationLog`。**

- `GATEWAY_TAG` → **`v0.62.0-alpha`**：新增自定义采集目录管理面
  `GET/PUT/DELETE /api/v1/admin/agents/{agent_id}/custom-log-sources[/{source_id}]`。
  配置即授权：写成功即在网关物化一份常驻工作（一个目录一个单元
  `application-log-<source_id>`，`FileGlob` 目标为目录，`suffixes` 是可选后缀）；
  目录先 `canonicalize` 再校验是否落在 `allowed_source_roots` 内；写工作失败会回滚配置。
  同时状态报文新增能力轴 `logs_capabilities.suffixes`（取值 `literal`）。
- `WEB_TAG` → **`v0.49.0-alpha`**：主机页新增「采集目录」页（目录 + 可选后缀，
  前进/后退与机器维度导航对齐），与「采集工作」并列。表单侧与网关同口径预校验
  （后缀必须是字面尾巴、`log` ≡ `.log`、目录必须在 roots 内），不在 UI 上放行必然被拒的组合。
- `KNOWLEDGE_PATH` → **`v0.16.0-alpha/wist-knowledge-0.16.0-alpha.tar.gz`**：目录
  `catalog_version` 29 → 30，新增 **`ApplicationLog`（应用日志）** 面（linux + macos）；
  该面**没有知识库单元**，来源由上面的管理 API 按主机配置。`template_version`
  `linux-data` 11 → 12。
- `compat.json`：`supports.wist-gateway` → `>=0.62.0`、`supports.wist-agentd` → `>=0.48.0`。

### ⚠ 升级注意

- **网关必须先于 agentd 上线**：新 agentd（0.48.0）的状态报文带
  `logs_capabilities.suffixes`，而 `AgentStatusReport` 是 `deny_unknown_fields` ——
  旧网关（<0.62.0）会整份 422，现场表现为「机器在线却显示离线」。
- **0.19.24 发布时数据面无 `ApplicationLog` 规则**（已在本文件 `[Unreleased]` 补齐）：
  该版本下帧会落到 `raw_log` 的 `#[no_match]` 旁路，OML 不保留 `family`/`unit`；
  若接到网关 ingest 会因缺 `agent_id` 被拒。未补规则前，升级只影响这一面的归属入库。

## [0.19.23-alpha] - 2026-11-30

**账单采集回到「本栈只采不发库」：成本走同一条数据面，入库在计算区。**

- 新增 `HARVEST_BILLING_ACCOUNT`（阿里云 AccountId / 腾讯云 UIN）：栈把 `billing_account`
  渲染进 `sources.d/source.toml`，`cost` 子命令与 `run --cost` 都用；空 = 不渲染
  （资产照常采，成本不可用）。`dev/tests/harvest-config.test.sh` 增加账单账号与非法值拒绍用例。
- `harvest`（`run --cost`）每 `COST_RUN_INTERVAL`（默认 6h）检查两个目标，各自幂等：
  上一个自然月的整月账单（`CHARGE`，只采一次）、昨天那一天的按日消耗
  （`CONSUMPTION`，每天一个新范围）。数据源没有 `billing_account` 时循环自己停掉，只打一行日志。
- 账单按分片发**同一个数据面入口**（`wparse:9000`），用自己的帧标记 ` CBILL: `
  （资产是 ` DSNAP: `），由数据面按 `log_type` 路由到计算区的 `wist-cost`。
  **本栈不装成本库、不跑入账**，本地也不落 `manifest.json`（只留发送失败排障用的暂存分片）。
- **撤掉 `40addcf` 引入的 `cost-pg` / `cost-migrate` / `cost-ingest` 与 `cost` profile**：
  成本库与入账服务属于计算区 field 栈（一库多客户），不是网关栈的职责。该 commit 未进入
  任何发布版本，现场无影响。`dev/tests/cost-config.test.sh` 反向钉住这一点。
- 新变量：`COST_RUN_INTERVAL`。
- `HARVEST_TAG` → `v0.9.0-alpha`：月账单改用月度汇总（阿里云 `Granularity=MONTHLY`、
  腾讯云 `DescribeBillResourceSummary`），行数/字节不再按天翻倍；`--cost` 另外每天采
  昨天那一天的按日消耗。分片与整批都有字节上限，超限在抓取期就报错（不发一帧）。

## [0.19.22-alpha] - 2026-11-29

**资产清单下线：网关不再提供 `/software` 端点与页面，软件资产统一在计算区 field 看。**

### 变更（组件版本）

- `GATEWAY_TAG` → `v0.61.0-alpha`：移除 `GET /api/v1/admin/software` 与
  `GET /api/v1/admin/agents/{agent_id}/software`（**不兼容变更**），删除
  `agent_software_inventory` 表（迁移 `0050` 自动 DROP，派生数据不丢事实源）。
- `WEB_TAG` → `v0.48.0-alpha`：侧边栏「资产清单」页下线，旧书签 / 深链 `/software`
  落回首页。升级后请到 field 页面看「按主机 / 按软件」两个视图。
- 仍调用上述两个网关端点的外部脚本需改到 field 侧接口。

## [0.19.21-alpha] - 2026-11-28

**数据面模型 1.2.0 → 1.3.0：` FLOW: ` 的规则/OML 改名，并给记录补上 `cust_id`。**

### 变更（数据面模型，breaking）

- `agent_uplink_flow_frame` 改名为 **`agent_uplink_flow`**（与 `agent_uplink_obs_fact` /
  `agent_uplink_ivsrep` 一致，不带 `_frame`）：WPL 规则名、`log_type` tag、OML 目录与
  `name` / `rule`、`agent-flows` 分组的 `oml = [...]` 一起改。
  **站点 infra 仓若按旧名引用（`oml = ["agent_uplink_flow_frame"]`），升级时要同步改**，
  否则该分组匹配不到记录。
- `agent_uplink_flow` 的 OML 补 `cust_id = read(tenant_id) { _ : chars("unknown") }`
  （与 `agent_uplink_obs_dsnap` / `agent_uplink_ivsrep` 同一条写法）：站点把 sink 接到
  计算区证据服务时，分流客户的键就在记录里。未绑定租户时是 `unknown`，证据服务会按
  "未登记客户"拒。
- 模型包版本 **1.2.0 → 1.3.0**（规则名变更）。

### 不变

- 种子仍然**不给 `agent-flows` 配 field 投递**（门禁 `sinks-no-field-delivery.test.sh`）：
  种子里只有 `file_json_sink`，站点在自己的 infra 仓里接
  `connect = "wist-field-evidence"` + 覆盖 `endpoint` 到 `/internal/flows` 即可。
- 组件镜像 tag 全部不变（`GATEWAY_TAG` / `WEB_TAG` / `WPARSE_TAG` / `VM_TAG` / `HARVEST_TAG`），
  本版只动数据面模型与 CHANGELOG。

## [0.19.20-alpha] - 2026-11-28

**网关 0.60.0（批量安装码默认 5 分钟）+ 前端 0.47.0（「处置」措辞、撤回去红）。本栈无需改配置。**

- `GATEWAY_TAG` `v0.59.0-alpha` → **`v0.60.0-alpha`**：批量安装码的**默认**有效期从 1 分钟放到 5 分钟
  （上限仍 10 分钟）。只影响**部署默认值**：管理面设过「批量安装策略」的站点不受影响，
  已经发出去的码仍按它签发时的窗口走。
- `WEB_TAG` `v0.46.0-alpha` → **`v0.47.0-alpha`**：主机页 tab「响应」→「处置」（连带发起/授权/审批与面包屑）、
  「一次性调查」→「调查」，采集工作卡的「撤回授权」不再用告警红；安装页的批量 Token 默认有效期文案
  跟随网关改成 5 分钟。
- 上游镜像无需动作：`VM_TAG` / `WPARSE_TAG` 未变，`dev/push-images.sh --dry-run` 为 **0 推 / 1 跳过**。

**升级注意**：`gops sys localize` → `gops run start` 只重建 gateway / web 两个容器；
现场 `.env` 里的旧 tag 会被 `localize` 按新默认值重写（`.env` 不入库）。

## [0.19.19-alpha] - 2026-11-28

**初始知识包默认值跟进到 `v0.14.0-alpha`（容器指标面 + `exporters.toml`）。只改出厂预置，不动运行中的配置。**

- `KNOWLEDGE_PATH` `v0.10.0-alpha/…` → **`v0.14.0-alpha/wist-knowledge-0.14.0-alpha.tar.gz`**：
  `gops sys localize` 预拉取到 `packages/` 的出厂包跟上当前网关（0.59.0）能认的面集。
  旧默认值停在 0.10.0，新站打开「知识库」页看到的还是三个月前的目录。
- **默认仍不可直接激活**（有意）：该包成熟度是 `experimental`，而 `KNOWLEDGE_ALLOWED_MATURITY`
  默认只放 `stable,unknown`。测试 / 演示站要在 UI 激活，按原约定覆盖：
  `values/sys_value.yml → KNOWLEDGE_ALLOWED_MATURITY: stable,unknown,alpha`。生产站保持默认。
- 制品源无需动作：`v0.14.0-alpha` 已由知识库仓 CI 同步到 COS
  （对象的 `x-cos-meta-artifact-sha256` 与 Release 资产摘要一致）。

**升级注意**：已在运行的站点**不需要**重新 `localize`（预置包只在初始化时用）；
想手动换热包，把新包放进 `packages/` 后在「知识库」页录入即可。

## [0.19.18-alpha] - 2026-11-28

**网关 0.59.0（容器指标面 + 导出器策略 + 批量安装）+ 前端 0.46.0（容器指标面 + 批量安装）。本栈无需改配置。**

- `GATEWAY_TAG` `v0.58.2-alpha` → **`v0.59.0-alpha`**：采集面多了一个独立的「容器指标」面；
  指标域「空集」不再把整面报成部分失败；导出器的二进制搜索目录 / 节奏可由知识库下发；
  管理面新增批量安装码（短时多机、台数上限、可一键作废）。
- `WEB_TAG` `v0.45.3-alpha` → **`v0.46.0-alpha`**：容器指标面的可采判据与不可采原因；
  安装页新增「批量安装」模式。
- 无 `VM_TAG` / `WPARSE_TAG` 变更：`./dev/push-images.sh --dry-run` 无待推项。

**升级注意**：只换镜像 tag，无栈配置变更；升级后不需要 `localize`。
**知识库包要与本栈同批跟进**：带 `ContainerMetrics` 单元的包要求网关 ≥ 0.59.0、agentd ≥ 0.45.0
（`wist-knowledge` 的 `compat.json` 已把 `requires.wist-gateway` 抬到 `>=0.59.0`）。

## [0.19.17-alpha] - 2026-11-27

**网关 0.58.2（采集授权修复）+ 前端 0.45.3（HostFlow 可采判据）。本栈无需改配置。**

- `GATEWAY_TAG` `v0.58.1-alpha` → **`v0.58.2-alpha`**：修复「日志文件在、auditd 也在跑，
  授权采集却一直 `409 ... match_unsatisfied(path_exists:...)`」——一次旧的「路径实测」
  （预检回传）不再压过 agentd 每 5 分钟上报的新事实；409 触发的自动重探也覆盖了「实测过期」，
  现场不必再自己去点「预检」。（路径判据三态、预检与授权同源均未变。）
- `WEB_TAG` `v0.45.2-alpha` → **`v0.45.3-alpha`**：工作授权页的来源可采判据认得 `HostFlow`
  （`target` 只认空 / `auto`，与 contracts 同口径），不可采时给出可操作原因，不再显示成「未知类型」。

**升级注意**：只换镜像 tag，无栈配置变更；升级后不需要 `localize`，也无需重建其它服务。

## [0.19.16-alpha] - 2026-11-27

**数据面引擎 `WPARSE_TAG` 0.37.0-alpha → 0.38.2-alpha（四个版本）。本栈无需改配置。**

- `WPARSE_TAG` `0.37.0-alpha` → **`0.38.2-alpha`**，之间几个版本对使用者的变化：
  - **0.37.1**：OML 新增 `hex_decode` 管道（把 hex 字符串还原成 UTF-8，非合法输入保留原值），
    适合「JSON 字段里的载荷被转成 hex」这类厂商日志；
  - **0.38.0**：OML 新增 `mask_text(kind)` —— 在日志行/HTTP 报文这类**混合文本**里只脱敏
    识别到的片段，`mask(kind)` 的整值语义不变；`wp-connectors` 升到 0.25.0（Kafka Source
    支持 SASL_SSL）；
  - **0.38.2**：TCP/TLS sink 新增 `max_connection_age_secs`，超龄后下次写入前重连并重新读取
    `tls.cert`/`tls.key`/`tls.ca`，客户端证书轮换不必重启进程（TLS 默认 24 小时、纯文本默认关）。
    **本栈 sink 全是 file / gateway / vm，没有启用的 TCP/TLS sink，这条对现网无行为变化。**
- 已验证：`./scripts/check-data-plane.sh` 用**新镜像**跑过种子与运行态工作根，退出 0
  （`wparse check` 的 WPL/OML 解析与 sink 路由校验全过）。
- 镜像已在 TCR：`dy-sec.tencentcloudcr.com/cloud/warp-parse:0.38.2-alpha`（上游镜像，
  不在 wist 流水线里），**不需要**再跑 `dev/push-images.sh` 同步。
- `GATEWAY_TAG` / `WEB_TAG` / `VM_TAG` / `HARVEST_TAG` 不变。

## [0.19.15-alpha] - 2026-11-27

**数据面开始接住 agentd 的 ` FLOW: ` 帧（主机流记录）。**

- `models/wpl/agent_uplink/parse.wpl` 新增 `agent_uplink_flow_frame`：认 ` FLOW: ` 标记，
  正文按**原样字符串**进 `body`（与 `OBSFACT` / `IVSREP` 同一条纪律，数据面不拆字段）。
  在此之前的这类帧会被 `copy_event_parse` 兜进 `raw_log`（当路由日志搬，占日志保留期）。
- 新增同名 OML 与 `business.d/agent_flows.toml` sink 分组 → `data/out_dat/agent-flows.jsonl`。
  **只落本地文件**：网关还没有 `agent-flows` 接入端点。
- 模型包版本 1.1.0 → **1.2.0**；新增 `dev/tests/agent-uplink-flow.test.sh`（真 wparse 解析一帧，
  断言路由 / 信封三字段 / 正文的 `record_schema` 与 `collector_instance_id`）。
- 组件镜像 tag 不变（`GATEWAY_TAG` / `WEB_TAG` / `WPARSE_TAG` / `VM_TAG`）。

### 升级注意（已在跑的站点要手动换一次 `parse.wpl`）

`models/` 是**种子**：容器入口用 `cp -R --update=none`，**已存在的运行态文件不会被覆盖**。
新增的 OML 与 sink 文件缺失会被自动补上，但 **`parse.wpl` 是改过的文件** ——
不手动换，新规则就不会生效（症状：流记录一直落 `raw_log`，`agent-flows.jsonl` 永远不出现）。

```bash
cd <stack-root>
rm -f data-plane-run/work/models/wpl/agent_uplink/parse.wpl
gops run start          # 入口会把删掉的种子补回去，且不影响其它运行态
```

> 不自动做这件事的原因：`--update=none` 是**有意**的设计（现场对模型的覆盖不能被升级抹掉）；
> 哪几个文件属于“机制性必须更新”应由模型包版本 + 发布说明来声明，而不是让入口无脑覆盖。

## [0.19.14-alpha] - 2026-11-25

**前端 0.45.2：菜单与页面归位。**

- `WEB_TAG` v0.45.1-alpha → **v0.45.2-alpha**：
  - 云资产采集从「网关配置」页抽出，独立为 `/harvest`，归「采集」组；
  - 「安装包」从「Agent管理」移到「网关」组（面包屑分组同步）；
  - 页名对齐职责：`数据面链路`→`数据链路`、`采集日志`→`日志观测`、`Gateway 信息`→`网关配置`；
    路由不变，旧书签不受影响。
- `GATEWAY_TAG` / `WPARSE_TAG` / `VM_TAG` / `HARVEST_TAG` 不变。

## [0.19.13-alpha] - 2026-11-25

**容器日志加轮转：json-file 默认无上限，现场单个容器 19 天攒到 13 GB。**

- `sys/docker-compose.yml` 新增 `x-logging` 锚点并挂到全部 8 个服务：
  `driver=json-file` + `max-size=50m` + `max-file=3`（每个容器最多 150 MB）。
  现场实测：`victoria-metrics` 容器的 json 日志从 11-05 累积到 **13.3 GB**，
  把 50G 的系统盘写到 84%（只剩 7.6G）；截断后磁盘回到 31%。
- 组件版本不变（`GATEWAY_TAG` / `WEB_TAG` / `WPARSE_TAG` / `VM_TAG`）。

### 升级注意（既有站点的磁盘）

- 另一半占用来自 `data-plane-run/work`：入口用 `cp -R --update=none`，种子**只补缺失、
  不覆盖现场**，所以装机时的旧配置会一直留着。旧版 `raw.toml`/`parsed.toml` 的产物
  `raw.json` / `gateway.json`（实测 6.9G + 4.8G）与无轮转的 `monitor.dat`（940M）都出自这里。
- 处置：删掉已无配置引用的旧产物；再把 `sys/data-plane/topology`（sinks/sources）同步到
  工作根（以种子为准），**不要**动 `models/`（那里是项目远端内容）。

## [0.19.12-alpha] - 2026-11-24

**修 `check-data-plane.sh`：`wparse check` 真跑起来后，先被两个 compose-only 变量挡住。**

- 0.19.11 把 `WPARSE_TAG` 升到 0.37.0-alpha 后，闸门从「跳过」变成「真跑」，CI 立刻红：
  种子里的 `${WPARSE_VM_ENDPOINT}` / `${WPARSE_GATEWAY_ENDPOINT}` **只由 `sys/docker-compose.yml`
  注入**，而检查容器只带 `.env`，`http.endpoint` 拿不到 http(s) 前缀，引擎以配置错误退出。
- `scripts/check-data-plane.sh` 显式传入这两个端点（值与 compose 一致，调用方用同名环境变量
  可覆盖），并对退出码分开报错：`1` = 语义问题（重复 matcher，会静默丢富化）、
  `2` = 配置加载失败（`${VAR}` 解析不到 / endpoint 不是 http(s) / `wparse.local.toml` 写错）。
  原来一律说成“同一个 oml matcher 被两个组绑定”，会把配置错误误报成语义问题。
- `dev/tests/data-plane-check.test.sh` 补用例：两个端点确实传给了检查容器；
  退出码 `1` / `2` 各自报对（`2` 不能再被说成重复绑定）。

## [0.19.11-alpha] - 2026-11-24

**数据面引擎升到 wparse 0.37.0-alpha，`wparse check` 闸门从此真正生效。**

- `WPARSE_TAG` 0.36.4-alpha → **0.37.0-alpha**：
  - 新增 `wparse check` 离线配置校验（不启 sink/source、不抢锁、不写文件，退出码 0/1/2）；
  - 0.16.x 起 `scripts/check-data-plane.sh` 在旧镜像上只能「跳过」（判据在引擎，旧镜像
    没有该子命令）。本版起 localize 的 ⓪a 闸门会**真的拦住**“两个 sink_group 绑同一个
    oml matcher” 这类静默丢富化（2026-11-12 现场因此断流 6 天）；
  - 站点可在 `sys/data-plane/wparse.local.toml` 加 `[validate] deny_duplicate_oml = true`
    让引擎启动即 fail-closed（该文件不被 `project_remote` 覆盖，适合做站点策略）；
  - `wparse check` 同时校验 `wparse.local.toml`：站点覆盖写错时以退出码 2 报出，不再静默忽略。
- 镜像已在 TCR：`dy-sec.tencentcloudcr.com/cloud/warp-parse:0.37.0-alpha`（上游镜像，不在 wist 流水线里）。
- `GATEWAY_TAG` / `WEB_TAG` / `VM_TAG` 不变。

## [0.19.10-alpha] - 2026-11-24

**镜像版本不变（网关 0.58.1 / 前端 0.45.1），只修栈自身的三处问题。**

- **补 0.19.9 漏掉的变量同步**：`sys/setting/vars.yml` 改成 `v0.58.1-alpha` 时没跟
  `gops sys update` 的产物 `sys/merged_vars.yml`，于是 0.19.9 的交付包里 `GATEWAY_TAG`
  仍是 `v0.58.0-alpha`（`dev/push-images.sh` 的产品默认值、以及任何一次 `gops sys update` /
  `localize` 都会拿到旧值 —— 与 v0.4.6 那次事故同一形状）。本版两文件已对齐。
- 修 `scripts/install-approver-package.sh --check` 恒失败：判定里把**空串**而不是响应体
  喂给了 `grep`，于是命令永远退 1 并报「读取失败」（登记其实是成功的）。
- 补 `dev/tests/install-approver-package.test.sh` 的 `--check` 用例（假 `curl` 打桩）：
  合法登记表退 0 且原样输出，非登记表必须非零退出 —— 回退修复后这条会红。
- `.gitignore` 补 `/tmp/`：现场排障 / 发版的临时产物（数据库取证副本、旧 `.env`、
  下载的制品）不该再以未跟踪文件的形式冒出来。

## [0.19.9-alpha] - 2026-11-24

**网关 0.58.1 + 前端 0.45.1。**

- `GATEWAY_TAG` v0.58.0-alpha → **v0.58.1-alpha**：
  - 命令队列行带 `action_id`（页面可跳执行详情）；
  - 签发成功但入队失败时回滚「已签发」，那张单可以重签；
  - 结果已入库但命令未结单时回 5xx（agent 重发，队列不会永远停在「执行中」）。
- `WEB_TAG` 保持 **v0.45.1-alpha**：审批终端包录入入口、命令队列的「详情」、
  发起响应链路修复（授权单缺口的去签入口 / 计划窗口对齐审批 TTL）与多页文案精简。
- `agentd` 建议同批升到 **v0.43.0-alpha**：macOS 上 `disk.cleanup.apply` 从「下发即 rejected」变成真的能执行。

## [0.19.8-alpha] - 2026-11-23

**修复：「安装与钥匙」tab 里安装区块被推到了下方。**

- `WEB_TAG` v0.45.0-alpha → **v0.45.1-alpha**：安装区块去掉「上一块之后」的分隔样式，
  现在紧接 tab 提示出现（之前多出 48px 空白 + 一条分隔线，看着像掉到页面底部）。
- `GATEWAY_TAG` 不变（仍 v0.58.0-alpha）；`agentd` 不变。

## [0.19.7-alpha] - 2026-11-23

**审批终端从「一串子命令」变成「键盘就能操作的字符界面」，并且装完即用。**

- `GATEWAY_TAG` v0.57.1-alpha → **v0.58.0-alpha**：
  - `wist-approve` 拆成**独立仓**（`dayu-sec/wist-approve`，CI 对齐 `wist-agentd`）；
    网关不再构建它、也不再烘到镜像里。
  - 审批终端安装包改走**包管理**（与 agent 安装包同一套）：管理面录入来源 → 网关拉取并缓存 →
    分发只读缓存。栈侧用 `scripts/install-approver-package.sh --tag <tag>`（把包放进 `packages/`
    并登记 `/packages/<文件名>`），`--check` 看网关当前登记了什么。
  - CLI 自身的改进（字符界面、装到 `~/bin`、`~/.wist/config.toml` 免配置）随这一版一起来。
- `WEB_TAG` **v0.45.0-alpha**：审批页新增「安装与钥匙」tab（安装命令 + 审批公钥从表格下方
  独立出来），安装提示文案同步为 `~/bin`。
- `agentd` 不变。
- 已装过旧版（`~/.wist/bin/wist-approve`）的机器：重跑一次安装即可，脚本会提示旧副本可删。

## [0.19.6-alpha] - 2026-11-23

**修复：审批人装不上 CLI（503 `approver_package_unavailable`）。**

制品原来要有人登录网关主机手工投一次，多站点 / 四十台起步的现场必然被漏。现在三个平台的
`wist-approve` **直接烘在网关镜像里**（`/usr/share/wist/approver-package/<triple>/wist-approve`），
分发面开箱可用，隔离站点也能拿。

- `GATEWAY_TAG` v0.57.0-alpha → **v0.57.1-alpha**（前端 / agentd 不变）。
- `scripts/install-approver-package.sh` 语义改为**覆盖工具**（默认不需要跑）：
  - 覆盖落点 `<栈根>/configs/gateway/state/approver-package/<triple>/wist-approve`，
    优先级高于镜像内置；投完仍不需重启容器。
  - 只有两种情况要跑：① 不等网关发版就换 CLI；② 网关还在 ≤ v0.57.0。
  - `--check` 默认**不再因缺覆盖而失败**（空 = 走镜像内置）；要当门禁用
    `--check --require-all`（离线站点 / 旧镜像）。
- `agentd` 无需变更。

## [0.19.5-alpha] - 2026-11-23

**审批从网关搬到客户侧：`wist-approve` CLI 由**网关自己**分发。**

外部签发（审批权归客户）落地后，网关页面不再有投票 / 签发按钮 —— 审批人用自己的机器上的
`wist-approve` 完成「投票 + 用私钥签名」。CLI 制品由**网关**分发（`/api/v1/approver/…`），
而不是只发 GitHub Release：隔离站点根本连不上外网，网关是唯一必然可达的地址。

- `GATEWAY_TAG` v0.56.0-alpha → **v0.57.0-alpha**：新增审批公钥登记面
  （`/api/v1/admin/approver-keys`）、签发载荷面（`/approvals/{id}/signing-payload`）、
  外部证明校验（`issue` 可带 `attestation`，七条校验后再入库），以及审批终端分发面
  （`/api/v1/approver/packages|install/…`，**公开无鉴权、不含任何凭据**）。
- `WEB_TAG` v0.43.0-alpha → **v0.44.0-alpha**：响应审批页改为**只读**（每行给出可直接复制的
  命令），新增「审批公钥」区块（导入 / 显示指纹 / 吊销 / **重新启用已吊销**），以及「安装审批终端」
  区块（按平台给出一条 `curl … install.sh | sh`，基址取管理面的 Agent 对外地址）。
- 新增 `scripts/install-approver-package.sh`：把 `wist-approve` 制品投放到
  `configs/gateway/state/approver-package/<triple>/wist-approve` —— 网关容器挂的就是这个
  目录，投放后**不需要重启**，审批人重新下载即可拿到。

### 部署后要做一步（不做的话审批人下载会 503 `approver_package_unavailable`）

```bash
scripts/install-approver-package.sh --tag v0.57.0-alpha           # 有外网：从 GitHub Release 拉
scripts/install-approver-package.sh --from ./downloads            # 隔离站点：用离线 tar.gz
scripts/install-approver-package.sh --check --tag v0.57.0-alpha   # 核对（含「制品是哪个 tag 投的」）
```

- 三个 triple 固定：`x86_64-unknown-linux-musl` / `aarch64-unknown-linux-musl` /
  `aarch64-apple-darwin`，与网关的分发白名单（`install_package.rs` 的三个 `PLATFORM_*`）一致。
  Linux 制品是**静态 musl**：审批人的跳板机常是 CentOS 7/8 这类老系统，绑 glibc 版本的
  二进制在那边连加载器都过不去。
- 源基址可换（默认 GitHub Release）：`APPROVER_ARTIFACT_BASE=https://<COS 桶域>/wist-gateway`，
  下载地址 = `<基址>/<tag>/<文件名>`。**不要**拿 `ARTIFACT_HOME` 来用 —— 那个是
  wist-knowledge 的源基址，仓库名不同。
- 这一步**故意不接进 localize**：隔离站点没有外网，挂上去会让 `gops sys localize` 与升级的
  `regenerate` 阶段直接失败；而且制品文件名固定，`gx.download` 的 `reuse_cache` 不判版本，
  升了 tag 也不会更新。
- 客户侧安装：`curl -fsSLk '<网关>/api/v1/approver/install/<triple>/install.sh' | sh`
  （脚本里内嵌包摘要，装完打印下一步；**私钥不随包分发**，由审批人自己生成）。

## [0.19.4-alpha] - 2026-11-23

**修复：执行成功了，页面上却没有任何反馈。**

结果其实已经落库（`action_result` 表里有完整报文），命令也已经结单 —— 只是发起页的预览
只活在当次会话里（`actionId` 是组件 state），刷新一次就再也找不回来。

- `GATEWAY_TAG` v0.55.0-alpha → **v0.56.0-alpha**：新增
  `GET /api/v1/admin/agents/{agent_id}/action-results?limit=N`，按 `received_at` 倒序
  返回这台机器最近的执行结果（默认 10 条，上限 50）。
- `WEB_TAG` v0.42.0-alpha → **v0.43.0-alpha**：发起页预览下方新增「最近的执行结果」区块，
  刷新页面后仍能看到历史，展开可看候选清单。
- `agentd` 无需变更（仍是 ≥ v0.42.0-alpha 即可，0.42 起才会上报执行结果）。
- 升级后现场可见的差异：执行完的命令在「发起响应」页里不再消失，会留在「最近的执行结果」。

## [0.19.3-alpha] - 2026-11-22

**修复：`action_plan` 命令永远显示「执行中」。**

- `GATEWAY_TAG` v0.54.0-alpha → **v0.55.0-alpha**（前端 / agentd 不变）。
- 网关收到 agentd 的执行结果时，顺手把对应的 `action_plan` 命令结单为
  `succeeded` / `failed`。此前它只落结果、不结命令，因为 agent 只在「取走」时回报
  `accepted`，执行完没有终态 ack —— 于是命令队列里那些计划永远停在 `claimed`。
- 配套：`wist-agentd` 需 **≥ v0.42.0-alpha**（0.42 才真正把执行结果发给网关；
  更早版本的 agentd 从不发送，网关也就无从结单）。

## [0.19.2-alpha] - 2026-11-22

**前端跟版：发起页对老 agentd 给出明确拒绝，不再是无限「等待结果」。**

- `WEB_TAG` v0.41.0-alpha → **v0.42.0-alpha**（网关 / agentd 不变）。
- 新增 agentd 版本闸：**< 0.37.0 无法执行响应计划**（不认识 `kind = action_plan`），
  页面直接说明并禁用发起；读不到版本只提示、不挡。
- 等待态显式化：显示已下发的 action 与已等秒数，超过 45 秒给出排查原因与任务队列链接。
- 修掉文案里被原样显示的 `**`。

> 现场注意：agentd 0.36.0 的机器**升完包也不会自动变好** —— 需要把 agentd 升到 ≥ 0.41.0
> （本次链路验证过的版本），否则发起页会一直挡在版本闸上。

## [0.19.1-alpha] - 2026-11-22

**前端跟版：单机页也有「响应」tab。**

- `WEB_TAG` v0.40.0-alpha → **v0.41.0-alpha**（网关 / agentd 不变）。
- `/agents/:agentId/response`：单机页头（主机指标 / 采集工作 / 用途 / 指标标签 / 一次性调查）
  后面新增「响应」，与主机列表的「发起响应」共用同一个面板。
  处置的起点是一台具体的机器 —— 在「主机指标」看到盘满了，下一步就在同一页头下点「响应」。

## [0.19.0-alpha] - 2026-11-22

**响应可以从页面发起了：主机页新增「发起响应」，第一次把处置链路从 UI 走通。**

### 组件

- `GATEWAY_TAG` v0.53.0-alpha → **v0.54.0-alpha**，`WEB_TAG` v0.39.0-alpha → **v0.40.0-alpha**。
- agentd **不变**（v0.41.0-alpha 已含所需的全部改动）。

### 新增（发起响应）

- **`/hosts` 变成 tab 壳**：「主机清单」+「发起响应」。
- 发起页（第一版只开 `disk.cleanup`）：选机器 → 选范围（临时目录 / 已轮转日志）→
  填最小年龄与硬上限 → **先预览（R0，只读）** 看到候选清单 → **提交清理（R2）** 进审批。
- 网关为此新增两项只读能力（均自动迁移，无配置项）：
  - **执行结果落库**（新表 `action_result`，`migrations/sqlite/0046_action_result.sql`）：
    过去 agentd 上报的结果**只回 ack、直接丢弃**，现在按 `(agent_id, action_id)` 幂等存下整份报文，
    新增 `GET /api/v1/admin/agents/{id}/action-results/{action_id}` 读回。
  - **目标画像** `GET /api/v1/admin/agents/{id}/plan-target`：`platform` / `arch` 只来自
    agent 上报的事实；没报过就回 `409 action_plan_target_unknown`，不编默认值。

### 升级注意

1. **预览也要授权单**：`disk.cleanup.preview` 是 R0，同样受响应授权单约束。
   没签授权单的机器点预览会看到「去签授权单」的提示 —— 先到「采集授权 → 响应授权」签一张。
2. **目标画像依赖事实摘要**：从没上报过事实的机器无法生成计划（页面上会提示先刷新事实）。
3. 只开放了清理一个动作；其余 18 个 opcode 缺参数契约，前端不做自由参数输入。

## [0.18.0-alpha] - 2026-11-22

**响应能力从「一次一审」扩到「时间窗授权」：低风险动作可以在一段有期限的窗口内执行。**

### 组件（升级注意）

- `GATEWAY_TAG` v0.52.0-alpha → **v0.53.0-alpha**，`WEB_TAG` v0.38.0-alpha → **v0.39.0-alpha**。
- **agentd 必须 ≥ v0.41.0-alpha**（读者先发）：旧 agentd 把 R3 的审批下限硬编码成 2，
  会拒绝新网关签发的「1 人 R3」证明。

### 新增（响应授权单：时间窗授权）

- 授权现在有**两条并列来源**：单次审批（一份计划一次）与**响应授权单**
  （一台机器 + 风险上限 + 时间窗，窗口内免逐次审批）。
- 页入口：**采集授权 → 响应授权**（`/collection-grants?tab=response`）。
  可设风险上限（R0/R1/R2）、有效期（15 分钟 / 1 小时 / 1 天 / 7 天）、
  可选 opcode 白名单与理由；支持撤销（二次确认）。
- 授权单**必须有期限**（默认 24h，上限 7 天，下限 15 分钟），不存在「无限期」。
  R3（破坏性）不允许走授权单，必须一次一议。
- 网关在放行时**即时签发**证明（`approval_id = grn_…`），agentd 的本地验签逻辑不变。

### 升级注意（行为会变）

1. **只读响应不再「免费直发」**：升级后要先到「采集授权 → 响应授权」给机器签一张授权单，
   否则 R0/R1 响应会回 `403 response_grant_missing`。**这一步不能省。**
2. **直发端点不再接受自带的签发证明**：带 `attestation` 的计划回 `400`。
   已签发的计划只能由网关自己下发（审批流 / 授权单）。
3. **R2 靠授权单放行时需要 `[plan_signing]`**：没配私钥回 `503 plan_signing_unavailable`，
   不做「跳过签名」的降级。需要启用批量执行的站点，先把签发私钥配好。
4. **审批改为单次**：R2 / R3 都是一人批一次即可，不再有「R3 需要两名审批人」的报表。

### 已知边界

- 授权单的风险上限一期封在 **R2**。
- 网关不知道每个 opcode 的风险（注册表在 agentd），所以「谎报风险」只能靠 agentd 执行期
  `risk_understated` 兜底 —— 动作不会真的执行，但失败发生在下发之后。

## [0.17.0-alpha] - 2026-11-22

**响应能力的控制面闭环：网关能审批 / 签发执行计划，前端新增「响应审批」页。**

### 组件（升级注意）

- `GATEWAY_TAG` v0.49.1-alpha → **v0.52.0-alpha**，`WEB_TAG` v0.37.0-alpha → **v0.38.0-alpha**。
  一次跟完网关 0.50 / 0.51 / 0.52 三档：下发 ActionPlan → 入队前能力闸 → 审批与签发。
  - 网关新增审批链路：提交计划 → 投票 → 签发（Ed25519 attestation）→ 入队下发。
    新表 `action_approval` / `action_approval_vote`（`migrations/sqlite/0044_action_approval.sql`），
    **启动时自动迁移**，无需手工执行 SQL。
  - 新增可选配置段 `[plan_signing]`（见 `wist-gateway.toml` 末尾的注释示例）：
    **不配私钥就不签发** —— `issue` 回 503 `plan_signing_unavailable`，没有「跳过签名」的降级。
    没写这一段的站点**不会启动失败**，审批页照常可看可批，只是签发按钮会给出明确提示。
  - 启用签发需要两处配合：控制面配 `key_file` / `key_id`；被管机 agentd 的
    `[attestation] trusted_keys` 放同一 `key_id` 的公钥。私钥只留在控制面，**不要**拷到被管机。
  - 下发计划前会做**能力闸**：agentd 没报过 `exec_capabilities` → `409 action_plan_capability_unknown`；
    要的 opcode / 执行 profile 不在上报清单里 → `409 action_plan_capability_missing`。
  - **被管机的 agentd 要先升**：旧 agentd 不认 `kind = action_plan` 的命令，会被本地终审拒掉。
- 前端新增 `/approvals`（侧栏「Agent管理 → 响应审批」）：待批 / 已批 / 全部 三档，
  通过 / 驳回 / 签发并下发。通过不可改票、签发会下发到机器，两处都二次确认。

### 已知边界

- 当前网关只有单一 Admin Token，需要**两名审批人**的 R3 计划在页面上跑不通（提交时回 `409 approval_policy_unsupported`）。

## [0.16.0-alpha] - 2026-11-21

**网关 / 前端跟版到 0.49.1 / 0.37.0（关键进程指标）；云资产采集可选厂商（阿里云）；wparse 启动前做数据面自检。**

### 组件（升级注意）

- `GATEWAY_TAG` v0.48.0-alpha → **v0.49.1-alpha**，`WEB_TAG` v0.36.5-alpha → **v0.37.0-alpha**。
  - 网关新增采集面 **`ProcessMetrics`** 与采集来源 `KeyProcessMetrics`：按策展签名（systemd 单元 /
    可执行名 / 监听端口）选**关键进程**采 rss / cpu / state。**需要被管机器上的 agentd ≥ 0.36.0**
    （旧 agentd 只会少掉这几个面，不报错也不影响其它采集）。
  - 前端现在认得这个来源，并把可采的数据库 / 消息队列指标从「未接」里拿出来。
- 录入知识库包时**先查上游版本、再验内容**：包要求更高的网关版本时现在直接报「需要 ≥ X」
  （`package_incompatible`），不再误报「内容不合法」。现场遇到这两条错误时按提示升网关，不要改知识库内容。

### 新增（云资产采集：厂商可选）

- 新增 `HARVEST_VENDOR`（`TENCENT_CLOUD` 默认 / `ALIYUN`）：数据源模板按它渲染 `vendor` 与
  `[credential]` 键名；阿里云用 `access_key_id`/`access_key_secret` ← `.wist/sec-value.yml`
  的 `ali_secretid`/`ali_secretkey`，腾讯云保持 `secret_id`/`secret_key` ← `toc_secretid`/`toc_secretkey`。
- **启用采集时**换厂商必须同时换 `HARVEST_SOURCE_CODE`：沿用 `tencent-cloud-prod` 会当场失败 ——
  `source_code` 是下游的资源匹配 / 作用域隔离键，把阿里云资产标成腾讯云数据源是静默错数
  （未启用时不渲染可用数据源，允许先选厂商、暂不改 source_code）。
- `HARVEST_TAG` 升到 **v0.8.1-alpha**（含 `Vendor::Aliyun`；不升会在解析 `vendor = "ALIYUN"` 时失败）。
- 初始化脚本与用例跟上：`scripts/init-harvest.sh`、`dev/tests/harvest-config.test.sh` 增加阿里云渲染与错配拒绝。

### 新增（数据面自检：启动前拦住“静默丢数据”）

- wparse 容器在 `exec` **之前**跑 `wparse check`：两个 sink 分组绑同一个 oml matcher 时，引擎不报错、
  只静默丢 OML 富化（下游拿原始字段，VM 回 204 一条序列都不建）—— 2026-11-12 现场因此断流 6 天。
  判据在引擎（warp-parse#375），旧镜像没有 `check` 子命令时只提示、不拦。
- 升级流程新增 **⓪a 强制闸门**（`scripts/check-data-plane.sh`）：在 pull / up 之前用**新镜像**跑一次，
  种子被污染时升级前就红。CI 也跑同一条（`ci.yml` 的绑定身份那一步之后）。

### 新增（gwlinkd 运维）

- `dev/uninstall-gwlinkd.sh`：卸载 / 重装前归档 `identity/` 与配置到 `backups/`
  （含客户端证书与私钥，该目录已在 `.gitignore` 里）。
- `scripts/init-wparse-admin.sh`：读不到 gwlinkd 写的 `credential.json`（属主 root:0600）时**跳过**
  Git 客户端证书投影并提示，不再把 localize 拖死（该投影目前没有消费方）。

## [0.15.7-alpha] - 2026-11-15

**事件号实例段（`WP_INS_ID`）改由中心绑定下发，栈不再注入进程环境变量。**

- 删除 `sys/setting/vars.yml` 的 `WP_INS_ID` 变量与 compose 里的
  `WP_INS_ID: ${WP_INS_ID:-100}`。wparse 的解析优先级是**进程环境 > 工作根 `.env`**，
  compose 一旦注入，gwlinkd 按中心绑定写进 `.env` 的实例号就会被盖掉 ——
  多站点汇到同一个中心时仍然会撞 `wp_event_id`。
- 实例号改由中心「绑定客户」的 `wp_ins_id`（`100..=1123`）下发，gwlinkd 写入
  wparse 工作根 `.env`；未绑定 / 旧中心时 wparse 回退默认 `100`（打 WARN）。
- 多站点共用中心：在中心给每台网关分配不同实例号即可，不再需要改站点 `values/`。

## [0.15.6-alpha] - 2026-11-15

- `WEB_TAG` → `v0.36.5-alpha`：页面上「签发接入券」那块 UI 删了 —— 栈内接入是 `harvest-bootstrap`
  现签现换，页面签出来的券**没有任何消费方**（网关侧的管理面端点保留，bootstrap 走的就是它）。
  卡上只留：接入是自动的 / 表一直是空的怎么查（日志 → 修 token·域名·信任锚 → `gops run start`）/
  要重新接入就删 `harvest-run/state/identity/` 后重跑。
- `WPARSE_TAG`：`0.36.0-alpha` → **`0.36.4-alpha`**。之间几个版本的要点：
  - 0.36.1：TCP/TLS sink 断链**自愈**（1s→30s 退避重建，含 TLS 握手）+ keepalive —— 接收端重启
    后不再需要人工重启 wparse；
  - 0.36.2：`wp_event_id` 改为确定性布局（`秒 32 | 实例 10 | 计数器 22`），并引入 `WP_INS_ID`；
  - 0.36.3 / 0.36.4：接力链路不再覆盖/重复上游 `wp_*` meta（`UPSTREAM_*_KEEP` 开关，默认等于原行为）。
- 新增变量 `WP_INS_ID`（默认 `100`，compose 以 `${WP_INS_ID:-100}` 传入 wparse）。
  **多个站点汇到同一个中心时必须各不相同**（`100..=1123`）：同秒发号 + 实例号相同会撞 `wp_event_id`。
  取值非数字 / 越界会让 wparse **启动失败**（上游有意的 fail-closed）。

### 升级注意

- **TCR 里要先有 `warp-parse:0.36.4-alpha`**：wparse 是上游镜像，不在 wist 发布流水线里。
  站点如果用 `WARP_SPC=dy-sec.tencentcloudcr.com/cloud`，升级前必须先在能推 TCR 的机器上跑
  `WARP_SPC=ghcr.io/wp-labs ./dev/push-images.sh`（源前缀要临时指回 ghcr，否则脚本会认为源就是目标而跳过），
  否则 wparse 容器会卡在拉镜像。
- 多站点共用中心时，给每个站点在 `values/` 里配不同的 `WP_INS_ID`，再 `gops sys localize`。

## [0.15.5-alpha] - 2026-11-15

**把「人工搬运接入券」这条路删掉：栈内接入只有 `harvest-bootstrap`。**

采集器的身份是客户端证书，接入由 `harvest-bootstrap` 完成：每次启动用管理面 token 向网关
现签一张一次性券，**当场换成证书**（券只在内存里活几秒，不落盘），然后 `harvest` 才被拉起。
既然 harvest 只作为本栈的服务存在，就不存在「把券投给采集器」的人工步骤 —— 上一轮短暂加过的
`scripts/harvest-enroll.sh` 已删除（它会制造一条仍需属主对齐、错了还会静默失败的旁路）。

- `WEB_TAG` → `v0.36.4-alpha`、`HARVEST_TAG` → `v0.7.2-alpha`：页面那一段不再教人跑脚本，
  改成说清「自动接入」与「表一直空时按日志修输入、`gops run start` 重跑」，并说明
  「签发接入券」只用于留痕与排障核对。采集器那边同步删掉了人工投券通道（`run` 不再自己接入）。
- README：「起来之后」改写为「云采集的接入（没有人工步骤）」，附三条排查步骤。
- 采集器对 `<state_dir>/enroll.ticket`（以及 `HARVEST_ENROLL_TICKET`）的读取**已删除**：
  `run` 没证书时只报错并退避，接入只由 `harvest-bootstrap` 做（现签现换，券不落盘）。

## [0.15.4-alpha] - 2026-11-15

- `HARVEST_TAG` → `v0.7.1-alpha`、`WEB_TAG` → `v0.36.3-alpha`。
- **接入券不再写进 `.wist/sec-value.yml`**：它是一次性的（默认 24h），不是要轮换/进备份的凭据。
  同栈由 `harvest-bootstrap` 自动完成；跨机投放 `harvest-run/state/enroll.ticket`（0600）
  或一次性环境变量 `HARVEST_ENROLL_TICKET`。`.wist/sec-value.yml` 里只留 `admin_token`
  与云账号凭据。
- 页面上的接入券那一块从「说有哪些通道」改成「能照做」：**什么时候需要**（已经在 worker 表里就不用；
  只有跨机首次接入 / `state/identity/` 丢了才用）、**怎么用**（签字 → 复制 → 落成 0600 文件，
  带完整 `install -m 600 -o 999 -g 999` 命令）、**成功与失败判据**。属主必须是容器运行身份，
  否则采集器读不到会当成「没有券」—— 这正是本栈之前那类权限坑。
- `sources.d/source.toml.tpl` 未启用分支里的「启用步骤」也不再教用户把券写进 `.wist/sec-value.yml`；
  采集器日志在「既无证书又无券」时现在直接点名它要读的那个路径。

### 升级注意

- 如果旧现场在 `.wist/sec-value.yml` 里写过 `harvest_enroll_ticket`：那条键可以删了（已不再读取），
  采集器会按 `enroll.ticket` / bootstrap 现签的方式接入。

## [0.15.3-alpha] - 2026-11-15

- `WEB_TAG` → `v0.36.1-alpha`：修「云资产采集」卡残留的 P1 说明（P2 的按钮已经在上面了），
  并把接入券的说明改成「一次性、同栈部署无需人工」。

## [0.15.2-alpha] - 2026-11-15

**机制：把「挂载真的能建起来吗」变成门禁的一部分。**

0.15.1 修了 harvest 信任锚的挂载嵌套，但那一类错误当时**没有任何一层能拦住**：
`docker compose config` 干净、`dev/tests/*` 全绿、`docker compose create` 也退出 0 ——
只有 `up` 在 runc 里才报 `create mountpoint ... read-only file system`。补三层：

- **静态判据** `scripts/lib/nested-mounts.sh` + `dev/check-compose-mounts.sh`：
  `A ⊂ B` 且 B 是宿主 bind 时，**B 的宿主源 + 相对路径必须已存在**。
  嵌套本身不是错（wparse 的 `/data/{data,.run,identity}` 就这么用），缺挂载点才是错；
  父挂载 `:ro` 是硬失败，可写时是「Docker 以 root 建 → `perms --apply` 整片失败」，两种分别报。
- **localize 门禁** `mounts.nested`（**strict**：挂载点必须真实存在），在 `gops run start`
  之前就拦住；CI 跑 **declared** 模式（干净 checkout 里 `data-plane-run/` 本就不存在，
  只验「有没有脚本在 localize 阶段预建」—— 照 `init-wparse-admin.sh` 的既有做法）。
- **真起容器**`dev/smoke-up.sh`：`up -d --no-deps` → 看 `State.Error` / 状态 → `rm -sf`，
  只断言挂载 / OCI 层，**不断言服务健康**。

回归：`dev/tests/nested-mounts.test.sh`（8 条）钉住两种发作方式、挂文件落在目录上的类型不符、
以及 declared / strict 的差异；`.github/workflows/scripts.yml` 在 `compose-perms` job 里
增加一条 `Validate nested mounts`。

> 发布 stack 前建议跑：`./dev/check-compose-mounts.sh && ./dev/smoke-up.sh --yes harvest-bootstrap`。

## [0.15.1-alpha] - 2026-11-14

**修复 0.15.0 起不来的问题（`create mountpoint ... read-only file system`）。**

- 网关信任锚原本挂到 `/etc/wist-harvest/gateway-ca.pem`，而 `/etc/wist-harvest` 是**配置目录的
  `:ro` 目录挂载** —— Docker 无法在只读挂载里创建文件挂载点，`harvest` 与 `harvest-bootstrap`
  都会启动失败。改成把 `identity/gateway/public/` 以**只读目录**挂到 `/etc/wist-harvest-ca`，
  `HARVEST_GATEWAY_CA_FILE` 跟着指向 `/etc/wist-harvest-ca/gateway-ca.crt.pem`。
- 顺带把单文件改成目录挂载：源缺失时只会得到一个空目录，而不会把 `*.pem` 建成同名目录。
- 回归：`dev/tests/harvest-config.test.sh` 新增「同一服务的挂载目标互不嵌套」断言 ——
  这条会直接抓住本次事故。

> **`0.15.0-alpha` 请勿使用**：云采集两个服务都会起不来。

## [0.15.0-alpha] - 2026-11-14

### 变更（云采集：同栈自动接入 + 工作授权）

- 组件 tag：`GATEWAY_TAG` → `v0.48.0-alpha`、`WEB_TAG` → `v0.36.0-alpha`、
  `HARVEST_TAG` → `v0.6.0-alpha`（三仓同一版本火车，**不可混版**）。

### 新增

- **`harvest-bootstrap` 一次性服务**：gateway 就绪后用管理面 admin token 现签接入券、
  **当场换证书**，再建初始 `plan_version=1` 的 standing（仅在 `HARVEST_ENABLED=true` 且从未授权时）。
  `harvest` 以 `service_completed_successfully` 依赖它。
- `gateway` 容器加 `${WEB_DOMAIN}` **网络别名**：harvest 用 `https://<域>:3000` 连内网，
  验的就是叶证书 SAN 里的域名 —— 客户端无需放宽任何校验。

### 变更

- `HARVEST_GATEWAY_ENDPOINT` 改为**默认留空**：由 `scripts/init-harvest.sh` 按 `WEB_DOMAIN`
  推导（跨机部署才显式填）。
- 采集器身份目录从 `/var/lib/wist-harvest/identity` 挪到 `state_dir/identity`：
  bootstrap 换的证书 `run` 看得见，且容器重建不丢。
- `harvest-run/` 进 `sys-prj.yml` 的 `ignore` + `protect` 与 `.gitignore`（内含客户端私钥）。
- `compat.json`：`supports` 抬到 `wist-gateway >= 0.48.0`，并新增 `wist-harvest >= 0.6.0`。

### 升级注意

- **必须同批升采集器与网关**：`wist-harvest 0.5.x` 只认 `[control]` 与旧端点，混版会停下来。
- 网关 `0042` 迁移把 `harvest_setting` 重命名为 `harvest_setting_removed_0042`；升级后
  同栈由 bootstrap 自动授权（已接中心的站点无需手工操作）。
- 存量站点 `harvest-run/` 为空的新目录由 `localize` 建好并对齐权限（早于 `up`）。

## [0.14.2-alpha] - 2026-11-13

### 变更

- **采集不需要自己的帧标记**：`wist-harvest 0.5.0` 改用 `DSNAP:` 信封（与 agentd 的原文快照
  逐字一致），`schema` 直接写 atlas 的既定契约键 `atlas.in.inventory.v1` —— atlas 的写入端点
  本来就按记录里的 `schema` 分发，不看帧标记。
- 因此数据面**删掉三份只为采集器存在的定义**：`models/wpl/cloud_inventory/`、
  `models/oml/cloud_inventory/`、`topology/sinks/business.d/cloud_inventory.toml`。
  云资产记录现在走现成的 `agent_uplink_obs_dsnap` 规则与 `agent-dsnap` sink 分组。
- `HARVEST_TAG` → `v0.5.0-alpha`。

### 升级注意

- **wire 不兼容，先升数据面再升采集器**：旧采集器发的 `CLOUDINV:` 帧在新规则下没有匹配，
  会落 `miss.dat`；新采集器发的 `DSNAP:` 帧在旧数据面上由现有 dsnap 规则接住（`schema` 透传）。
- 云资产会写进 `agent-dsnap.jsonl`（与主机快照同一个文件），元数据标签是 dsnap 的 ——
  这是复用现有分组的代价；要分开文件就得在 infra 里再加一个分组。
- 存量站点的工作根是 `cp --update=none`：旧的 `models/wpl|oml/cloud_inventory/` 与
  `topology/sinks/business.d/cloud_inventory.toml` 不会被自动删。已接中心的站点，`models/` 会在同步时整份镜像。
- ⚠ **残留不是无害的（原结论「已经没有规则匹配它们，不影响运行」已被证伪）**：残留文件仍然绑着 OML。
  一旦它与新版分组绑到**同一个** matcher，引擎就会把规则路由给先装载的分组、把 OML 归属给后装载的分组 →
  收数据的分组拿到的是 WPL 原始字段，VM 对缺 `metric` 的行回 204，**一条序列都不建**，
  而 wparse 日志 0 条 ERROR。2026-11-12 现场因此静默断流 6 天（issue #3）。
  之后版本起由引擎自己的 `wparse check` 拦（`scripts/check-data-plane.sh` 在 localize ⑦a
  与容器入口各跑一次；镜像还不带 `check` 时跳过），重复绑定时会阻断/拒绝启动。

## [0.14.1-alpha] - 2026-11-13

### 变更

- **数据入口统一到 `tcp_1:9000`**，删掉采集专用的 `harvest_1` source（原来在容器内 9001）：
  两者连接器参数本来就一模一样（`tcp_src` + `framing = "len"` + `data_format = "ndjson"`），
  区分靠 WPL 的 `CLOUDINV:` 标记、路由按 OML 名，不需要第二条 source。
  `harvest.toml` 的 `[sink] endpoint` 随之改为 `wparse:9000`。
- `tcp_1` 的读实例从 1 提到 **2**：读循环是**按连接串行**的（一个实例一次只在一帧上 `read`），
  两个生产者（gwlinkd 转发的 agent 上送 + harvest 快照）共用一个实例时，
  harvest 发大快照（帧上限 32MB）会把 agent 的帧挡在后面。
- 新增门禁：`harvest-config.test.sh` 第 ⑦ 组钉「入口合约」——`tcp_1` 的端口 / framing /
  ndjson / 读实例数必须与 harvest 的 sink 对得上，且不得再出现 `harvest_1.toml`。

### 升级注意

- **运行态旧文件要删**：工作根是 `cp --update=none`（只补缺失、不删旧），
  存量站点的 `data-plane-run/work/topology/sources/harvest_1.toml` 不会被自动清掉。
  它监听 9001，不影响运行（也不会有流量），但会让人误以为入口还是两条：
  `rm -f data-plane-run/work/topology/sources/harvest_1.toml` 后 `gops run stop && gops run start`。
- 旧 `configs/harvest/harvest.toml` 里还是 `wparse:9001`：必须重新 `gops sys localize`，
  否则采集器会连一个不存在的端口（症状：快照一直发不出去 / 运行报连接失败）。
- `cust_id` 不再依赖 source 级 tag：`tenant_id` 来自 wparse 全局 tag（gwlinkd 写进工作根
  `.env` 的 `WP_GLOBAL_TAGS`），与 agentd 的 `obs_dsnap` 同一条来源。

## [0.14.0-alpha] - 2026-11-13

### 新增

- **常驻服务 `wist-harvest`（云账号事实采集）**：去掉 `profiles: ["harvest"]`，装完就在跑；
  只出网到云 API、出站到同栈 wparse 的 `tcp_1` 统一入口（容器内 9000，`framing = "len"`）；
  **不暴露任何宿主端口**。
  **开不开不再由部署期决定**：中心（网关）持有 `harvest.enabled`，采集器每 30 秒
  自己 `GET http://gateway:3001/api/v1/harvest/control` 问一句（复用管理面 admin token），
  下一拍生效、**不重建容器**；页面上就是网关信息页的「云资产采集」卡。
  失败语义 **fail-closed**：配了 `[control]` 时首拍前不采、首拍失败不采，之后沿用上一拍；
  本地 `HARVEST_ENABLED=false` 是**硬关**（中心说 true 也不采，现场要停就停）。
  新装默认不采：网关 `harvest_setting` 初始 `enabled = 0`，要在页面上打开。
  **采集器不认识客户 / 租户**：一个网关只服务一个客户，客户身份由发送通道在入库时打上
  （wparse 全局 tag `tenant_id`，来自 gwlinkd 写的 `WIST_TENANT_ID`），OML 用它拼 `cust_id`。
  对应 `wist-harvest 0.2.0` 去 tenant、`0.3.0` 加 `[service] enabled`、`0.4.0` 加 `[control]` 自拉。
  凭据复用平台密钥文件 `.wist/sec-value.yml`（键 `toc_secretid` / `toc_secretkey`，
  由 `gops sec` 维护），`.wist` 目录 `:ro` 挂进容器 `/secrets` —— **不进 compose 环境**，
  避免 `docker inspect` 裸奔（与网关 admin token 同一口径）。
  `wist-harvest` 相应把凭据文件模式校验从「只认 0600」放宽为「0600 或 0640（仅属组可读）」，
  并支持**扁平 YAML**（仅 `key: value`；遇到嵌套直接报错，不猜）。
  配置走**与其它组件同一套**机制：模板在 `sys/configs/harvest/`（`harvest.toml.tpl` +
  `sources.d/source.toml.tpl`），渲染值由 `scripts/init-harvest.sh` 备料
  （`configs/harvest/harvest.value.json`），`gx.tpl` 渲染。脚本只剩三件事：备料派生值、
  建 `harvest-run/{spool,state}`（必须早于 `gops sys perms`，否则 docker 建成 root:root）、
  密钥文件提示。
  **数据源文件名固定 `source.toml`**（`gx.tpl` 的 `dst` 不认变量），compose 的 `--source`
  与挂载同名；旧版本的 `<source_code>.toml` 会在 localize 时被清掉。
  本地硬关时 `{{#if harvest_enabled}}` 渲成「只有注释」的合法 TOML —— 不是可用数据源。

  **升级顺序必须先 `gops sys localize` 再 `gops run start`**：容器现在是常驻的，如果先用
  旧 `configs/harvest/`（没有 `enabled`、也没有 `sources.d/source.toml`）拉起，healthcheck
  会因数据源缺失一直 unhealthy。

### 变更

- 网关镜像钉到 `v0.47.0-alpha`、前端到 `v0.35.0-alpha`：新增 `harvest_setting` 表与
  `GET /api/v1/harvest/control`（采集器轮询，挂明文 ingest 监听）+ `GET`/`PUT /api/v1/admin/harvest`
  （页面读写），网关信息页多一张「云资产采集」卡。
- `HARVEST_TENANT_ID` 变量**删除**（采集器不再感知租户）；新增 `HARVEST_ENABLED`
  （本地硬开关，默认 `true` = 允许调度）、`HARVEST_CONTROL_URL`（默认同栈网关 control 端点）、
  `HARVEST_CONTROL_POLL_MS`（默认 `30000`）。
- **`models/knowledge/` 改由 `wp-rules` 发布**：栈种子不再带这 5 个文件
  （`knowdb.toml` / `semantic_dict.toml` / `example/`）。引擎对 `models/` 是**整目录替换**
  （`[project_remote]` 的 mirror 语义），两个发布者共用一个目录就会出现「谁同步谁删掉对方的文件」；
  现在 `models/` 只归 wp-rules，knowledge 随它发版。
  数据库本体仍不在 `models/`：运行时 `authority.sqlite` 在 `<work>/.run/`，`knowdb.toml` 的
  `[provider]` 可指向外部 PostgreSQL —— 这里只有配置与知识数据，可整份替换。
- 新增门禁：`data-plane-config.test.sh` 断言种子里不再出现 `models/knowledge`；
  新增 `harvest-config.test.sh`（渲染 / 常驻 / 中心轮询契约）。

### 升级注意

- 老站点升级后采集**保持原状态不采**：先在页面（或 `PUT /api/v1/admin/harvest`）打开。
  确认清单：网关 ≥ 0.47.0-alpha、`.wist/sec-value.yml` 有 `admin_token` 与 `toc_secretid` /
  `toc_secretkey`、`configs/harvest/sources.d/source.toml` 是真实数据源。
- 老站点的 `data-plane-run/work/models/knowledge/` 会在下一次（拉到带 knowledge 的）`wp-rules`
  同步时被整份镜像替换；同步之前那份旧文件不影响运行。
- 离线站点（未接 Center、不跑 `[project_remote]`）会**没有** `models/knowledge`，引擎回落内置知识
  （wparse 0.36 实测可正常装载）—— 需要现场自定义表时用 `knowdb.toml` 手动放回去。
## [0.13.1-alpha] - 2026-11-13

### 修复

- **syslog 同号入口（TCP/UDP `1514`）语义对齐**：`syslog_tcp_1` 显式 `header_mode = "keep"`，
  与 `syslog_udp_1` 一致。此前 TCP 走连接器默认 `skip`，会把 `<pri>`/RFC5424 头剥掉：
  同一条裸 syslog 走 UDP 命中规则（`sec_log`/`raw_log`），走 TCP 只进 `miss.dat`。
  `README` 把两者描述成等价，现场便把它归因为“端口冲突”（alpha 站点已据此把 UDP 源
  `enable = false` 关掉）。要“只要 body”（如 rsyslog 转 JSON）请另开 source 与端口。
- 新增门禁：`dev/tests/data-plane-config.test.sh` 断言两个 syslog 入口端口一致且都 `keep`，
  防止同号入口再次漂移。

### 升级注意

- **种子不会覆盖运行态**（entrypoint 仍是 `cp --update=none`）：本次只改种子，
  对**新部署**生效；存量站点要到这个修复，得显式同步或跟站点 infra 仓：
  `rm -f data-plane-run/work/topology/sources/syslog_tcp_1.toml` 后再 `gops run stop && gops run start`，
  或等 `wp-infra-*` 下发（alpha 已带）。
  **不要**改成自动覆盖：运行态那份可能已由 Center / 现场改成正确值，种子无法判断。

## [0.13.0-alpha] - 2026-11-12

### 新增

- 数据面新增 **syslog 采集入口（TCP + UDP，容器内同号 `1514`）**：
  宿主 `${WPARSE_SYSLOG_TCP_PORT}:1514/tcp` 与 `${WPARSE_SYSLOG_UDP_PORT}:1514/udp`（默认均 `1514`，
  标准口 `514` 可在 `values/` 覆盖）。UDP 由新增的
  `sys/data-plane/topology/sources/syslog_udp_1.toml`（连接器 `syslog_udp_src`）监听，并显式
  `header_mode = "keep"` 保留 RFC5424 头，裸 syslog 规则才匹配得上；TCP 源同时改名为
  `syslog_tcp_1.toml`（`key = "syslog_tcp_1"`，原来叫 `syslog_1`）。
  **只发布端口不配 source 不会出数**。
- 新增门禁 `dev/tests/sinks-no-field-delivery.test.sh`：种子 sink 不得向计算区数据场（wist-field）
  投递；`wist-field-*` 连接器定义保留为“能力”，真正投递归站点 infra 仓。

### 变更

- `container_workload` 模型改为 `container_workload/container`，字段对齐 K8s 工作负载
  （`node_name` / `namespace` / `pod_name` / `pod_uid` / `service` / `log_path`），
  修掉 `log_confused` sink 的悬空引用。
- `agent_ivsrep` 报告 sink 改为**不轮转**（`max_rolls = 0`）：网关按文件名读 `data/out_dat`，
  轮转后名字带序号/`.gz`，「主机 → 调查」页恒空。
- `ignore` sink 改为按后缀收 `*/ignore`：上游规则目录改名（`host/*` → `kernel_system_host/*` 等）
  不再打断忽略规则收集。
- `data-plane-config` 门禁同步到 2026-11-11 的 sink 命名（`host_*` / `log_*`），
  并断言 `agent_ivsrep` 不轮转。

### 升级注意

- 源 key 从 `syslog_1` 改为 `syslog_tcp_1`；工作根是 `cp --update=none`（只补缺失、不删旧），
  升级前要手工删掉运行态旧文件，否则新旧两份会同时监听 `1514/tcp`：
  `rm -f data-plane-run/work/topology/sources/syslog_1.toml`。
- 新增宿主端口 `1514/tcp`、`1514/udp`（syslog 采集），需在安全组/防火墙按现场放行。

## [0.12.3-alpha] - 2026-11-10

### 变更

- 网关镜像钉到 `v0.45.0-alpha`、前端到 `v0.34.0-alpha`：采集结果改**多字段正交模型**
  （`prerequisites` / `result` / `reasons`），页面把「缺 `smartctl` 这类前置条件未满足」
  显示成「待就绪」而不是红色失败，并原样列出结构化原因。

### 升级注意

- 网关必须**先于 agentd 0.32.0** 生效：那个版本的采集状态新字段会让旧网关整份拒收
  （HTTP 422，不打业务日志），表现为「机器在线但网关一直显示离线」——
  只能看到 `/agent/log-sources` 还在成功，`last_seen_at` 却不再前进。
- **agentd 0.32.1 起不再是硬约束**：上报被拒时 agentd 会自动降级重发旧形状，机器不会离线，
  只是新字段（`prerequisites` / `result` / `reasons`）要等网关升级后才看得见。
- 中心（`wist-control 0.22` / `wist-center 0.35.3` / `wist-center-web 0.29.0`）可以晚一步：
  旧中心对未知字段是**忽略**而非拒收，只是页面仍显示旧的三态。

## [0.12.2-alpha] - 2026-11-10

### 变更

- 网关镜像钉到 `v0.44.1-alpha`：修「在飞闸把过窗的旧调查当成在跑」——一台离线机器上
  1h 前的 `queued` 调查会让中心后续下发**永久 409**（回收只跑在状态上报 / 管理面读取两个
  入口，中心侧碰不到）。过窗的行现在自动失效，窗口内真正在飞的依旧拦。

### 兼容性

- 纯行为修正：接口、错误码不变；无需同时升 gwlinkd / center。

## [0.12.1-alpha] - 2026-11-10

### 变更

- 网关镜像钉到 `v0.44.0-alpha`：
  - **命令队列只读口**（agentd 要执行的一次性命令，含中心下发）：
    `GET /api/v1/admin/agents/{id}/commands`（单机）与
    `GET /api/v1/admin/agent-commands`（全机队），状态闭集 `queued/claimed/acked/expired/superseded/all`；
  - 主机指标在注册表画像为空时回落到数据面 `system_host_info`（不再返回空主机名 / 空 IP）。
- 前端镜像钉到 `v0.33.0-alpha`：新增「Agent管理 → 任务队列」（`/commands`），
  看调查 / 重采 / 刷新谁在等、谁在跑、谁回了什么，并标出是否是中心下发的。

### 升级注意

- 需要宿主侧 **gwlinkd ≥ 0.22.0** 才能把中心的调查命令转发到网关（由中心发布/升级计划分发）。
  旧 gwlinkd 仍可运行，只是中心下发调查会 409（`agent_investigate_unsupported`）。
- 报告正文在计算区证据库；中心是否展示由 **center 栈**的 `[evidence]` 决定，与本栈无关。
- 旧网关（< 0.44）不会挂队列路由：前端这一页会提示「网关很可能是旧构建」，其余页面不受影响。

## [0.12.0-alpha] - 2026-11-09

### 变更

- 网关镜像钉到 `v0.42.0-alpha`：Agent 明细带数据清单（采集授权 + 调查数据）。
- 新能力需要宿主侧 gwlinkd ≥ 0.21.0（由中心发布/升级计划分发）：清单转报与 `report-agents`
  按需刷新；旧 gwlinkd 仍可运行，只是看不到清单、刷新会 409/400。

### 兼容性

- 旧 gwlinkd 仍可运行（周期清单不可见、按需刷新 409/400）；建议按
  `center → gwlinkd → gateway` 顺序升级。

## [0.11.1-alpha] - 2026-11-09

### 修复（多行日志上送不再被切碎：数据面 `tcp_src` 用 `len`）

- **入向 `framing`: `auto` → `len`**（`connectors/source.d/07-tcp_src.toml` 与
  `topology/sources/tcp_1.toml`）。`auto` 的实现是「先试长度前缀，不行再回退按行」，而回退判定
  不看「长度前缀是否还在读取中」：agentd 的 `len` 帧在 read 边界被切成两半时，前半段
  `1234 {"schema"...` 会先被当成一条行记录交付，后半段再按行切 —— 现场表现就是数据面收到
  半条 JSON / 一行里混着帧头（issue `dayu-sec/wist-agentd#43`）。多行正文（`container_cri`
  的堆栈、缩进续行）必现，单行日志靠 `tcp_recv_bytes` 恰好装得下才“看起来正常”。
- 与 agentd **0.30.1+** 成对：agentd 上送已固定 `len`（`{字节长度} {帧内容}`），数据面按长度收帧。
- `connectors/sink.d/18-tcp_sink.toml` 的 `framing = "line"` **不在此次修改内**：那是数据面
  回写给 gwlinkd 的**出向**分帧，与入向无关。

### 升级提示（有顺序）

- **先升级 agentd 到 ≥ 0.30.1，再升本栈**。`len` 分帧的接收端不接受行分帧：仍在上报
  `line` 的旧 agentd（≤ 0.30.0）升级本栈后**日志/指标帧会被整批丢弃**，直到 agentd 也跟着升。
  `compat.json` 的 `supports.wist-agentd` 相应提到 `>=0.30.1`。
- 手改过这两个 toml 的现场：确认 `tcp_src` 与 `tcp_1` 两边都是 `framing = "len"`（`tcp_1`
  覆盖 `tcp_src` 的参数，只改一边不生效）。
- 若暂时不能升级 agentd，请把这两个 toml 改回 `auto` —— 能跑，但多行正文仍会被切碎。

## [0.11.0-alpha] - 2026-11-09

### 变更

- **镜像与内容版本跟进**：网关 `v0.41.0-alpha`、知识包 `v0.10.0-alpha`。
  - 网关新增 `container:` 匹配条件：macOS 上跑在 Docker / OrbStack 里的数据库可以按容器名门控；
    知识包（catalog_version 23）随之加上三个 macOS 数据库指标单元。
  - **升级顺序**：本栈已把两者钉在一起；单独升级现场时**先升网关、再激活知识包** ——
    0.40.x 网关不认识 `container:`，会以 `package_content_invalid` 拒收新包（见网关 0.41.0 的
    CHANGELOG）。
- **`KNOWLEDGE_ALLOWED_MATURITY` 认发布通道名**（`alpha` / `beta`）：`scripts/init-gateway.sh`
  渲染前统一归一成 `experimental` / `preview` 并去重，所以 `stable,unknown,beta,alpha`
  与 `stable,unknown,preview,experimental` 等价，现场不用再手动翻译。归一只做在渲染侧，
  所以**升级网关镜像之前**的栈也能用。

## [0.10.13-alpha] - 2026-11-09

### 修复

- **整栈升级不再被自己的门禁误判回滚**（2026-11-08 事故的两个独立根因）：
  - **本地门禁不再自己推导容器 gid**：`secrets.mode` / 属组判据从 `scripts/lib/local-gates.sh` 移除，
    只保留 `secrets.declared`（配置形状）。容器身份只能由 gops 从 `docker compose config` 派生 ——
    旧写法（`grep 'user:' | head -1`）在 compose 新增 `user: "0:0"` 的卷初始化服务后把 gid 算成 0，
    把 `0640 / :999` 这个**正确**状态判成 FAIL。
  - **`scripts/check-stack.sh` 的 `--only <前缀>` 现在也传给本地门禁**：`flow localize` 在 ⓿ 用
    `--gate --only prereq`，那一刻权限状态还没由第 ⑥ 步 `perms --apply` 生产，全量门禁在这里跑必然误报。
- **`scripts/init-gateway.sh` 不再写死 `chmod 600` 密钥文件**：改调 `gops sec fix`（`secrets.mode` 的
  唯一实现，Linux 上还会对齐属组）。写死 0600 会让每次 localize 先把已对齐的文件降级、再靠第 ⑥ 步修回去。

### 新增

- **`prereq.gops_version` 门禁（分两档）**：门禁不再自己推导 gid 之后，旧 gops 的后果
  已经没人在门禁里报。**硬下限 `gops ≥ 2.9`**（密钥靠属组共享、`perms --apply` 会 chgrp 的起点），
  不够就 ⓿ FAIL；**建议 `≥ 2.10.13`**（2.10.12 修软链部署目录的密钥属组派生，
  2.10.13 修 `perms --apply` 幂等），不够只 WARN 不拦。
- **`dev/verify-on-linux.sh`**：发版前在 Linux 预演机把「上一版 → 当前包」升级一遍，
  覆盖 ⓿/⑥/⑦ 三层（开发机与 CI 都到不了）。用法与前置见 `dev/README.md`。
- `dev/tests/local-gates.test.sh`：钉住上述职责边界 + `--only` 过滤 + gops 版本下限（正反用例）。
- `dev/check-compose-perms.sh` + CI job：compose 的 `user:` 与挂载权限契约静态检查（无 gops 时 SKIP）。

### 升级注意

- **gops 硬下限 2.9**（本版新增 `prereq.gops_version` 门禁）。建议同时升到 **≥ 2.10.13**：
  2.10.12 修了软链部署目录下的密钥属组派生，2.10.13 修了 `perms --apply` 幂等 ——
  缺了它们不会让升级回滚，但 ⑥ 可能出现「报已对齐、下一次 `--check` 又 pending」。

## [0.10.12-alpha] - 2026-11-08

### 修复

- **前端跟版 `v0.32.1-alpha`**：采集授权页的主机行状态叠**预检事实**，不再把
  `DatabaseService` 这类带 `match` 条件的面报成「可授权」再让网关回 409；
  预检读不到 / 未探过 / 没上报事实的情况也各有明确原因与「预检」入口。
  详见 `wist-gateway-web` 的 0.32.1 变更。

## [0.10.11-alpha] - 2026-11-08

### 变更

- **前端跟版 `v0.32.0-alpha`**：导航按任务阶段重组为「观测 / 采集 / Agent管理」；
  「Kafka 接入」改名「采集指南」并迁到 `/collection-guide`（旧路径 `/kafka-access` 保留重定向）。
- **知识库跟版 `0.9.5-alpha`**：PostgreSQL / MySQL / Doris 指标单元转为 `active`，
  `DatabaseMetrics` 从此可派单（目录抬到 v22）。

### 升级注意

- 需要重新录入并**激活** `0.9.5-alpha` 知识包，`DatabaseMetrics` 才会出现在可授权列表；
  已激活的旧包不会被自动改写。

## [0.10.10-alpha] - 2026-11-08

### 变更

- **网关跟版 `v0.40.11-alpha`**：接受并透传 agentd 上报的采集结果字段；采集面闭集删除
  四个已废弃指标面（`KafkaMetrics` / `PostgresMetrics` / `MysqlMetrics` / `DorisMetrics`）。
- **前端跟版 `v0.31.4-alpha`**：「Agent 工作」页显示每个采集面的采集结果
  （正常 / 部分失败 / 失败 / 尚未观测 / 暂停 + 原因），摘要区新增「采集异常」计数。
- **知识库跟版 `0.9.4-alpha`**：采集面词表从 26 个收敛到 22 个，删除四个已废弃指标面。

### 升级注意

- 知识包删除了已生效的面：现有知识状态需重新录入/激活；旧包会被网关的追加式校验拒绝。
- 采集结果需要新版 agentd 上报；旧 agentd 下页面不显示该字段（不影响其它内容）。

## [0.10.9-alpha] - 2026-11-08

### 修复

- **前端跟版 `v0.31.3-alpha`（原 0.31.2）**：「采集授权」页（`/collection-grants`）也
  不再列没有采集单元的面。0.31.2 只改了「采集面全景」，授权页仍全量渲染 26 个面，
  已废弃的 `KafkaMetrics` / `PostgresMetrics` / `MysqlMetrics` / `DorisMetrics` 又冒出来了。
  两处现在用同一判据（面有没有单元），与「是否真的能派活」一致。

## [0.10.8-alpha] - 2026-11-08

### 修复

- **网关跟版 `v0.40.10-alpha`（原 0.40.9）**：0.40.9 的运行镜像用了 `distroless/base-debian13`，
  而 Rust 产物动态链接了 `libgcc_s.so.1`（panic 展开），base 变体不含它 ——
  容器**退出码 127、无限重启**，日志只有一句
  `error while loading shared libraries: libgcc_s.so.1`。
  0.40.10 改用 `cc` 变体（只大 1.1MB，压缩后 20.3 vs 19.2MB）。
  - 升级到本版前先确认镜像已就绪：`docker manifest inspect ${WIST_SPC}/wist-gateway:v0.40.10-alpha`。
  - 若已误升 0.40.9，回退方式是 `GATEWAY_TAG=v0.40.8-alpha gops run start`。

## [0.10.7-alpha] - 2026-11-08

### 变更

- **网关跟版 `v0.40.9-alpha`**：运行镜像从 `ubuntu:24.04` 换成 `distroless/base-debian13:nonroot`
  （压缩后 38.2 MB → 19.2 MB），发布流水线拆成「每架构一个 job + `imagetools create` 合并
  manifest」。实测发布耗时（docker 阶段）13m19s → **10m50s**：剩下的时间几乎全在
  **跨境外推 TCR**（`pushing layers` 542/610s，约 35 KB/s），不是构建。
  - 0.40.8 已经把 QEMU 去掉了（`apt-get` 那层 136s）；0.40.9 把镜像里最后一个 `RUN` 也去掉了。
  - **镜像里没有 shell**了：直接 `docker exec … sh` 会失败。排障脚本
    （`show-wparse-state.sh` / `diagnose-wparse-drift.sh`）都是 `exec` 到 wparse 容器，不受影响。
- **前端跟版 `v0.31.2-alpha`**：采集面全景默认不列**没有采集单元**的面（目前就是已废弃的
  `KafkaMetrics` / `PostgresMetrics` / `MysqlMetrics` / `DorisMetrics`）。顶部会提示“另有 N 个面
  无采集单元”，点“仅定义”仍可看到 —— 新面已入词表但还没配单元时也走这条口子。
- **WarpParse 升到 `0.36.0-alpha`**（原 `0.35.3-alpha`）。上游改动都不破坏现有配置：
  新增 WPL `xml(...)` 结构化类型（纯新增）、修复 `{*(key=)}` 分隔符模式、指标新增
  `tenant_id` 标签（缺失取空串，旧看板仍可用）。

### 修复

- **`localize` 不再下载镜像**：`scripts/init-wparse-admin.sh` 原来用
  `docker run <目标镜像> … chown` 给命名卷改属主，该镜像不在本地时会在 **localize 里
  隐式拉 300MB**（输出还被 `>/dev/null` 吞掉）——现场现象就是 `localize` **无声卡十几分钟**。
  现在：
  - localize 只做本地化（目录 / token / 证书投影），**完全不碰镜像与容器**；
  - 命名卷属主改由 compose 新增的 `wparse-volume-init`（`user: 0:0`，`up` 时运行）负责，
    `wparse-run-init` 以 `service_completed_successfully` 依赖它；
  - 下载归 `gops run download`（compose pull）——只有那里能统一换源/加速。
  实测：`localize` 从卡十几分钟变成 **6.2 秒**。

## [0.10.6-alpha] - 2026-11-08

### 修复

- **包已在投放目录里时，两个导入脚本会静默中止**：`scripts/import-knowledge.sh` /
  `scripts/import-package.sh` 无条件 `cp -f`，源与目标指向**同一个文件**时 cp 返回 1
  （`are identical, not copied`），`set -e` 直接把脚本干掉 —— 症状是「命令跑完但什么都没发生」，
  `--set` 连一次 API 都没发出去。现场触发就是 `packages/` 里已有 0.9.3-alpha 包、
  再跑 `import-knowledge.sh packages/… --set`。现在同文件只打印「已在投放目录」并继续。
- `scripts/lib/local-gates.sh` 的 `secrets.mode` 闸门只在 Linux 上判：macOS 桌面版的挂载
  不映射 uid/gid，`gops sec` 写 0600 而栈声明 0640，两边永远对不上，而 mode 在 mac 上
  根本不影响容器能不能读（与旁边那道属组检查同口径）。

### 变更

- 网关跟版 `v0.40.7-alpha`（原 `v0.40.6-alpha`）：预发布知识包的 `compat.json` 版本不再误报
  「身份不一致」，录入后 `compatibility` 是 `ok` 而不是一条恒定的 `warn`。

## [0.10.5-alpha] - 2026-11-08

### 修复

- **`allowed_maturity` 渲染成了 HTML 转义形式**（`&quot;`），网关启动直接 TOML 解析失败、
  容器重启循环（症状：`Parsing /config/wist-gateway.toml: string values must be quoted`）。
  `gx.tpl` 默认对 `{{var}}` 做 HTML 转义，含引号的值必须用三花括号 `{{{var}}}`。
  0.10.4 只影响**重新 localize 过**的站点（未重渲的站点配置里没有这个键，不受影响）。

## [0.10.4-alpha] - 2026-11-08

### 新增

- **知识包成熟度白名单可配置**（`KNOWLEDGE_ALLOWED_MATURITY`，逗号分隔，默认 `stable,unknown`）。
  网关从 0.40.5 起会校验包内 `manifest.json` 的 `maturity`，默认只收 `stable` / `unknown`；
  测试站要装 `-alpha` 知识包，就在 `values/sys_value.yml` 覆盖成
  `stable,unknown,experimental`，再 `gops sys localize` + `gops run start`。
  写错值会在 localize 就报错，不会拖到网关启动才拒。
- 渲染结果写进网关配置的 `[knowledge] allowed_maturity`（缺渲染值时整键不渲染，走网关默认）。

## [0.10.3-alpha] - 2026-11-08

### 变更

- **网关跟版 `v0.40.6-alpha`**（原 `v0.40.5-alpha`）：0.40.6 的词表认识两个新面
  `DatabaseMetrics` / `MessageQueueMetrics`（对应知识库 0.9.3 的指标面收敛）。
- **初始知识库包跟到 `v0.9.3-alpha`**（原 `v0.9.1`）：`catalog_version` 20，
  采集面 26 个（22 在用 + 4 已废弃），数据库 / 消息队列指标单元从基线包移出。

### 升级注意

- 知识库面收敛后，**纯业务机（`LinuxHost`）不再展开数据库 / 消息队列指标面**；
  需要这些指标的机器要先被归类为 `LinuxData`（或后续通过“单机叠加包”手动加成）。
- 已授权的工作锁在旧 `catalog_version`，不会被自动改写；要让新归属生效需重新授权。

## [0.10.2-alpha] - 2026-11-08

### 修复

- **网关跟版 `v0.40.5-alpha`**（原 `v0.40.4-alpha`）：0.40.5 新增知识包**成熟度闸门**
  （`[knowledge] allowed_maturity`）—— 录入时校验包内 `manifest.json` 的 `maturity`，
  不在允许列表回 409 `package_maturity_not_allowed`。缺省允许 `stable` + `unknown`，
  旧包（无该字段）照旧能录入。

## [0.10.1-alpha] - 2026-11-08

### 修复

- **网关跟版 `v0.40.4-alpha`**（原 `v0.40.1-alpha`）。`wist-knowledge 0.9.2-alpha` 的
  `linux-kafka-metrics` 单元用的是 `KafkaCluster` 来源类型，而网关要到 **0.40.2** 才认识它 ——
  旧网关导入该知识包一律 **HTTP 422 `package_content_invalid`**
  （`unit linux-kafka-metrics: unknown source kind "KafkaCluster"`）。

### 升级注意

- 站点若在 `.env` / `values/` 里本地覆盖过 `GATEWAY_TAG`，本次产品默认不会生效 ——
  要一并改成 `v0.40.4-alpha`（或删掉覆盖后 `gops sys localize`），再 `gops run start` 重建网关容器。

## [0.10.0-alpha] - 2026-11-08

### 变更（破坏性）

- **计算区写入端点改成可复用连接器**：新增 `sys/data-plane/connectors/sink.d/24-wist-field_sinks.toml`，
  定义 `wist-field-evidence` / `wist-field-atlas` / `wist-field-metrics` 三个连接器；
  sink 分组只写 `connect = "wist-field-*"`，端点 / 报文形状 / 批量 / 超时收在一处，
  `agent_metrics` 不再重复这些参数。
- **变量改名，旧名移除**：`ATLAS_SINK_URL` → `FIELD_ATLAS_URL`、
  `EVIDENCE_SINK_URL` → `FIELD_EVIDENCE_URL`、`CONSOLE_VM_ENDPOINT` → `FIELD_METRICS_URL`。
  计算区在文档与注释里统一改称「数据场（wist-field）」，地址语义不变。

### 升级注意

- 现场 `.env` / `values/` 里若述写着**旧变量名**，升级前改掉，或跑 `gops sys localize` 重新生成。
  **新名没设时不报错**，会静默落到缺省地址（`host.docker.internal`）——
  「数据面与计算区不同机」的现场会因此写错端点且没有任何提示。

### 新增

- `dev/tests/wist-field-connectors.test.sh`：起本地 stub，验三个连接器的端点路径、
  报文格式（证据 `json` 数组 / atlas `ndjson` 单对象 / VM ndjson 单行）与幂等键 `cmd_id`。

## [0.9.0-alpha] - 2026-11-06

### 新增

- **数据面可写入计算区（wist-console-stack）**：新增三个变量 ——
  `ATLAS_SINK_URL`（默认 `http://host.docker.internal:18801`）、
  `EVIDENCE_SINK_URL`（默认 `http://host.docker.internal:18800`）、
  `CONSOLE_VM_ENDPOINT`（默认 `http://host.docker.internal:18428`）。
  采集指标在原有「网关栈自己那份 VictoriaMetrics」之外，**再写一份到计算区**（星象台查那份）。
- **Agent 指标帧带主机身份**：`host_name` / `host_ip` / `os` / `arch` / `kernel` 作为 label 下发，
  控制面可以按主机维度出指标；读不到就不写（不补空串、不污染序列）。

### 变更（跟版）

- **网关 `v0.40.0-alpha` → `v0.40.1-alpha`**：macOS 主机的安装命令改为校验安装脚本自身的 sha256，
  不再钉网关证书 —— 网关前面有终止 TLS 的代理/负载均衡、或网关换过证书时不再失效。
  已发出的 macOS 安装命令需要重新复制一次。

### 变更（升级注意）

- **兜底 sink 分组 `gateway-logs`（`oml = ["*"]`）已删除**：未命中任何 sink 分组的记录现在会被
  **直接丢弃**，不再落 `data/out_dat/gateway.json`。自建 / 覆盖 sink 时务必让 OML 名精确命中
  （或显式写 `*/<名>`），否则现场表现为「agentd 说发了、数据面一帧都看不到」。
- **没有部署计算区的现场要显式处理 `CONSOLE_VM_ENDPOINT`**：指标的双写端点不可达时，连接器会重试并
  最终落 rescue 文件（每批一个），不是静默丢弃 —— 会在磁盘上持续积累。没有 console 的现场，把
  `CONSOLE_VM_ENDPOINT` 覆盖成网关栈自己那份 VM 的地址，或在 `sys/data-plane/topology/sinks/business.d/agent_metrics.toml`
  里删掉 `vm_metrics_console` 段。
- **gwlinkd 的升级执行器改为默认绝对路径**：`GWLINKD_UPGRADER_PROGRAM=/usr/local/bin/gops`，
  新增 `GWLINKD_FLOW_PROGRAM=/usr/local/bin/gx`（模板里多一个 `flow_program` 位）。`tool-copy` 升级是
  就地 rename，目录需可写、且系统作用域下可见；升级前确认这两个程序就在 `/usr/local/bin`，
  否则升级计划会 spawn 报 ENOENT。若现场在 `values/` 里覆盖了 `GWLINKD_UPGRADER_PROGRAM`
  （典型指向 `~/bin/gops`），**请一并覆盖 `GWLINKD_FLOW_PROGRAM`**，否则 `gx` 会被装到系统目录。
- **gwlinkd 系统服务固定以 root 运行**（不再支持 `--run-as`）：它要写栈文件、`chown` 挂载点
  （`gops sys perms`）、自更新覆盖二进制。升级后 `state/` 等运行态会是 root 属主；需要改回部署
  用户就 `sudo chown -R <用户> …`（`dev/install-gwlinkd-dev.sh` 已同步这一口径）。
- **`host.docker.internal` 只在 Docker Desktop（macOS / Windows）可用**：Linux 宿主需要把上面三个
  计算区地址覆盖成 console 机器的内网地址，并把对方的 `EVIDENCE_SINK_BIND_IP` / `ATLAS_INGEST_BIND_IP` /
  `VM_BIND_IP` 从回环改掉。

## [0.8.41-alpha] - 2026-11-05

### 变更（兼容声明）

- `compat.json` 的 `supports` 跟上本栈实际固定/验证过的组件（**只告警、不阻止部署**）：
  - `wist-gateway`：`>=0.26.0` → **`>=0.40.0`**。本栈自带的初始知识库 0.9.1 目录里有
    `multiline = "container_cri"`，只有 ≥ 0.40.0 的网关（contracts ≥ 0.10.1）能载入；
    更旧的网关跑得起栈，但知识库会在录入时被整包拒载。
  - `wist-agentd`：`>=0.10.0` → **`>=0.25.0`**。容器 stdout 的多行合并需要 0.25.0 的
    `container_cri` 折叠；旧 agent 上这条来源会被网关按能力清单裁掉，其余采集面不受影响。
- 内容与 0.8.40-alpha 一致（组件 tag / 变量无变动），仅兼容声明与版本号变化。

## [0.8.40-alpha] - 2026-11-05

### 变更（跟版）

- **网关 `v0.39.0-alpha` → `v0.40.0-alpha`**：第一个内置 `container_cri` 读法词表的构建
  （依赖 `wist-contracts 0.10.1`）。旧网关会在校验知识库目录时把该读法当成未知值、**整包拒载**。
- **初始知识库 `v0.8.1` → `v0.9.1`**（`KNOWLEDGE_PATH`）：容器 stdout 改 `container_cri` 多行合并；
  包内 `compat.json` 声明 `requires: wist-gateway >=0.40.0` / `supports: wist-agentd >=0.25.0`。
- 升级注意：`wist-agentd 0.25.0-alpha` 已发（才能折叠 CRI 多行）；旧 agent 上这条来源由网关按
  能力清单裁掉，其余采集面不受影响。前端 `WEB_TAG` 不变（本次 web 只有注释变更、未发版）。

## [0.8.36-alpha] - 2026-11-05

### 修复

- **`gops sec list|get|run` 在本栈不可用**：`sys-prj.yml` 丢了 `secrets:` 声明（2026-11-03 `7592bb6`
  随「控制台入口 basic auth」进来，24 分钟后那笔整包 revert 时被一并带走），于是 `gops sec`
  回退到旧约定 `.galaxy/sec_value.yml` —— 那份不存在，症状是「未加载到任何密钥」。
  已补回 `.wist/sec-value.yml`（`mode: "0640"`：容器以 999 只读挂载、按属组读；`expose` 留空：
  网关自己用 `WIST_GATEWAY_SEC_FILE` 解析 `${SEC_*}`，不把密钥注进 compose 环境）。
  现场文件若还是 0600，`gops sec fix` 收敛一次即可。
- **`port.available` 不再把本栈自己的端口当成被占**（`wist-stackcheck-core` 0.1.4 → **0.1.5**）：
  Docker 会把相邻宿主端口折叠成区间（`127.0.0.1:3102-3103->3102-3103/tcp`），旧解析只认单端口，
  于是 `gops prj upgrade` 在栈运行中跑 `--gate` 时误报并整工程回滚。

## [0.8.39-alpha] - 2026-11-05

### 修复

- **门禁 `--gate` 的退出码回到契约**：只按阻断类 FAIL 判定（返回 2），WARN 一律 0 ——
  `gx.cmd` 把任何非零当失败，0.8.37/0.8.38 在 WARN 时返回 1 会让每次 localize 回滚。
- `GATE_RENDER_FILES` / `GATE_EXTRA_GATES` 改为 `export`（供 source 进来的库消费）。

## [0.8.38-alpha] - 2026-11-05

### 修复

- `scripts/lib/local-gates.sh` 过 `dev/lint.sh` 的 shellcheck（SC2034 / SC2318 / 未用变量）——
  0.8.37 的 Release 就是卡在这道门上（tag 已删，用本版）。

## [0.8.37-alpha] - 2026-11-05

### 新增：栈级本地门禁（`check-stack.sh --gate`）

`--gate` 之前只有 stackcheck（Rust）的**配置语法**判断；2026-11-05 一天六次现场事故里
5 次是**部署事实不一致**，而语法检查全绿。现在 `--gate` 额外跑 `scripts/lib/local-gates.sh`：

- `secrets.declared` / `secrets.mode` / `secrets.group`：有 `.wist/sec-value.yml` 就必须声明
  `secrets:`（否则 `gops sec` 静默回退旧路径、报「未加载到任何密钥」），且权限/属组要跟容器 gid 一致；
- `render.applied`：渲染产物（gateway/web/gwlinkd 的配置）比容器启动时间新 → 提醒“改完配置没重载”；
- `port.owner`：`port.available` 失败时直接列出**占用者容器名**；
- `ops-prj.addr`：交付态 `ops-prj.yml` 的系统地址必须是可跟版的 `url`（带 `{version}`），
  不能是 `path: /tmp/...` —— 否则 `gops prj upgrade -v X` 去死目录找包。

### 升级注意

- 网关栈升级后，老的部署副本可能被 `secrets.declared` 判红 —— 跟上栈版本即好；
  手工现场可先 `gops sec fix` 把密钥文件权限收敛到 `secrets.mode`。

## [Unreleased]

### 变更

- **`gops` / `gx` 的落点默认就是系统目录**：`GWLINKD_UPGRADER_PROGRAM` 默认 `/usr/local/bin/gops`、
  新增的 `GWLINKD_FLOW_PROGRAM` 默认 `/usr/local/bin/gx`（渲染进 `[[upgrade.component]]` 的 `binary`）。
  现场**不需要**再单独设；想回退到 `$HOME/bin` 就显式覆盖成空。
  为什么需要 `GWLINKD_FLOW_PROGRAM`：裸名 `gx` 在 `$HOME/bin` 有旧副本时会**先命中旧的**，
  升级永远碰不到 `/usr/local/bin`。
- `agent_uplink_metrics_frame` 的 OML 透传主机身份 label：`host_name` / `host_ip` / `os` /
  `arch` / `kernel`（agentd `system_host_info`）。同属一帧的扁平 `metric_*` 与嵌套 `metric` 都写，
  读不到就不写 —— 不补空串。
- `dev/tests/agent-uplink-metric-labels.test.sh` 的契约表与满字段帧同步到新字段：漏搬任一维
  都会变红。

## [0.8.35-alpha] - 2026-11-04

### 变更（指标帧 WPL 缩到最小）

- `agent_uplink_metrics_frame` 的 WPL 现在只声明两个数组：

  ```wpl
  symbol(METRICS:),
  json(
      array@values,
      array@timestamps,
  )
  ```

- `json(...)` 是**原生反序列化**：标量与嵌套字段（`metric/*`）自动就位，OML 用
  `read(metric/xxx)` 按路径取，不必在 WPL 里再列一遍；只有 `values` / `timestamps`
  这类数组不会被自动绑定，必须显式声明。
- 收益：**新增一个 label 只改 OML 一处**，不再有「WPL 与 OML 各维护一份字段集」的漂移面
  （`mount`→`mountpoint` 那次静默丢失就是两处不同步造成的）。
- 行为不变，实测覆盖：满字段帧 24 个 `metric` 键、扁平/嵌套取值一致、`values`/`timestamps`
  数组、信封 `seq`、`tenant_id` 绑定。

## [0.8.34-alpha] - 2026-11-04

### 变更（agent-metrics 恢复本地 JSONL，带轮转）

- `agent-metrics` 分组恢复 `file_json_sink` → `agent-metrics.jsonl`，与上游 `wp-infra-*` 一致。
  **定位是排查窗口**：VM 里只有已规范化并成功导入的点，原始帧（被丢弃的、导入失败的、
  选择层没生效的）只在本地留底。
- 带轮转：`max_size = "100MB"` / `max_rolls = 2` / `roll_compress = "gzip"` → 占用上限
  ≈ 300MB；`sync = true` 让 `tail -f` 能立刻看到当前批。
- 0.8.30 删它的理由是「无限增长」（当时没有轮转）；0.8.33 把轮转三键加进连接器白名单后，
  这个理由不成立，所以改回「开着 + 有界」。

### 测试

- `dev/tests/data-plane-config.test.sh`：原来的「agent-metrics 不得有 file sink」改为
  「两个 sink 都在位，且文件 sink 必须带 `max_size` / `max_rolls` / `roll_compress`」——
  开了却不带轮转才是真正要拦的。

### 升级注意

- 每台机器最多多占约 300MB（三个环境的 `data/out_dat/agent-metrics.jsonl*`）。
- 不想要这块磁盘：删掉该分组里的 `json` sink 即可（VM 那条不受影响）。

## [0.8.33-alpha] - 2026-11-04

### 修复（数据面连接器白名单落后上游）

- `06-file_json_sink` / `09-file_proto_text_sink` / `10-file_raw_sink` 的 `allow_override`
  补上 `max_size` / `max_rolls` / `roll_compress`（与上游 `wp-infra-*` 对齐）。
- 症状：sink 里写了这三个键，报错不是「忽略该键」，而是
  `配置错误 / detail: load sink route confs`，**exit 300、整个 wparse 起不来**，所有 sink 一起失效。
- 原因：`allow_override` 是白名单，白名单外的键会让**整份 sink 配置**被拒。上游三份
  （alpha / beta / stable）早已放开，本栈种子没跟上 —— 于是「照着上游抄一份配置」必然撞墙，
  而报错信息里完全看不出是白名单的问题。
- 实测（wparse 0.35.3）：放开后装载通过；`max_size = "4KB"` 确实产生 `.1.gz` 归档。

### 升级注意

- 之前被这三个键挡住的现场配置，升级后可直接使用，不必再手工注释掉文件 sink。
- 只改连接器白名单，默认部署的 sink 行为不变。

## [0.8.32-alpha] - 2026-11-04

### 清理（指标帧 WPL/OML）

- **指标帧 WPL 去掉全部 `:metric_xxx` 重命名**（`sys/data-plane/models/wpl/agent_uplink/parse.wpl`）：
  `json()` 在没有 `:alias` 时按路径绑定，嵌套字段本来就能用 `read(metric/xxx)` 直接取，
  那 26 个别名只是为「扁平字段」起的名字。
- 配套把 OML 的读取改成路径形式（`read(metric/disk_role)` / `read(values)`）。
- **行为不变**：输出字段与改名之前逐字一致（扁平 `metric_*` 与嵌套 `metric` 两套都保留）；
  契约测试的「满字段帧 24 键逐键相等 + 扁平/嵌套一致」仍然全绿。

### 升级注意

- 纯模型内部重构，升级后行为无差异；先 `gops sys localize` 再 `gops run start`。

## [0.8.31-alpha] - 2026-11-04

### 组件跟版（前端 0.31.1）

- `WEB_TAG` → `v0.31.1-alpha`：五个主机页（主机指标 / 采集工作 / 用途 / 指标标签 / 一次性调查）
  改用共用页头 —— 返回 → 主机名 → 身份行 → tab 条 → 导语，页面专属事实与说明文字下移到 tab 之下，
  **切 tab 时页头与 tab 不再跳动**。网关状态页的实时读数从一条「·」长句改成逐项指标卡。
- `GATEWAY_TAG` / `WPARSE_TAG` / `VM_TAG` / `KNOWLEDGE_PATH` 不变。

### 测试（指标链路）

- 指标帧契约新增两条断言：
  - 扁平 `metric_<k>` 与嵌套 `metric.<k>` 必须**同集同值**（中心侧读扁平、VM 读嵌套，
    只改一边就是一半消费者静默失联）；
  - `agent-metrics` 分组不得出现 `file_json_sink` / `agent-metrics.jsonl`，且必须仍有
    `vm_metrics_sink`（自观测的唯一写入者）—— 上一版去掉 JSONL 兜底后的回归防线。

### 升级注意

- 升级后先 `gops sys localize`，再 `gops run start`；浏览器可能需强刷以拿到新前端资源。

## [0.8.30-alpha] - 2026-11-04

### 变更（指标链路收口）

- **数据面不再落 `agent-metrics.jsonl`**：`agent-metrics` 分组里去掉了 `file_json_sink` 兜底。
  这个文件全仓无消费者（网关读 VM，不读它），15s 一批、从不清理，机器跑久只是白占磁盘。
  分组本身保留（`vm_metrics_sink` 仍是唯一写入者）；需要看原始帧时临时把 sink 加回来即可。
- **指标帧契约新增「满字段帧」逐键断言**（`dev/tests/agent-uplink-metric-labels.test.sh`）：
  一帧填满 agentd 能发的全部 `metric.*` 字段，断言输出 `metric` 的键集合与输入**逐键相等** —
  少一个（WPL/OML 没搬）或多一个（OML 凭空造）都直接失败。这是 `mount`→`mountpoint`
  那类静默丢维度的唯一结构性防线。
- 组件 tag 不变（`GATEWAY_TAG` / `WEB_TAG` / `WPARSE_TAG` / `VM_TAG` / `KNOWLEDGE_PATH`）。

### 修复（测试门禁）

- `dev/tests/data-plane-config.test.sh` 里 `agent_ivsrep` 的落点断言已过期（自调查报告改落
  `out_dat` 起就恒失败），改为断言**不覆写 `base`** 且文件名是 `agent-ivsrep.jsonl`——
  与网关 `report_dir` 缺省值重新对齐。

### 升级注意

- 升级后 `data/out_dat/agent-metrics.jsonl` 不再增长；已存在的历史文件可手动删除。
- 升级后先 `gops sys localize`，再 `gops run start`。

## [0.8.29-alpha] - 2026-11-03

### 组件跟版（前端 0.31.0）

- `WEB_TAG` → `v0.31.0-alpha`：指标标签页新增「**重新下发**」（配套网关 0.39 的刷新接口）；
  知识库页头新增「更新知识库」入口（出厂初始内容 / 空载时还有引导条）；
  Agent 五页（主机指标 / 采集工作 / 用途 / 指标标签 / 一次性调查）共用一条 tab 导航。
- `GATEWAY_TAG` / `WPARSE_TAG` / `VM_TAG` / `KNOWLEDGE_PATH` 不变。

### 升级注意

- 「重新下发」需要网关 ≥ `0.39.0-alpha`（本栈上一版已跟到，无需额外操作）。
- 升级后先 `gops sys localize`，再 `gops run start`（浏览器可能需强刷以拿到新前端资源）。

## [0.8.28-alpha] - 2026-11-03

### 组件跟版（网关 0.39.0）

- `GATEWAY_TAG` → `v0.39.0-alpha`：管理面新增**手工刷新入口**（`POST …/agents/{id}/refresh`，
  `what` 与 CLI `refresh --only` 同一套词）；修复 Agent 总览的资源趋势（读侧改回规范指标名）。
- 网关不再把 agent 自身指标写进这台 VM：自观测时序**只由数据面写入**，不会再出现两条同义序列
  （`count`/`sum` 类查询双计）。`WEB_TAG` / `WPARSE_TAG` / `VM_TAG` / `KNOWLEDGE_PATH` 不变。

### 升级注意

- 自观测历史依赖 agentd 的指标帧：**`agentd < 0.20` 的机器没有自观测趋势**（即时值仍在）。
- 管理面的「重新下发」按钮要等前端下一版（`WEB_TAG` 目前仍是指 `v0.30.0-alpha`）。
- 升级后先 `gops sys localize`，再 `gops run start`。

## [0.8.27-alpha] - 2026-11-03

### 组件跟版 + 指标序列 label 补全

- `GATEWAY_TAG` → `v0.38.3-alpha`、`WEB_TAG` → `v0.30.0-alpha`（管理面「手工刷新」入口、`app` / `role` 推断等）。
- 指标帧透传 agentd 的**全部序列 label**：`instance` / `disk_role` / `mountpoint` / `fstype` /
  `device` / `cpu` / `mode` / `state` / `target_kind` / `outcome`。
  此前只搬 `mount`（真机帧上**从未命中**）与 `fstype`，挂载点与实例维度一直缺失。
- 新增**选择类 label**（`env` / `cluster` / `app` / `role` / `shard` / `tier` / `region` / `zone`）：
  网关下发的值现在会贴到该机器的**每条**指标序列上，可直接按环境 / 集群 / 应用聚合。

### 升级注意

- **挂载点 label 由 `mount` 改名为 `mountpoint`**（与 `wist-agentd` 规范 `metrics-data-spec.md` §3 一致）。
  旧名此前在真机帧上从未匹配成功，已有序列不受影响；如有自建看板写过 `mount`，请改成 `mountpoint`。
- 选择类 label 的值变化会**断开序列**（规范 §3.4 / §9）：改 `env` / `cluster` / `app` 会让该机器历史分段。
- 升级后先 `gops sys localize` 让新 tag 落进 `.env`，再 `gops run start`。

## [0.8.26-alpha] - 2026-11-03

### 修复（容器时区：wparse 日志慢 8 小时）

- **四个容器统一到宿主时区**：`wparse` / `gateway` / `web` 此前**既没有 `TZ` 也没有时区数据**，
  镜像默认 UTC → 日志时间比 UTC+8 的宿主慢 8 小时（`victoria-metrics` 虽然设了
  `TZ=${TZ}`，但镜像不带 tzdata 时同样会静默回落 UTC）。
- 做法：新增 `scripts/init-timezone.sh`（localize 阶段，早于 `gops sys perms --apply`），
  把宿主当前时区的 zone 文件复制到 `configs/runtime/tz/localtime`；容器以
  **`TZ=:/etc/tz-runtime/localtime`** 读取，compose 只读挂 `${TZ_RUNTIME_DIR}`。
- 为什么**不**直接挂宿主 `/etc/localtime`（issue 里的建议）：
  1. `gops sys perms` 从 compose 派生宿主机属主/权限，只读**文件**挂载会被改成 `0640` ——
     等于让一次部署去掉宿主系统文件的 other 读权限；它们还是「系统根之外」的 bind source，
     需要额外进 `perms.allow_external`。
  2. 只设 `TZ=<zone 名>` 要求**镜像自带 tzdata**；wparse / web 是上游镜像，无法假设，
     而「TZ 有名、镜像没 zoneinfo」时 glibc 正是回落 UTC（本次 bug 的形态）。
  复制进栈内 + `TZ=:<file>` 同时绕开这两点：不碰宿主系统文件，也不依赖镜像内容。
- 新增变量 `TZ_RUNTIME_DIR`（默认 `./configs/runtime/tz`，已被 `/configs/` 的 gitignore 覆盖）。

## [0.8.25-alpha] - 2026-11-03

### 组件跟版（主机指标对齐规范 v1）

- `GATEWAY_TAG` → `v0.36.0`：网关的主机/进程指标改用规范名，旧的 `system.memory.total`、
  `system.disk.usage`、`process.memory.rss_kb` 这类点分旧名不再使用。`WEB_TAG`、`WPARSE_TAG`、
  `VM_TAG`、`KNOWLEDGE_PATH` 均不变。

### 升级注意

- **宿主 agentd 需 ≥ 0.21.1-alpha**：新版 agentd 只上送规范名，未升级的 agent 仍会上送旧名，
  网关的新指标页会看不到它们的数据；网关与 agentd 应在同一个升级窗口内完成。
- agentd 0.21.1-alpha 起 Linux 制品恢复发布（0.20.x 与 0.21.0 因构建失败没有产出可用的 Linux 包）。
- 站点升级：先 `gops sys localize` 让新的 `GATEWAY_TAG` 落进 `.env`，再 `gops run start`。

## [0.8.24-alpha] - 2026-11-01

### 组件跟版 + 初始知识库 0.8.1（流量检测落点固定）

- `KNOWLEDGE_PATH` → `v0.8.1/wist-knowledge-0.8.1.tar.gz`（`catalog_version` 16 → 17）：
  Suricata 是**自定义安装**，`linux-suricata-eve` 的来源与事实门统一为
  `/opt/suricata/logs/eve.json`（不是发行版默认的 `/var/log/suricata`）。
- `GATEWAY_TAG` → `v0.34.4-alpha`：网关侧把「事实门与采集来源必须是同一路径」钉进用例。
- `WEB_TAG` / `WPARSE_TAG` / `VM_TAG` 不变；`INVESTIGATION_REPORT_DIR` 仍是 `data/out_dat`。

### 升级注意

- **已授权过流量检测的站点不会自动改路径**：`standing_work` 锁在展开时的 `catalog_version` 上，
  升级后要在管理面**激活 0.8.1 知识包**并重新授权，工作才会按新路径派发。
- 宿主上的 agentd 需 **≥ 0.18.7**（落点文档与采集用例同步）；采集逻辑本身自 0.18.5 起就只认网关派活。
- Suricata 侧必须把 `eve-log.filename` 指到 `/opt/suricata/logs/eve.json`，并按部署契约配
  logrotate（`delaycompress`，**不要** `copytruncate`）与目录权限（`0640` / root）。
- 站点 `.env` 是 `localize` 生成的现场态：升级后先 `gops sys localize` 让 tag 跟上，
  再 `gops run start`。

## [0.8.23-alpha] - 2026-11-01

### 组件跟版（命令「正在跑」与「还没被取走」分开）

- `GATEWAY_TAG` → `v0.34.3-alpha`、`WEB_TAG` → `v0.29.1-alpha`。
  调查页不再把整段扫描显示成「等待认领（≤3s）」：agent 取走命令后会先回一条阶段回报，
  网关记下认领时刻，页面改显示「调查中」，报告行提示「结果要等扫描结束」。
  一次 `disk` 调查默认要扫两分钟，以前的文案会让人以为命令丢了。
- 本版前端同时包含调查授权页的收口（只保留「按调查面」一个入口）。
- `WPARSE_TAG` / `VM_TAG` 不变；`INVESTIGATION_REPORT_DIR` 仍是 `data/out_dat`。

### 升级注意

- **本版不含 agentd**。要让页面真的出现「调查中」，宿主上的 agentd 需另升到 **0.18.4**；
  顺序是**先升网关、再升 agentd**（旧网关会把阶段回报当成终态，命令被提前收口）。
- 站点 `.env` 是 `localize` 生成的现场态：升级后先 `gops sys localize` 让 tag 跟上，
  再 `gops run start`；只改发布包不 localize 的话，容器还跑旧 tag。

## [0.8.22-alpha] - 2026-11-01

### 组件跟版（网关 0.34.2：`out_dat` 里有空文件也照样能读到调查）

- `GATEWAY_TAG` → `v0.34.2-alpha`。在 0.34.1 的「报告文件优先排序」之上，修掉了：
  `out_dat` 里只要有一个 0 字节的 JSON（wparse 启动时建的 `ignore.json` / `error.json` 占位），
  读取端就会把它当成「预算用完」并**提前结束扫描** —— 排在它后面的 `agent-ivsrep.jsonl`
  一份都读不到，页面永远「报告目录里还没有这台主机的报告」。
- `WEB_TAG` / `WPARSE_TAG` / `VM_TAG` 不变；`INVESTIGATION_REPORT_DIR` 仍是 `data/out_dat`。

### 升级注意

- 站点 `.env` 是 `localize` 生成的现场态：升级后先 `gops sys localize` 让 `GATEWAY_TAG` 跟上，
  再 `gops run start`；只改发布包不 localize 的话，容器还跑旧 tag。

## [0.8.21-alpha] - 2026-11-01

### 变更（调查报告改落 `out_dat`，不再单独目录）

- `INVESTIGATION_REPORT_DIR` 默认值 `data/ivsrep` → **`data/out_dat`**：数据面
  `agent_ivsrep` sink 不再写 `base`（wp-infra-alpha 1.3.0），报告与 raw / parsed / ignore
  等输出同目录；网关 `[investigations] report_dir` 由同一个变量渲染。
- `out_dat` 是混放目录：网关读取端改为「报告文件优先」排序（组件 `GATEWAY_TAG` →
  `v0.34.1-alpha`）。否则 `agent-ivsrep.jsonl` 会在 32 文件 / 8 MiB 预算下被日志 JSON
  挤掉，调查页永远「报告未到」。
- 离线部署的种子 `sys/data-plane/.../agent_ivsrep.toml` 同步去掉 `base`；回归测试
  `dev/tests/agent-uplink-ivsrep.test.sh` 改按 `out_dat` 断言。

### 组件跟版

- `GATEWAY_TAG` → `v0.34.1-alpha`（报告优先级修复）。
- `WEB_TAG` 保持 `v0.28.0-alpha`；配套 wp-infra-alpha `v1.3.0-alpha`（落点变更）。

### 升级注意

- 升级后报告从 `<data>/out_dat/agent-ivsrep.jsonl` 读；旧目录 `data/ivsrep/` 里的历史报告
  不再显示（文件不会删，需要就手工并进 `out_dat`）。
- wp-infra 与网关要**一起升**：只升一边时引擎照常出数、调查页空。

## [0.8.20-alpha] - 2026-11-01

### 新增（调查报告目录变成栈变量）

- 新增系统变量 `INVESTIGATION_REPORT_DIR`（缺省 `data/ivsrep`，**相对 wparse 工作根**，
  即网关容器里的 `/data-plane`）。`scripts/init-gateway.sh` 把它写进
  `wist-gateway.value.json`，模板渲染成网关的 `[investigations] report_dir`。
- 缺省值与旧行为完全一致（`<work_dir>/data/ivsrep`），旧部署不需要改配置；
  要指向别处就在 `values/value.yml` 覆盖后 `gops sys localize`。
- **两侧必须同时改**：数据面 sink 的 file `base` 决定写哪里，网关 `report_dir` 决定读哪里。
  在线部署（`[project_remote]` 拉 wp-infra）时以 **wp-infra 的 `agent_ivsrep.toml`** 为准；
  离线部署还要同步改 `sys/data-plane/topology/sinks/business.d/agent_ivsrep.toml`。
  这一点已写进 `vars.yml` 的变量注释与 README，避免“只改一边、调查页永远没报告”。

### 组件跟版

- `GATEWAY_TAG` → `v0.34.0-alpha`：调查授权**默认全关**（与采集面一致）、`[investigations] report_dir` 可配。
- `WEB_TAG` → `v0.28.0-alpha`：调查授权页可开启/取消（按差量保存）、调查页补「未授权任何面」原因。

### 升级注意

- 升级后**没有授权行的机器将无法发起调查**（403 `investigation_not_granted`）：
  在「授权 → 调查授权」里勾选保存后才下发。这是刻意的安全默认。
- 本版栈第一次渲染 `[investigations] report_dir`；旧网关会忽略该键（并且不能识别默认全关），
  所以**网关镜像与栈包要一起升**。

## [0.8.19-alpha] - 2026-11-01

### 变更（ignore sink 改用通配引用）

- `business.d/ignore.toml`：`oml = ["kernel_system_host/ignore"]` → **`oml = ["*/ignore"]`**。
  ignore 是「按规则名后缀收”的一类，不该钉死目录前缀：wp-rules 已把主机审计从 `host/*`
  改名成 `kernel_system_host/*` 一次，以后再加新目录也不用再改 sink。实测通配不会抢记录：
  精确组（metrics / facts / dsnap / ivsrep）与兑底组 `["*"]` 的分配与改前完全一致。
- 新增门禁 `dev/tests/sink-oml-refs.test.sh`：sink 引用的每个 OML 名必须**真实存在**（或被通配命中）。

### 更正（0.8.18 的说法有误）

- 0.8.18 里写「引用不存在的 OML 名 → 整份 sink 路由装载失败」是**错的**。实测（wparse 0.35.2）：
  悬空引用**照样装载成功、进程正常出数**，只是那个分组**永远收不到记录**，记录静默改投兑底 sink
  `gateway-logs`。比报错更难查，所以这次直接加门禁拦住（没依错就报的想法）。

### 上游建议（wp-infra）

- `wp-infra` 1.2.0（含 alpha）的 `business.d/ignore.toml` 仍是 `oml = ["host/ignore"]`。
  修的时候建议也用 `*/ignore` 而不是钉死 `kernel_system_host/ignore` —— 同一条改名疼一次就够了。

### 升级注意

- 改的是 `topology/`，工作根 `cp --update=none` 不会覆盖旧文件。只改这一个 sink 时可直接覆盖：
  `cp sys/data-plane/topology/sinks/business.d/ignore.toml data-plane-run/work/topology/sinks/business.d/`
  再重启 wparse（或直接 `rm -rf data-plane-run/work/topology && gops run stop && gops run start`）。

## [0.8.18-alpha] - 2026-11-01

### 变更（数据面种子对齐 wp-rules 1.1.0）

- `sys/data-plane/models/{wpl,oml}` 整份换成 **wp-rules 1.1.0**（逐字节相同），并新增
  `models/version.txt = 1.1.0` —— 种子来历从此可追溯。之前那份是**手工合并的分叉副本**
  （拿它逐文件比对 wp-rules 任何 tag 都对不上），只吃种子的站点与拉远端规则的站点解析结果不一致。
- **主机审计规则改名 + 补全**：`oml/host/*`（11 条）→ `oml/kernel_system_host/*`（**16 条**），
  新增 `audit_bpf` / `audit_bprm_fcaps` / `audit_netfilter_cfg` / `audit_sockaddr` /
  `audit_user_cmd` / `audit_anom_promiscuous`；`kernel_system/kernel_system_host_kernel` 同时到位。
- WPL 随上游变化：容器 / 内核 / 登录等去掉 `copy_event_parse(raw_log/raw_log)`、
  `chars@ts` → `time@ts`（wp-rules 1.0.25 / 1.0.26「补全主机日志规则 / 容器日志修复」的结论）。
- `sinks/business.d/ignore.toml` 的 OML 名跟着改：`host/ignore` → `kernel_system_host/ignore`
  （不改就是悬空引用，整份 sink 路由装载失败）。

### 已知（上游同源问题，需在 wp-infra 修）

- `wp-infra` 1.2.0（含 alpha 渠道）的 `business.d/ignore.toml` 仍写 `oml = ["host/ignore"]`，
  与 wp-rules 1.1.0 的改名不一致 —— 用上游那份就会在 1.1.0 规则上留悬空引用。本栈种子已改，
  上游待修（同一条改动，别两边各写一份）。

### 升级注意

- 工作根 `cp --update=none` **只补缺失不覆盖**，这一步**必须手工收尾**：旧的 `models/oml/host/`
  会与新的 `kernel_system_host/` 并存（同一批规则两个名字），要整份重灌：
  `rm -rf data-plane-run/work/models && gops run stop && gops run start`
  （`data/` 与 `.run/` 不受影响；接了 `[project_remote]` 的站点启动时会被远端整份替换）。

## [0.8.17-alpha] - 2026-11-01

### 修复（指标序列带租户标签）

- `agent_uplink_metrics_frame` 的 `metric` 对象补上 `tenant_id = read(tenant_id)`，与
  `wp-rules` 1.1.0 同口径：VictoriaMetrics 只把 `metric` 对象里的键当标签，扁平 `metric_*`
  字段里的租户进不了序列 —— 按租户查指标时这些序列一直是「没有租户」。
- 取值来自**全局 tag**（gwlinkd 写进工作根 `.env` 的 `WP_GLOBAL_TAGS=tenant_id=...`），
  **不是**模型常量；未绑定租户时该键**整条不写**（实测：空串会给 VM 造出 `tenant_id=""`
  的序列，比没有更糟），绑定后 `metric.tenant_id` 就是该客户 ID。
- 门禁 `dev/tests/agent-uplink-metric-labels.test.sh` 扩到 6 项：新增「未绑定不写 tenant_id」与
  「绑定后 tenant_id 来自 WP_GLOBAL_TAGS」—— 两种状态在同一条用例里各跑一次 batch。

### 升级注意

- 与 0.8.16 同一条限制：数据面工作根 `cp -an` 只补缺失不覆盖，已部署站点升级后旧 OML 仍在
  （接了 `[project_remote]` 的会被远端整份 `models/` 替换）。要立刻生效：
  `rm -rf data-plane-run/work/models/oml && gops run stop && gops run start`。
- 仅多一个 VM 标签；文件 sink 形状、报告落盘路径、授权模型均无变化。

## [0.8.16-alpha] - 2026-11-01

### 修复（数据面：记录被钉死成某个租户）

- 栈种子的 **29 份 OML** 里删掉手写的站点常量 `tenant_id = chars(<19 位租户>)`。
  它把**每条**记录（fact / metric / dsnap / IVSREP / 登录 / 审计 …）的身份都钉成那个租户，
  现场换绑客户后数据里仍是旧身份（实测历史 `agent-metrics.jsonl` 里就有 8.6 万条错记录）。
- 租户来源统一收敛到 **sink 标签**：`topology/sinks/defaults.toml` 的
  `tenant_id:${WIST_TENANT_ID:unbound}`（gwlinkd 写 `WIST_TENANT_ID`）。
- 新增门禁 `dev/tests/models-no-site-constants.test.sh`：模型里再出现 `tenant_id = chars(<数字>)`
  （或任何 8 位以上纯数字常量）即红；并断言 `defaults.toml` 仍注入 `tenant_id` 标签 ——
  删掉模型里那份之后，标签是唯一来源，丢了就等于所有记录都没有租户。
- 数据面规则形状、报告落盘路径、授权模型均无变化（只少一个字段）。

### 升级注意（重要）

- 数据面工作根是**只补缺失、不覆盖**（容器 entrypoint 与 `dev/svc.sh` 都是 `cp -an`），
  所以**已部署站点升级后旧 OML 仍在**。两种收尾：
  * 站点接了 `[project_remote]`（从 Center Git Proxy 拉 `wp-rules`）：下次启动整份 `models/`
    会被远端替换，自动干净；
  * 没接远端：删掉工作根里的旧副本再重启，例如
    `rm -rf data-plane-run/work/models/oml && gops run stop && gops run start`
    （种子会在启动时重新灌入；`data/` 与 `.run/` 不受影响）。
- 历史已写出的记录仍带旧常量，属**既有数据**，不随本版回改；要清就按站点自己的留存策略处理。

## [0.8.15-alpha] - 2026-10-31

### 变更（发布火车：网关 0.33 —— 机队上中心）

- `GATEWAY_TAG` → **`v0.33.0-alpha`**：新增环回「Agent 明细」面
  `GET /api/v1/gateway/agents`（仅本机调用，供宿主侧 gwlinkd 拉取后 mTLS 转报中心），
  机队投影带 `node_id` / `hostname` / `ip_addresses`。
- **需要一起升级的组件**（不在本包内）：
  * `wist-gwlinkd` ≥ **`0.19.0-alpha`**（60s 拉取并转报 `POST /api/v1/gateway/agents/status`）；
  * `wist-center` ≥ **`0.27.0-alpha`**（`agent_status` 三列，启动自动补列）；
  * `wist-center-web` ≥ **`0.23.0-alpha`**（Agent 卡片显示 hostname / IP）。
- 升级顺序：**center → 网关 → gwlinkd**。反了只是暂时看不到机队数据，不会报错。
- 数据面规则、报告落盘路径、授权模型均无变化。

## [0.8.14-alpha] - 2026-10-31

### 变更（发布火车：网关 0.32 + 前端 0.27）

- `GATEWAY_TAG` → **`v0.32.1-alpha`**：调查面词表加四题（`accounts` / `persistence` / `exposure` /
  `telemetry-health`），报告视图保留 `findings_unknown` 与 `judged`（读不到不再被抹成 0/正常）。
  * `v0.32.0-alpha` 因 GitHub `macos-14` runner 镜像 brownout **未产出制品**；`0.32.1` 内容相同、只修 CI。
- `WEB_TAG` → **`v0.27.0-alpha`**：四道新题的文案，`judged=false` 时不再渲染成“正常”而是“证据”，
  并展示 `limits` / `coverage`；调查授权改为按调查面批量授权。
- 推荐配套 agentd **≥ `0.18.2-alpha`**（以包形式单独录入）：新增 `telemetry-health`
  （“我们瞎了多久”：源静默 / spool 积压 / 输出闸门），报告头补 `boot_id` / `boot_time`。
- 数据面规则、报告落盘路径、授权模型均无变化。

## [0.8.13-alpha] - 2026-10-31

### 变更（发布火车：网关 0.31.1 + 前端 0.26）

- `GATEWAY_TAG` → **`v0.31.1-alpha`**：调查预算 `max_seconds` 夹紧 30 → **300**（与 agentd 同值）。
  0.31.0 内容完全一样，只是发布标签的 CI 当时红在 `cargo fmt --check`，这个 patch 让标签回到全绿。
- `WEB_TAG` → **`v0.26.0-alpha`**：调查授权页版式重排（主机选择区 + 「权限与能力」信息卡片），
  纯样式/版式，无逻辑改动。
- 推荐配套 agentd **≥ `0.16.0-alpha`**（以包形式单独录入）：磁盘调查按实际占用计口径、
  条目上限改时间主导（默认 120s/上限 300s）、目录 arena（内存/速度）。
- 数据面规则、报告落盘路径、授权模型均无变化。

## [0.8.12-alpha] - 2026-10-31

### 修复（磁盘调查：找到“最大的目录”）

- `GATEWAY_TAG` → **`v0.31.0-alpha`**：下发调查时 `max_seconds` 的夹紧从 30 改为 **300**
  （旧值会把 UI 传来的大预算默默夹回去，而真实机器的 `/Users` 两百万条、一分多钟才扫完）。
- 推荐配套 agentd **≥ `0.16.0-alpha`**（以包形式单独录入）：
  * 体量改按**盘上实际占用**（`st_blocks*512`，`du` 口径）—— 稀疏文件不再把报告撑爆
    （现场：一个 OrbStack 镜像逻辑 927 GiB、实际 63 GiB，而整盘才 926 GiB）；
  * 条目上限 200k → **3M**，由**时间**主导（默认 120s、上限 300s，扫完提前结束）；
  * 目录记账换成 arena（每目录 1.4 KB → ~100B），同样 200k 条从 66 MB → 28 MB、3.9s → 2.1s。
- 修完实测（`investigate disk --path /Users`，默认 120s）：`devspace` 99.7 GiB、
  `devspace/rust` 93.1 GiB 直接出现在榜首（之前完全不出现）。
- `WEB_TAG` 不变（`v0.25.0-alpha`）；数据面规则、报告落盘路径、授权模型均无变化。

## [0.8.11-alpha] - 2026-10-31

### 变更（配套 agentd `0.15.1`：`load` 题的 5 轮 review 修复）

- 推荐配套 **agentd ≥ `0.15.1-alpha`**（本包不含 agentd，以包形式单独录入）：
  `0.15.0` 的负载调查修了四个会让人得出错误结论的地方 ——
  **百分比分母改取真实经过时间**（机器越忙 `sleep` 越容易超时，用“想等多久”会把所有服务同时算高）、
  `/proc/stat` 不再把 `guest/guest_nice` 算两遍、`-pod` 不再误判成 k8s（否则下一条命令会变成 kubectl）、
  以及「有 cgroup 口径」不再被误报成「非 Linux/没权限」。
- 组件 tag 不变（`GATEWAY_TAG v0.30.0-alpha` / `WEB_TAG v0.25.0-alpha`）；
  数据面规则、报告落盘路径、授权模型都没动。

## [0.8.10-alpha] - 2026-10-31

### 变更（配套 agentd `0.15.0`：负载调查能点名「服务」）

- 本包**不含** agentd（以包形式单独录入）；本条只说明升级收益与验收口径：
  把 agentd 升到 **≥ `0.15.0-alpha`** 后，`load` 题多一节 `load.top_services`：
  按**服务**聚合 CPU/RSS（多 worker 已加总），Linux 上归属取 cgroup
  （systemd unit / docker / k8s pod），并且用 cgroup `cpu.stat` 的累计差值给出
  **不依赖进程采样**的精确值（包含窗口内起落的进程）。
- 现场意义：8 个 worker 各 12% 时，进程榜里谁都不显眼，服务合计却是 96%；
  这是“负载高但找不到是谁”的典型成因（与磁盘题“最大的文件不是根因”同构）。
- 组件 tag 不变（`GATEWAY_TAG v0.30.0-alpha` / `WEB_TAG v0.25.0-alpha`）；
  数据面规则、报告落盘路径、授权模型都没动。
- 投放提醒（本次发布踩到）：**GitHub Release 的资产先就绪，COS 镜像会晚几十秒**。
  镜像未同步时，网关拉到的是一页错误 HTML，摘要对不上 → `400 install_package_digest_mismatch`。
  遇到就等一会儿重试，或先 `curl -sI <cos url>` 确认 `Content-Length` 与本地包一致。

## [0.8.9-alpha] - 2026-10-31

### 新增（跟版：调查面 `load`「负载过高」）

- `GATEWAY_TAG` → **`v0.30.0-alpha`**、`WEB_TAG` → **`v0.25.0-alpha`**：网关词表与页面
  都认识 `load` 了（授权页勾选 / 调查页题目下拉 / 报告标题都会多一项）。
- 配套 agentd **≥ `0.14.0-alpha`**（以包形式单独录入）：新增 `investigate load`，七节证据
  （每核负载 → CPU 与每核 → 进程排行 → 内存/swap → iowait 与 D 状态 → agent 自占 → 采样口径）。
- **发布序**：agentd → 网关 → 前端。旧网关收到 `load` 会 400；旧 agentd 不报这个能力，
  页面自然不显示（不会点了没反应）。
- 数据面规则、报告落盘路径、授权模型都没动（报告仍走 `IVSREP`，按 `command_id` 关联）。

## [0.8.8-alpha] - 2026-10-31

### 修复（`import-package.sh --set` 在网关 0.29 上必然 422）

发布 0.13.1 的现场发现的真 bug：包已拷进 `packages/`，但「设为分发来源」一直
**HTTP 422 `missing field artifacts`** —— 脚本还在发旧版**平铺**请求体
`{package_url, package_sha256}`，而网关 v0.28+ 要求按平台分组：
`{artifacts:[{platform, package_url, package_sha256}]}`。
表现是「包放进去了，但 UI 上的来源永远设不上，安装命令自然发不出去」。

- 请求体改为 `{artifacts:[...]}`，并额外带 `requested_by: scripts/import-package.sh`
  （落库的 `updated_by` 能看出是谁录的）；
- **平台名从文件名推导**（`wist-agentd-v0.13.1-alpha-aarch64-apple-darwin.tar.gz` →
  `aarch64-apple-darwin`）：版本段自己带连字符，不能用「最后一个连字符切」，
  改为对已知四种 triple 做后缀匹配；识别不了就**明确失败**，不拿猜的平台去设来源；
- **`--latest` / 传目录改为每平台各取最新一份**（以前只取最新的一个文件）：
  否则另外三种架构的机器会拿到错平台的包（网关以 `platform_mismatch` 拒收）；
- 可一次给多个包；非 200 时把**网关返回正文**打出来（以前只打状态码，
  现场分不出是形状不对还是包不对）；
- 兼容 macOS 自带 bash 3.2：没有 `mapfile`，且 `set -u` 下空数组展开会报
  `unbound variable`（改用换行分隔清单 + `<<<` 读取）。

### 测试

- `dev/tests/import-package-payload.test.sh`：起一个桩服务收请求体，钉住
  「`--latest` 每平台各取一份」+「请求体是 `artifacts` 形状且平台/摘要正确」+
  「平台识别不了时明确失败」。（缺 python3 时跳过，不阻断开发机。）

### 变更（配套 agentd `0.13.1`）

- 推荐配套 **agentd ≥ `0.13.1-alpha`**（同 0.8.7 的口径；本包不含 agentd）。
- 组件 tag 与数据面规则、授权页、报告落盘路径均无变化。

## [0.8.7-alpha] - 2026-10-31

### 变更（磁盘调查：配套 agentd 提到 `0.13.1`）

- 推荐配套 **agentd ≥ `0.13.1-alpha`**（本包不含 agentd，以包形式单独录入）：
  `0.13.0` 已修「一个巨型目录吃干预算、一级目录列不全」，`0.13.1` 又补上了两个
  “目录不出现就被当成不存在”的变体：
  * **整目录读不了**（如 macOS 的 `.Spotlight-V100`）不再从「一级目录占用」里消失，
    而是占一行、值写 `—` 并标「读不了（需要 root）」；
  * **`--depth` 到顶**不再静默：`disk.scan` 会写 `depth_limited=N`，标题变成
    「扫描完成（部分目录深度到顶）」，并说明数字是下界。
- 上一版（`0.8.6`）写的「≥ 0.13.0」依然可用，但**建议直接上 0.13.1**：
  否则 macOS 上那 3 个系统目录仍然看起来像“不存在”。
- 组件 tag 与数据面规则、授权页、报告落盘路径均无变化。

## [0.8.6-alpha] - 2026-10-31

### 变更（配套 agentd `0.13.0`：磁盘调查“找得到占比最大的目录”）

- 本包**不含** agentd（以包形式单独录入）；本条只说明升级收益与验收口径：
  把 agentd 升到 **≥ `0.13.0-alpha`** 后，`disk` 题的「一级目录占用」会**总是列全**
  （以前 `/Applications` 那种十几万条的目录会把条目预算吃干，同级 `/Users` 连名字都不出现），
  没扫完的一级目录会逐行标 `没扫完，实际更大`，并给出 `--path <目录>` 的重扫命令。
- 实测（926 GiB 的 macOS）：旧版只能归因 25 GiB 且答案错位；新版默认参数归因 ~83 GiB，
  并点名 `/Users` / `/private` / `/Applications` / `/opt`；按提示单独扫 `/Users` 后
  `~/.Trash` 151.9 GiB 成为热点。
- 组件 tag 不变（`GATEWAY_TAG v0.29.0-alpha` / `WEB_TAG v0.24.0-alpha`）；数据面规则、
  授权页、报告落盘路径都没动。

## [0.8.5-alpha] - 2026-10-31

### 修复（绑定客户前先对齐权限，避免整栈停在停止态）

- `scripts/init-gwlinkd-pub.sh`：投影信任锚时按 **`gops sys perms` 的只读契约**落模式与属组
  （Linux：目录 `2750` / 文件 `0640`、属组 = 容器 gid `999`；macOS/OrbStack：`755`/`644`，不动属组）。
  以前是 `chmod 755` + `cp` 后的 umask `0644`，模式宽于契约就是 `[pending]`，
  而 `gops run start` 的 perms 前置是 **fail-fast** —— 脚本单独跑过一次，就足以让下一次
  「绑定生效」的 `stop && start` 停在停止态（2026-10-30 现场：gwlinkd 每 ~61s 补偿一次再停一次）。
- `sys/configs/gwlinkd/gwlinkd.toml.tpl`：`wparse_apply_command` 前面加 `gops sys perms --apply &&`；
  **对齐失败就不执行 stop**（宁可这次绑定没生效，也不要停业务）。macOS/OrbStack 上
  `sys perms` 是空操作，同一条命令两边通用。
- 组件 tag 不变（`GATEWAY_TAG v0.29.0-alpha` / `WEB_TAG v0.24.0-alpha`）。
- 配套 agentd：调查面需 **≥ 0.11.0**，磁盘“目录归因 + 热点路径”需 **≥ 0.12.0**（agentd 以包形式单独录入）。

## [0.8.4-alpha] - 2026-10-30

### 新增（发布态数据面配置的门禁）

- `dev/tests/data-plane-config.test.sh`：把 **`sys/data-plane/` 整份 seed**（7 个 sink 分组 +
  全部模型）拿给当前 `wparse` 装载，失败即红。之前只有 `agent-uplink-ivsrep.test.sh`，
  而它只放**一份** sink —— 任何一个 sink 参数写错，站点表现是「引擎起来了但一条数据都没有」，
  比崩溃更难查。
- 背景（已知地雷，本门禁就是为它加的）：上游 `wp-infra` HEAD 的文件 sink 加了
  `max_size` / `max_rolls` / `roll_compress`，而本栈钉的 `wparse 0.35.3-alpha` **不接受**
  这三个键（单独加任一个都会让 `load sink route confs` 整体失败；`sync` 没问题）。
  本栈的 seed 没有这三个键，所以默认部署是好的；但只要现场配了 `WPARSE_PROJECT_INFRA_REPO`
  从 Git Proxy 同步上游配置，就会踩到。

### 变更（组件跟版：web `0.24.0`）

- `WEB_TAG`：`v0.23.0-alpha` → **`v0.24.0-alpha`**（网关仍为 `v0.29.0-alpha`，本次不动）。
- 前端：授权页合并（`采集面授权` / `调查授权` 两个 tab）；报告列表新增「调查 ID」列，
  数据面报告与控制面命令用它对上。

## [0.8.3-alpha] - 2026-10-30

### 变更（调查授权可按机器改：页面勾选即时生效）

- `GATEWAY_TAG`：`v0.28.1-alpha` → **`v0.29.0-alpha`**；`WEB_TAG`：`v0.22.1-alpha` → **`v0.23.0-alpha`**。
- 授权分成两层，语义刻意不同：
  - **上界** `[investigations] allowed_topics`（网关配置，改完重启）= 这套环境允许什么；
  - **下界** 按机器存库（`PUT/DELETE …/investigations/grant`，页面勾选保存）= 这台机器开哪几面，
    **即时生效**，且只能在上界之内收窄（越界 403，不静默夹住）。
- 前端：「授权与额度」面板多了勾选编辑器 —— 继承时勾选状态就是网关默认，保存后用网关回的
  生效集刷新菜单；不可点的面分三种理由（网关没开 / 本机未授权 / agent 未上报）。
- 授权变更记 `updated_by = admin:<token 指纹>`（审计）；**只影响下发**，
  已经落盘的报告不会因为事后收权就看不到。
- 升级注意：新表 `investigation_grant` 随网关迁移自动建；旧 agentd 不需要动
  （授权闸只在网关侧）。

## [0.8.2-alpha] - 2026-10-30

### 变更（调查的入口与授权在界面上看得见）

- `GATEWAY_TAG`：`v0.28.0-alpha` → **`v0.28.1-alpha`**；`WEB_TAG`：`v0.22.0-alpha` → **`v0.22.1-alpha`**。
- 网关：调查列表回带 `quota { limit_per_hour, used_last_hour }`（页面能说「本小时已用 x/12」）；
  `init-config` 模板与**本栈的 `sys/configs/gateway/wist-gateway.toml.tpl`** 都补上了注释的
  `[investigations]` 段 —— 以前这个授权开关只存在于代码里，运维不会知道有它。
- 前端：**主机详情页新增「一次性调查」入口**（此前只能从机队列表进）；调查页新增
  **「授权与额度」面板**，只读展示生效值：允许的面 / 本小时额度（已用·上限）/ 报告保留期 /
  Agent 自报能力与是否 root。
- 授权仍然是**网关配置级**（`[investigations]`：`allowed_topics` / `max_per_agent_per_hour` /
  `report_retention_days`），改完重启网关；控制台不写配置（没有运行态改写 / 热加载这条路）。

## [0.8.1-alpha] - 2026-10-30

### 变更（初始知识包跟到 `v0.8.0`）

- `KNOWLEDGE_PATH`：`v0.7.1/wist-knowledge-0.7.1.tar.gz` →
  **`v0.8.0/wist-knowledge-0.8.0.tar.gz`**（`sys/setting/vars.yml` 改，`gops sys update` 同步
  `sys/merged_vars.yml`；COS 与 GitHub Release 两边都已就位，后者带签名 `.sig`）。
- 新知识包带**流量检测面 `TrafficInspection`**（`catalog_version` 16）：单元 `linux-suricata-eve`
  跟尾 `/var/log/suricata/eve.json`，事实门 `path_exists`（网关的路径探测白名单从目录推导）；
  新包 `linux-ids` 挂在三份 Linux 模板上，没跑 Suricata 的机器不会展开这个面。
- 包内 `compat.json` 声明 `requires.wist-gateway >= 0.28.0`（首个内置词表认识该面的版本），
  混版现场录入时会直接被拦。
- 已初始化过知识库的现场**不会**自动重拉初始包（这一步只在首次部署做）：要拿新面，
  去「知识库」页录入 `packages/` 下的新包并激活；或按兼容检查通过后手工升级。

## [0.8.0-alpha] - 2026-10-30

### 新增（一次性调查：数据面落盘 + 组件闭环）

- 数据面带上 `IVSREP` 通道：`topology/sinks/business.d/agent_ivsrep.toml`（`sync = true`，落
  `./data/ivsrep/agent-ivsrep.jsonl`）+ `models/wpl/agent_uplink/parse.wpl` 的
  `agent_uplink_ivsrep` 规则 + `models/oml/agent_uplink/agent_uplink_ivsrep/adm.oml`
  （信封四字段 + `body` 原样透传：数据面不做字段建模，新增题目不用改 WPL/OML）。
  报告按 `command_id` 去重、按**帧信封里的 `agent`** 归属，管理面最多列最近 50 份。
- 新增回归测试 `dev/tests/agent-uplink-ivsrep.test.sh`：用**上游** `wp-rules` / `wp-infra`
  覆盖进来跑 `wparse batch`，钉住信封四字段与正文 `command_id` / `report_schema` 原样保留。
- sink 刻意**不开轮转**：轮转后文件名带 `.gz` / 序号，网关只认 `.json/.jsonl/.ndjson`，
  历史报告会从视图里消失；报告一条几 KB，网关读取端已按「读尾部 + 新→旧」有界。
- 现场注意：`data/ivsrep/` 由 wparse 首次写入时创建；网关容器已只读挂载整棵 `data/`，
  所以不需要新挂载，也不需要网关收报。

### 变更（组件跟版：gateway `0.28.0` / web `0.22.0`）

- `GATEWAY_TAG`：`v0.27.0-alpha` → `v0.28.0-alpha`；`WEB_TAG`：`v0.21.0-alpha` → `v0.22.0-alpha`。
- 网关带一次性调查的完整闸门：按面授权（`[investigations] allowed_topics`，403）、
  每 agent 每小时配额（429）、报告可见保留期（只过滤不删文件），以及 G1 审计 `requested_by`。
- 前端带主机页「调查」入口：菜单可点性 = 网关允许集 ∩ agent 自报能力，非 root 标「部分答案」，
  四个错误码分开说，发起人与保留期回显。
- 升级顺序：数据面规则先落盘无害（没下发过调查就不发帧）；**网关必须早于 agentd**
  （`AgentStatusReport` 是 `deny_unknown_fields` 的，旧网关会整条拒收带新字段的上报）。

## [0.7.1-alpha] - 2026-10-29

### 变更（组件跟版：初始知识包 + 兼容声明）

- 初始知识包 `KNOWLEDGE_PATH` 从 `v0.5.5/wist-knowledge-0.5.5.tar.gz` 升到
  **`v0.7.1/wist-knowledge-0.7.1.tar.gz`**（`sys/setting/vars.yml` 改，`gops sys update`
  同步 `sys/merged_vars.yml`）。新知识包带 `compat.json`（`requires: wist-gateway >=0.26.0`），
  网关录入/激活时会按本机版本校验，不再只能靠人工对版本。
- 镜像 tag 不变（`GATEWAY_TAG v0.27.0-alpha` / `WEB_TAG v0.21.0-alpha` / `WPARSE_TAG 0.35.3-alpha`
  已在 0.7.0 跟齐）。

> 现场升级：`gops prj upgrade` 拉本栈；若 `.env` 覆盖过 `KNOWLEDGE_PATH`，覆盖值优先，需同步改掉。
> 已初始化过知识库的现场不会自动重拉初始包（这一步只在首次部署时做）。

## [0.7.0-alpha] - 2026-10-29

### 变更（组件跟版：gateway `0.27.0` / web `0.21.0`）

- `GATEWAY_TAG`：`v0.25.0-alpha` → `v0.27.0-alpha`；`WEB_TAG`：`v0.20.0-alpha` → `v0.21.0-alpha`。
- 网关带数据面输出 tail 接口与升级兼容声明；前端带兼容性展示与采集日志 tail / `grep` 过滤。

### 新增（采集日志：数据面输出目录只读挂载）

- gateway 容器新增 `${WPARSE_RUN_DATA}:/data-plane/data:ro`。网关按自己的布局
  `<work_dir>/data/out_dat` 推导输出目录，页面「采集日志」可直接跟随
  `*.log` / `*.json` / `*.jsonl` 等文本输出，不用 SSH 到宿主。
- 输出目录仍**只读**；同一宿主路径被 wparse（读写）与 gateway（只读）挂载时，
  `gops sys perms` 按“读写优先”合并，权限口径不变。
- 升级后确认 `data-plane-run/data` 已由 `scripts/init-wparse-admin.sh` 预建并完成
  `gops sys perms --apply`，否则页面会明确提示「还没有输出目录」。

### 兼容性

- 栈 `compat.json` 的 `supports.wist-gateway = ">=0.26.0"` 已覆盖 `0.27.0`，不需要改。
- 上游镜像检查：`./dev/push-images.sh --dry-run` 确认 warp-parse `0.35.3-alpha` 与
  victoria-metrics `v1.154.0` 在 TCR 已存在且 digest 一致，无需推送。

## [0.6.2-alpha] - 2026-10-29

### 变更（发版带上升级兼容声明）

- 新增栈根 `compat.json`：`requires: { "wist-center": ">=0.24.0", "wist-gwlinkd": ">=0.18.4" }`，
  `supports: { "wist-gateway": ">=0.26.0", "wist-agentd": ">=0.10.0" }`，
  `compat_mode=true` + `coexists_with`（center `>=0.22.0` / gwlinkd `>=0.18.0`）。
  中心派发栈升级时会按每台网关上报的 `version` / `gwlinkd_version` 逐台判定。
- 发布流水线校验包内有 `compat.json`（`git archive` 只收入库文件 —— 仓根这份必须提交才会进包）。

## [0.6.1-alpha] - 2026-10-28

### 变更（组件跟版：数据面引擎 WarpParse `0.34.2` → `0.35.3`）

只换数据面镜像：网关 / 前端 / 知识库 / VM 均未动，`sys/data-plane/` 的配置也**不需要改**
（种子里的 `[admin_api.auth]` 已不带 0.34.0 移除的 `mode`，也没用到新键）。

用户可见的三点：

- **文件 Sink 可以按容量滚动 + 归档压缩**（0.35.0）：`max_size`（支持 `10MB` / `1GiB` 写法，`0` = 不限）、
  `max_rolls`（默认保留 3 个）、`roll_compress`（`none|gzip|zip`）；历史文件按 `out.dat.1[.gz|.zip]`
  编号、超出的删最旧，滚动时收尾并重建压缩流（每个历史文件可独立解压，失败回落不压缩）。
  > 本栈没用这三个键；将来要用，得先把它们加进对应 connector 的 `allow_override`。
  > `protocol = "arrow"` 不支持滚动，配了直接报配置错误。
- **清掉六条依赖安全公告**：zstd 三条（0.35.2，`RUSTSEC-2026-0391/0398/0403`）、
  zip 三条（0.35.1，`RUSTSEC-2026-0367/0368/0369`，仅影响解压路径，本栈只写归档）。
- **修 `max_size = "10MB"` 报类型错误**（0.35.3）：内置 `file_*` 模板不再给 `max_size` /
  `roll_compress` 配默认值，配置合并时的类型校验不再误判字符串容量。

### 升级注意

- 只换数据面：`gops sys localize`（把 `WPARSE_TAG` 落进站点 `.env`）→ `gops run start`
  （wparse 容器会因镜像变化重建；`/data` 与 `.run` 卷不动，规则与 token 不丢）。
- **wparse 是上游镜像、没有 TCR 版本**：`ghcr.io/wp-labs/warp-parse:0.35.3-alpha` 可拉；
  内网环境先把该 tag 同步到内网仓库，再把 `WARP_SPC` / `WPARSE_IMAGE` 指过去。

## [0.6.0-alpha] - 2026-10-28

### 新增（Git Proxy 独立域名 / 双向证书备料）

- **Git Proxy 可用独立域名**：新增 `GIT_PROXY_DOMAIN`（默认空）。填了就会把它在 wparse 容器里
  映射到宿主网关，网关于是可以用 `https://wp-git.<zone>/...` 拉规则 —— 配合 Center 侧的
  `GIT_PROXY_DOMAIN` 与主机第二个 IP，改地址即可**去掉端口**（证书复用同一张叶，网关不用重入网）。
  **只填域名、不填 IP**：换 IP / 换 EIP 不需要改网关配置。
- **双向证书备料**：localize 把网关自己的客户端证书投影到
  `data-plane-run/.run/git-client.{crt,key}.host`（`0600`），启动时复制进 wparse 运行卷
  `/data/.run/git-client.{crt,key}`（属主 wparse）。当前 warp-parse 还不支持把客户端证书交给
  libgit2（wp-labs/warp-parse#371），所以**暂时没有运行时效果**；上游支持后即可把中心侧的
  `GIT_PROXY_CLIENT_CERT_VERIFY` 切到 `on`。
- **域名一致性告警**：`GIT_PROXY_DOMAIN` 与 `WPARSE_PROJECT_*_REPO` 的主机名不一致、或
  `CENTER_API_DOMAIN` 与 `CENTER_ENDPOINT` 不一致时，localize 会打印告警（典型场景：dev 的
  values 被抄到生产）。

### 变更（**破坏性**：需改现场 values）

- **`CENTER_DOMAIN` → `CENTER_API_DOMAIN`**：它只用于单机部署时在 wparse 容器里把 Center 域名
  指回宿主（`extra_hosts`），旧名看不出是哪一面（网关自己的对外域名是 `WEB_DOMAIN`）；改名后
  与 center-stack 的 `CENTER_API_*` 成对。
  - **升级必做**：把 `values/<系统名>/sys_value.yml` 里的 `CENTER_DOMAIN:` 改成
    `CENTER_API_DOMAIN:`。**gops 对 values 里的未知键不报错**（只进 `.env`），不改会被静默忽略 →
    容器内的域名映射退化成 `center.invalid`。
  - **已加守卫**：旧键仍在而新键为空时，localize 直接失败并打印改名指引。
- 升级后跑一次 `gops sys localize` + `gops run start`：`extra_hosts` 属于容器属性，
  不重建容器不会生效（只改 values 的话容器仍按旧的域名映射跑）。

## [0.5.0-alpha] - 2026-10-28

### 新增（网关只读挂载数据面工作根）

管理面「数据采集 → 配置与规则」需要看 wparse **实际在用**的 conf / topology /
connectors / models，以前只能 SSH 到宿主翻 `data-plane-run/work`。本版把同一份工作根
**只读**挂进网关：

- `sys/docker-compose.yml`：`gateway` 服务新增 `- ${WPARSE_RUN_WORK}:/data-plane:ro`；
- `sys/configs/gateway/wist-gateway.toml.tpl`：新增 `[data_plane] work_dir = "/data-plane"`。

可浏览范围由网关侧白名单收窄（只开 `conf` / `topology` / `connectors` / `models` 与
`wparse.local.toml`），`identity/`、`data/`、`.run/` 不在其中；只读挂载不改属主，
`gops sys perms` 按只读口径（文件 `0640` / 目录 `2750`）对齐即可。

### 变更（组件版本：网关 / 前端跟版）

- **`GATEWAY_TAG` → `v0.25.0-alpha`**、**`WEB_TAG` → `v0.20.0-alpha`**（成对升）：
  - 网关：新增 `GET /api/v1/admin/data-plane/files` 与 `/api/v1/admin/data-plane/file`
    （白名单目录树 + 单文件内容，未挂载回 503）；
  - 前端：`/pipeline` 拆成**吞吐** / **配置与规则** 两个 tab，后者为可展开的目录树 +
    右侧只读查看器。

### 升级注意

- **必须同升**：只升网关没有页面，只升前端「配置与规则」tab 会报 404（旧网关无此接口）。
- 升级后跑 `gops sys localize` → `gops run start`：`.env` 里的 `GATEWAY_TAG` / `WEB_TAG`
  及新挂载要重新渲染才会生效；`WPARSE_RUN_WORK` 缺省是 `./data-plane-run/work`，
  自定义过该值的站点无需改动（网关复用同一个变量）。
- 修正：`v0.4.6-alpha` 只改了 `sys/merged_vars.yml` 没改 `sys/setting/vars.yml`，导致任何一次
  `gops sys update` / `gops sys localize` 都会把 tag 回退到 `v0.23.0` / `v0.18.1`。本版两文件
  已同步（`vars.yml` → `gops sys update` → `merged_vars.yml`）。
- TCR 源需确认 `wist-gateway:v0.25.0-alpha` 与 `wist-gateway-web:v0.20.0-alpha` 已由 CI 推上去。

## [0.4.6-alpha] - 2026-10-28

### 变更（组件版本：网关 / 前端跟版）

- **`GATEWAY_TAG` → `v0.24.0-alpha`**、**`WEB_TAG` → `v0.19.0-alpha`**。两者**必须成对升**：
  - 网关：日志接入兼容当前模型（`agent`/`ts`/`log_type` 别名 + 可选 `raw`）；
    Agent 总览的 `recent_online_agents` 新增 `hostname` / `ip_addresses`。
  - 前端：最近上线 Agent 卡片主标题改 hostname、第二行 IP；知识库录入独立 tab；
    升级计划参数 3 列；主机指标机队表 / 解析规则表固定列宽。
- 旧网关缺 overview 字段时，前端回落 `agentId`（不会白屏）。

### 升级注意

- 前端 / 网关必须同升（单独升前端看不到主机名，单独升网关不报错但卡片不变）。
- 升级后跑一次 `gops sys localize` → `gops run start`；TCR 源需确认
  `wist-gateway:v0.24.0-alpha` 与 `wist-gateway-web:v0.19.0-alpha` 已由 CI 推上去。
- 网关升到本版后，才可以打开 `agent 日志 → 网关` 出站（wp-infra 的
  `business.d/parsed.toml` 仍为注释，待全网网关到位后再开）。

## [0.4.5-alpha] - 2026-10-28

### 变更（组件版本：网关）

- **`GATEWAY_TAG` → `v0.23.1-alpha`**：日志接入兼容当前模型 —— `agent_id` / `observed_at` /
  `category` 增加 `agent` / `ts` / `log_type` 别名，`raw` 改为可选（回退 `log` → 内容字段 JSON）。
  旧网关会把新模型的每条日志按 400 拒掉并落 rescue。
- **配合使用**：网关升到本版后，才可以打开 `agent 日志 → 网关` 出站
  （wp-infra 的 `business.d/parsed.toml` 当前仍为注释，待全网网关到位后再开）。

### 升级注意

- 前端 / wparse / VM 镜像不变，只换网关镜像。
- 升级后跑一次 `gops sys localize` → `gops run start`；TCR 源需确认
  `dy-sec.tencentcloudcr.com/cloud/wist-gateway:v0.23.1-alpha` 已由 CI 推上去。
- **旧种子文件不会被自动删除**（`prj upgrade`/`project_remote` 都是 overlay，只写不删）：
  升级后手动清一次**包种子**与**工作根**两处，否则重启仍会把 `demo.toml` 补回工作根；
  ```sh
  rm -f sys/data-plane/topology/sinks/business.d/{demo,macos_agent,macos_agent_metrics,agent_discovery}.toml
  rm -f data-plane-run/work/topology/sinks/business.d/{demo,macos_agent,macos_agent_metrics,agent_discovery}.toml
  ```

## [0.4.4-alpha] - 2026-10-28

### 变更（数据面种子）

- **种子跟版 `wp-rules v1.0.22`**：`models/wpl` + `models/oml` 全量对齐（Linux 主机 / 审计 / 内核 /
  登录会话 / 提权 / 服务 / 重启 / 软件变更等规则包，新增 `raw_log` 兜底）；删掉 macOS 时代的
  `mac-drafts/` 与 nginx 示例。
- **种子 sink 对齐 `wp-infra v1.1.x`**：`agent-metrics`（原 `macos-agent-metrics`，平台无关）、
  `agent-dsnap`、`parsed`、`raw`、`ignore`；`18-tcp_sink` 支持 `fmt = "json"`。
- **种子出站默认**：事实→网关、指标→VictoriaMetrics、数据面自监控→VictoriaMetrics 开启；
  日志→网关**暂关闭**（网关侧字段名 `agent_id`/`observed_at`/`category` 与当前模型的
  `agent`/`ts`/`log_type` 不兼容，开了会整批 400 并落 rescue）；中心 tcp 不内置。
- 回归脚本 `dev/tests/agent-uplink-metric-labels.test.sh` 同步新 OML 名，4/4 通过。

### 修复

- **删掉种子里的 `demo.toml` / `macos_agent.toml` / `macos_agent_metrics.toml` /
  `agent_discovery.toml`**：它们原先每次重启都会被 `cp --update=none` 补回工作根，
  `demo.toml` 的 `oml=["*"]` 会**抢走兑底分组**（`gateway.json` 停写、`demo.json` 无限增长），
  其余几个引用的 OML 在 wp-rules 里已不存在（死组）。

### 升级注意

- **已部署站点升级后仍需手动清一次工作根**（`project_remote` 与旧种子都只写不删）：
  ```sh
  rm -f data-plane-run/work/topology/sinks/business.d/{demo,macos_agent,macos_agent_metrics,agent_discovery}.toml
  ```
  同时建议清一下数据面工作根的旧产物 `out_dat/{demo.json,macos-agent-metrics.json}`。
- 若站点接了 `WPARSE_PROJECT_INFRA_REPO`，数据面配置仍以 wp-infra 为准（本包只改
  「首次启动 / 无远端」的种子）；两边现在内容一致（wp-infra v1.1.4）。
- 只换种子与 `18-tcp_sink` 配置：镜像 tag（网关 / 前端 / wparse / VM）**未变**。

## [0.4.3-alpha] - 2026-10-27

### 变更（组件版本：WarpParse）

- **`WPARSE_TAG` → `0.34.2-alpha`**（上游 patch 0.34.1 → 0.34.2）。网关 / 前端 / 知识库均不变，只换数据面引擎。
- 本次**未改** `sys/data-plane/` 的任何配置：wparse 的项目配置仍按原样挂载。

### 为什么值得升（业务身份终于能落到记录里）

0.34.2 带的是 `wp-motor v1.37.1`，正是
[wp-labs/warp-parse#370](https://github.com/wp-labs/warp-parse/issues/370) 的修复：

- **`sink_group.oml` 不再吞掉实例级全局 tag**：OML 用模型输出重建记录时，
  解析阶段盖的 `WP_GLOBAL_TAGS` 会被**在变换后补盖**回来，`oml = ["..."]` 与不配 OML 的字段集一致；
- **全局 tag 优先级最高**：与模型里写死的同名字段或 sink `tags` 同名时，最终**只保留一份**且用
  `WP_GLOBAL_TAGS` 的值（不再出现重复键）；
- OML 转换失败进 error sink 的记录也会带上全局 tag。

对网关的意义：中心绑定客户后，`<work>/.env` 里的
`WP_GLOBAL_TAGS=tenant_id=<客户ID>,wist-gw_id=<实例ID>`（gwlinkd ≥ 0.18.4 写入）
现在会真的出现在**所有**输出记录上 —— 不需要在 `topology/sinks/defaults.toml` 里配 `${VAR}` 占位
（那份会被 `project_remote` 从 wp-infra 整体覆盖），也不占 4 个 tag 的预算。

### 升级注意

- 只换数据面镜像：`gops sys localize`（把 `WPARSE_TAG` 落进站点 `.env`）→ `gops run start`。
- **TCR 镜像源还没同步**：本机 `docker push` 因凭据没有 `cloud/warp-parse` 的 push 权限而 401，
  `dy-sec.tencentcloudcr.com/cloud/warp-parse:0.34.2-alpha` **尚不存在**。用 TCR 源的站点要等镜像推上去，
  或临时把 `WARP_SPC` 指回 `ghcr.io/wp-labs`（`ghcr.io/wp-labs/warp-parse:0.34.2-alpha` 已存在）。
- 业务身份的生效仍依赖 **gwlinkd ≥ 0.18.4**（它才写 `WP_GLOBAL_TAGS`）；
  更旧的 gwlinkd 只写 `WIST_TENANT_ID`，那就需要 `topology/sinks/defaults.toml` 里有
  `${WIST_TENANT_ID}` 占位（而那份来自 wp-infra，随时可能被同步掉）。

## [0.4.2-alpha] - 2026-10-27

### 修复（macOS 开发机的采集面）

- **前端 `WEB_TAG` → `v0.18.1-alpha`**：授权页不再把“我们还没做 macOS 采集”说成
  “这台机器没有”（例如 macOS 上看 `ContainerWorkload` 会看到“还没接入”，而不是像机器缺能力）。
- 配套（站点自选，不在本包里）：知识库 `0.7.0` + agentd `0.10.1` 之后，
  **MacDev 开发机**已经能授权本地数据库（Homebrew 的 PG/MySQL/Redis/Mongo）与存储健康面；
  MacDaily 个人机不受影响。

### 升级注意

- 只换前端镜像（`gops sys localize` 把 `WEB_TAG` 落进站点 `.env` 后 `gops run start`）。
- 本包**不含** macOS 采集单元（在知识库里）也不含 agentd；两者分别升级后才有效。
- 上游镜像无变化（`WPARSE_TAG` / `VM_TAG` 未动），`./dev/push-images.sh --dry-run` 确认 0 个待推。

## [0.4.1-alpha] - 2026-10-27

### 变更（组件版本：WarpParse）

- **`WPARSE_TAG` → `0.34.1-alpha`**（上游 patch 0.34.0 → 0.34.1）。
  网关 / 前端 / 知识库均不变，只换数据面引擎。
- 本次**未改** `sys/data-plane/` 的任何配置：wparse 的项目配置仍按原样挂载。
- TCR 侧 `dy-sec.tencentcloudcr.com/cloud/warp-parse:0.34.1-alpha` 已存在且与上游 digest 一致，
  `./dev/push-images.sh --dry-run` 确认 **0 个待推**。

### 升级注意

- 升级后跑一次 `gops sys localize`（把 `WPARSE_TAG` 落进站点 `.env`）再 `gops run start`；
  只换镜像，不需要动数据面配置或重新授权采集。

## [0.4.0-alpha] - 2026-10-27

### 新增（数据库日志目录不再写死）

- **网关 `GATEWAY_TAG` → `v0.23.0-alpha`**、**前端 `WEB_TAG` → `v0.18.0-alpha`**。
- **装在非标准目录的数据库也能采到了**：日志目录由机器自己推导（进程参数 / 配置文件 /
  打开的日志文件），不再只认 `/var/log/postgresql` 这些约定位置；容器里的实例（bind mount / 命名卷）
  也能定位到宿主可见路径。多实例（如 5432 与 5433）各自一条。
- **采集预检多两种结论**：
  - 「找不到日志目录」—— 服务在、但目录未知（先配人工覆盖，或开受限搜索）；
  - 「要升级 agentd」—— 机器上的 agentd 低于知识库要求，升级后自动恢复。
  以前这两种都被归成「本机没有」，容易让人去查“是不是没装”。
- **采集面明细**新增「搜索范围」与「最低 agentd」两行，不用翻配置就知道这个面会去哪儿找。

### 升级注意

- **顺序**：网关 → 前端 → 知识库 → agentd。知识库新字段（`search_roots` /
  `min_agentd_version`）要求网关 ≥ `v0.23.0-alpha`，否则旧网关会拒载整份知识包。
- **升级 agentd 到 ≥ `v0.10.0-alpha`** 才能真正采到 `from_dir` 解析出的目录；
  旧 agentd 不会报错，只是那一面会显示「找不到日志目录」。
- 已授权的数据库采集工作锁在旧目录上：**需先 revoke 再授权**，才会按新目录展开。
- 本次未改上游镜像（`WARPSE_TAG` / `VM_TAG` 不变），`./dev/push-images.sh --dry-run` 确认 0 个待推。

## [0.3.5-alpha] - 2026-10-26

### 修复

- **旧站点升级后 wparse 仍可能起不来（admin mode 的另一半）**：0.3.2 只让你覆盖工作根的
  `conf/wparse.toml`，但 `mode = "bearer_token"` 还可能留在工作根的 **`wparse.local.toml`** ——
  容器入口是 `cp --update=none`，工作根里已存在的旧文件**永远不会被覆盖**。wparse 0.34 起
  该字段已从 schema 删除，于是配置加载失败（日志 `exit code: 300`，容器退出码被截成
  **44**），表现是「wparse 无限重启、诊断只看到 `exit_code=44`」。
  - `gops sys localize` 现在会**自动迁移**：`wparse.local.toml` 只摘掉 `[admin_api.auth]` 里的
    `mode` 行（保留站点改过的端口 / TLS）；`conf/wparse.toml` 若仍是旧模板则用种子覆盖（先备份）。
  - 体检 `wparse.conf_legacy_admin_api` 也会检查 `wparse.local.toml`，不再只盯 `conf/`。

### 变更（组件版本：采集预检）

- **网关 `GATEWAY_TAG` → `v0.22.0-alpha`**、**前端 `WEB_TAG` → `v0.17.0-alpha`**。
- 采集授权页多了一个「预检」：选好采集面后点一下，几秒内每台机器自己探一次并回传，
  行上直接显示「可授权 / 本机没有 / 还没探 / 探不了 / 策展未就绪」和一句原因
  （如「这台机器没有 `/var/log/containers`」）。**不需要再登录客户主机去 `ls`**。
- 授权被 409 拒的机器会自动开始探测，原因自动出现在行上 —— 从「授权失败」到「知道为什么」
  不用再点第二次。
- 需要配套的 **agentd ≥ 0.9.13** 才能拿到「探不了（权限）」这一层证据；旧 agentd 会用整轮重采
  退化成「事实摘要」结论，依然能用（只是分不清「没权限」与「确实没有」）。

## [0.3.4-alpha] - 2026-10-26

### 修复

- **前端跟版 `v0.16.2-alpha`**：「重采事实」失败时不再只写「失败」—— 每台主机**同行给出原因**
  （事实摘要上送失败 / 本机输出不是 tcp / 探针失败明细 …），发起失败也直接显示接口错误正文。
  以前原因只藏在鼠标悬浮提示里，触屏/截图都看不到。

## [0.3.3-alpha] - 2026-10-26

### 新增

- **`dev/sync-to-tcr.sh`**：只同步单个镜像到 TCR（`<src> [<dest>]` / `-n` 只查 / `-f 清单`）。
  走 skopeo 的 manifest 级复制：**恒定保留多架构**，digest 与源一致并回读校验。
  与 `push-images.sh` 的分工写进 `dev/README.md`：批量用前者，补单个 tag 用后者。

### 修复

- **`sync-to-tcr.sh` 三类现场问题**：
  - skopeo 老版本没有 `--retry-delay`（会直接 `unknown flag` 退出）—— 改为按 `skopeo copy --help` 实际
    支持情况拼参数；
  - 带端口的目标主机（`host:5000/repo`）被误当成 tag 切掉 —— 先切 `@digest`、再只把**末段**里的 `:`
    当 tag；
  - 源不可读时 `sha256sum` 会把空输入算成一个“合法”哈希，使「源不可读 / 目标不存在」的判定全部
    变成「已一致、跳过」—— 改为读不到即非零返回。
- **`gwlinkd.toml.tpl` 注释**：`wparse_apply_command` 留空 = 用 gwlinkd 缺省（≥ 0.18）；是否生效由
  指令规则决定（`bind-tenant` 一定生效），这条只决定「怎么做」。

## [0.3.2-alpha] - 2026-10-26

### 新增

- **体检新增 `wparse.conf_legacy_admin_api`**（`gx run diagnose` 与 `gops sys localize` 的
  `--gate` 都会跑）：发现工作根的 `conf/wparse.toml` 还是改版前的模板（里面带 `[admin_api]`）时
  给出 WARN 和现成的修复命令。以前这个故障只能靠人看容器日志才看得出来。

### 升级注意（旧站点必读）

- **旧站点升级后 wparse 可能起不来**：容器无限重启，日志只有一句
  `load /data/conf/wparse.toml failed`（`exit 300`）。原因是工作根里那份 `conf/wparse.toml`
  是容器启动时 `cp --update=none` 留下的旧模板，里面带 `[admin_api.auth] mode = "bearer_token"`，
  而 wparse 0.34 起不再接受 `mode`。
- 处置：先备份，再用种子覆盖 ——
  `cp sys/data-plane/conf/wparse.toml data-plane-run/work/conf/wparse.toml`。
  管理面配置（19090 / TLS / token 路径）只在工作根的 `wparse.local.toml` 里维护。

## [0.3.1-alpha] - 2026-10-26

### 修复

- **前端跟版 `v0.16.1-alpha`**：「采集授权」页的「重采事实」入口以前只在选中采集面之后才出现，
  没选面时看上去像没有这个功能；现在固定在授权区顶部，未选面时也能对当前筛选的主机发起重采。

## [0.3.0-alpha] - 2026-10-26

### 变更（网关 / 前端跟版）

- **网关跟版 `v0.21.0-alpha`**：新增「原文快照上送」的控制面设置 —— 周期与开关由管理面按
  机器下发（单机覆盖 > 全局），不再逐台改 agentd 的配置文件；新增一次性命令通道，
  管理面可以「立即重采事实」。升级时自动执行数据库迁移（快照设置 / 命令台账），无需手工操作。
- **前端跟版 `v0.16.0-alpha`**：新增「采集授权」页（从采集面出发批量授权）；
  「Gateway 信息」新增「原文快照上送」卡（全局 + 单机覆盖，并标出「配置要求 vs 实际生效」）；
  「采集授权」页授权区上方新增「重采事实」（授权前先让主机重采并重报事实）。

### 升级注意

- **先升网关，再升 agentd**：agentd `0.9.12-alpha` 起会在状态上报里带 `command_acks`，
  而旧网关的 `AgentStatusReport` 是 `deny_unknown_fields`，会整份拒收（表现为新机器状态上报 400）。
- **原文快照默认开启（1 小时一帧）**：agentd 升到 `0.9.12-alpha` 后，已在网的机器会开始向数据面
  上送 DSNAP 帧（约 100 KB/帧）。不需要的部署可在管理面关掉，或保留数据面待命。
- 要让这些帧真正落到资产库，数据面需使用带 `wp-infra v1.0.16` 的规则（修复 `agent-dsnap`
  sink 绑错 OML 的问题）；否则帧会落进兜底 sink，被网关日志接入点按「缺 `raw` 字段」拒掉。

## [0.2.23-alpha] - 2026-10-26

### 变更

- **前端跟版 `v0.15.0-alpha`**：与中心控制台统一视觉（深色底改用深海军蓝 `#0a1220`、
  主色从靛蓝换为紫罗兰 `#8b5cf6`，favicon / 品牌渐变 / `theme-color` 同步）；
  「活跃 / 静默」分段控件不再被列头挤成竖排（放不下时整行换行）。
- **绑定客户后真正生效，靠的是 gwlinkd 的生效命令**：本栈的 `configs/gwlinkd/gwlinkd.toml`
  一直带 `wparse_apply_command`（`gops run stop && gops run start`），但 gwlinkd **只在启动时读配置** ——
  `gops sys localize` 重渲配置后必须在同一维护窗口内重启 gwlinkd（或由安装脚本重启），
  否则会“绑定成功、数据面一直是 `unbound`”。需要 **`wist-gwlinkd ≥ 0.17.1-alpha`**：
  旧版在这种情形下回执只说「待重启」，不回原因；新版会明确报 `apply: not_configured` 并说明原因，
  且修了 macOS system 域下「重启 gwlinkd」静默失效的问题。

## [0.2.22-alpha] - 2026-10-25

### 新增

- **数据面带业务身份**：数据面输出可带上承接客户（`tenant_id`）—— 中心绑定客户后，
  网关会把身份写给数据面，同一台网关的数据不再“分不清是哪个客户”。未绑定时输出
  `unbound`，不影响现有链路。
- **gwlinkd 能自动应用身份**：发布态配置（`configs/gwlinkd/gwlinkd.toml`）默认带生效命令，
  写完后重启整栈让数据面重新读取。

### 变更

- **WarpParse 升到 `0.34.0-alpha`**（新版移除了管理面 `[admin_api.auth].mode`，旧配置会让它起不来 ——
  本版的 `wparse.local.toml` 与 dev 脚本已同步清理）。

### 升级注意

- **需要 `wist-gwlinkd ≥ 0.17.0-alpha`**：旧 gwlinkd 没有生效命令键，不会自动重启数据面。
- 升级后请先 `gops sys localize` 让 `gwlinkd.toml` 拿到新的生效命令（模板现在渲染
  `wparse_apply_command`）。
- 若站点从 `wp-infra` 同步 `topology/`，需确认那边的 `topology/sinks/defaults.toml` 也带
  `tenant_id:${WIST_TENANT_ID:unbound}`（否则数据面不会输出该字段，其余功能不受影响）。
- `0.34.0-alpha` 镜像已确认可拉取（ghcr.io/wp-labs）；TCR 环境请确认已同步该 tag。

## [0.2.21-alpha] - 2026-10-25

### 变更

- **数据面新增原文发现快照通道（`DSNAP:` 帧）**：agentd 的完整发现快照不再只能留在边缘，
  可以周期上送到网关侧落地，供中心资产目录（`wist-atlas`）消费。
  - 与事实帧（`OBSFACT:`）**分开标记、分开 sink 分组**：摘要（10~30 KB）继续走网关，
    原文快照（一台数百 KB）进 `agent-discovery` 分组，互不挤占。
  - 新 sink 落 `agent-discovery.jsonl`，每帧一行（信封拆开、`body` 原样透传契约对象），
    排障时可直接回放到 `wist-atlas` 的适配器。
  - 不需要升 WarpParse：规则用的是现有的 `json(...)` + `symbol(...)` + `chars:\0` 原语，
    已在本版固定的 `0.32.1-alpha` 上验证通过（`source: ok` / `data: ok` / 0 bytes residue）。
- 网关 / 前端 / VM / WarpParse 版本不变。

### 升级注意

- **需要 agentd ≥ 0.9.8 且显式开启**：`[discovery] snapshot_uplink_enabled = true`，
  并且 `[telemetry.logs.output] kind = "tcp"`。只开开关不改输出类型时 agentd 不会发任何快照，
  它会在启动后打一行 `DiscoverySnapshotUplinkInactive` 说明原因。
- **`agent-discovery.jsonl` 没有内置轮转**：一台机每次约 0.9 MB，默认 5 分钟一次。
  站点若开启了这个通道，需要自己给 `data/out_dat/` 配轮转或定期清理 ——
  下一版会改成直接投给 atlas 的 ingest，不再落文件。
- 未开启的站点零变化：不产生该帧，也不创建该文件。

## [0.2.20-alpha] - 2026-10-25

### 变更

- **前端跟版 `v0.14.3-alpha`**：
  - 侧边栏按「看 / 对机队动手 / 网关自身配置」归位（网关状态进监控；安装 Agent / 安装包 /
    知识库进运维），路由与页面不变；
  - 主机指标页头并排给「采集工作 →」与「用途 →」，不用再绕回机队列表；
  - 采集工作索引显示主机名与 IP（多网卡 `+N`，缺失各自回退），现场能看出「这是哪台机、对谁采」。
- 网关 / 知识库版本不变（`v0.20.5-alpha` / `0.5.5`）。

## [0.2.19-alpha] - 2026-10-25

### 变更

- **网关跟版 `v0.20.5-alpha`**：面词表新增 `ContainerWorkload`（旧包回落 + 闭集校验）。
- **出厂知识库包 `v0.5.5`**（`catalog_version` 13 / `purpose_version` 4）：
  - 容器 stdout 独立成 **`ContainerWorkload`**，两个容器单元迁入并挂到 **`linux-base`** ——
    所有 Linux 模板（含 `LinuxHost`）都带上容器面，不再依赖机器用途分类；
  - `ComputeWorkload` 回归「作业与加速卡」（slurm + GPU Xid，仍 `draft`）；
  - 撤回 0.5.4 的 `dockerd` / `containerd` → `LinuxCompute` 判据（面拆分后不需要）。

### 升级注意

- ⚠ **激活新包后，原来授权过 `ComputeWorkload` 的机器不会自动采容器** —— 单元已属于新面，
  需要**先 revoke 旧的 `ComputeWorkload` 工作，再授权 `ContainerWorkload`**
  （直接加新授权会让同一批文件被两条工作各采一遍，各自 checkpoint、不会去重）。
- 容器面这次进的是**基线包**：以后新增的 Linux 机器（包括只跑业务容器的）不用改分类 就能采容器日志。

## [0.2.18-alpha] - 2026-10-25

### 变更

- **前端跟版 `v0.14.2-alpha`**：
  - 容器名过滤在页面可见：`filters.name_in` / `name_not_in` 渲染成 `container in [...]` /
    `container not in [...]`（旧网关不下发这两个键时不报错）；
  - Gateway 信息页按用途重组：三段改成「看 / 改 / 状态」——`当前配置` 合并成三列表、
    `修改上送设置` 只留表单、`接入上级` 补上 gwlinkd 心跳与中心地址。
- 网关 / 知识库版本不变（`v0.20.4-alpha` / `0.5.4`）。

### 升级注意

- 这次只换前端镜像，采集行为不变。
- 若站点用的是 agentd `0.9.7-alpha`，自观测里会多一行
  `telemetry selection filtered … magnitude=excluded=N identity_unknown=M`（无过滤配置时不出现）。

## [0.2.17-alpha] - 2026-10-24

### 变更

- **网关跟版 `v0.20.4-alpha`**：
  - `match` 装载期 fail-closed：漏 `:` / 漏 `;` / 拼错 kind 不再静默
    （漏冒号会让否定条件消失 → 双采；漏分号会让单元永不展开）；
  - 容器过滤器的**减法维度**（`pod_not_in` / `name_not_in`）在旧 agent 上**去掉维度继续采**，
    不再整条裁源 —— 单来源容器单元不会因缺一维能力变成“面不可授权”；
  - 容器日志来源判据改用契约共享实现，接受目录形态（`…/containers`）。
- **出厂知识库包 `v0.5.4`**（`purpose_version = 3`）：新增 `dockerd` / `containerd` →
  `LinuxCompute` 的用途判据 —— **只跑业务容器的纯 Docker 主机**现在也能拿到容器 stdout 面
  （以前落 `LinuxHost`，模板不带 `linux-workload`，单元根本派不到）。
- 前端版本不变（`v0.14.1-alpha`）。

### 升级注意

- ⚠ `not_path_exists` 是**整机级开关**：`k8s(containerd) + 独立 dockerd` 的混跑主机、
  以及 `/var/log/containers` 残留目录的主机会少采 / 不采 docker 容器 stdout。
  逃生口：授权时显式点名 `spec=linux-docker-container-stdout`（不再保证去重）。
- 已激活过知识包的站点：录入并激活 0.5.4 → **重新授权**（用途建议与模板展开用新规则）。
  spec 在授权那一刻固化：先确认 agent 已上报 `/var/log/containers`（`probed_paths`），
  否则 docker 单元会落 `fact_not_collected`，需要再授权一次。

## [0.2.16-alpha] - 2026-10-24

### 变更

- **网关跟版 `v0.20.3-alpha`**：`match` 支持否定条件 `not_path_exists:<绝对路径>`（三态求值、
  路径进探测白名单、装载期校验）；`filters.name_in` / `name_not_in` 的装载校验按维度分开
  （name 维度放宽到含 `containers/` 的来源，namespace/pod 仍限 `/var/log/containers`）。
- **出厂知识库包 `v0.5.3`**（`catalog_version` 12）：`linux-docker-container-stdout` 的 `match`
  加 `not_path_exists:/var/log/containers` —— `k8s + cri-dockerd` 的主机上不再与
  `linux-container-stdout` 重复采集同一份日志。前端版本不变（`v0.14.1-alpha`）。

### 升级注意

- **组件升级顺序**：网关 → 主机上的 agentd（≥ 0.9.5 才有容器名过滤能力）→ 知识库包。
  旧网关不认识 `not_path_exists` 时该单元整条不展开（保守，不会重采）。
- ⚠ **已激活过知识包的站点只升 stack 不会换目录**：需要在「知识库」页把 0.5.3 的包**录入并激活**
  （热加载），再**重新授权 `ComputeWorkload`**，并等一轮策略拉取（≤5 分钟）让
  `/var/log/containers` 进入探测白名单。
- 容器名过滤（`filters.name_in` / `name_not_in`）是**可选量控**，出厂目录里没启用。

## [0.2.15-alpha] - 2026-10-24

### 变更

- **出厂知识库包 `v0.5.2`**：新增 `linux-docker-container-stdout` —— 纯 Docker 主机的容器
  stdout（`/var/lib/docker/containers/*/*-json.log*`）。正文原样上送，docker 的 JSON 信封
  由数据面解（与 CRI 头同层），因此**采集端零代码**、也不影响旧版本 agentd。
  网关与前端版本不变（`v0.20.2-alpha` / `v0.14.1-alpha`）。

### 升级注意

- 授权后**正文暂时是原始 JSON 行**（`{"log":…,"stream":…,"time":…}`）—— 解码规则在数据面
  （下一步）。这次先把字节拿回来，偏移/续读/轮转都是正常的。
- ⚠ **k8s + cri-dockerd 的主机会重复采集**（kubelet 的 pod 日志指向 docker 的 json 文件），
  否定条件落地前别把这类机器纳入 `linux-workload` 包。纯 Docker 主机不受影响。
- 日志量取决于容器数量与活跃度；单轮读取量受 `max_read_bytes_per_tick` 限制，
  首次授权从 `tail` 开始。

## [0.2.14-alpha] - 2026-10-24

### 变更

- **网关跟版 `v0.20.2-alpha`**：
  - 派活被拒的文案带上卡住的那条条件（`linux-db-service=fact_not_collected(path_exists:/var/log/postgresql)`）；
  - 管理面「发现策略」页的 `probe_paths` 改为网关**实际下发**的那一份（与 agent 收到的同源）。
  前端 `v0.14.1-alpha`、出厂知识库包 `v0.5.1` 不变。

### 升级注意

- **机队要升到 agentd `0.9.2` 及以上**：0.9.1 及以前会丢掉网关下发的探测白名单，
  于是 `path_exists:` 判定的面（auth / sudo / audit / kernel / 数据库 / 容器 stdout）
  在真机上**永远授不了权**（`work_conflict: … fact_not_collected`）。
  0.9.3 进一步把这处转换收成契约里的唯一实现（`DiscoveryAspectPolicySet::from`）。

## [0.2.13-alpha] - 2026-10-24

### 变更

- **组件跟版**：网关 `v0.20.1-alpha`、前端 `v0.14.1-alpha`。带来日志采集侧的
  「能力轴补全」与两种记录边界读法（`postgres_csv` / `mysql_slow`）、噪音行丢弃
  （`drop_if_contains`，**不占 `seq`**），以及事实摘要 `fact-v3`。同面仍为 `draft` 的单元
  不再随面一起派下去。
- **出厂知识库包 `v0.5.1`**：新增容器 stdout 单元（13 / 15 / 16），数据库面（csvlog / slow log）
  翻 `active`，`auth.log` / `secure` 配噪音行；`catalog_version` 10。

### 升级注意

- **滚动顺序**：先本 stack（网关、前端，含 contracts 能力轴）→ 机队 agentd `0.9.1` → 再推目录。
  旧网关会整份拒收新 agentd 的能力上报；机队没到 agentd ≥ 0.9.1 前，新读法会被当成
  「一行一条」读，csvlog / slow log 记录会被切碎。
- **知识库包到 `packages/` ≠ 生效**：升级后需在「知识库」页用本地来源录入再点激活。
- **`fact-v3` 升级后会全网重新上报一次事实**（摘要前缀变了），属预期，不是故障。

## [0.2.12-alpha] - 2026-10-23

### 修复

- **`wparse` 因 `cp -a` 保留时间戳失败而无限重启**：现场日志
  `cp: preserving times for '/data/conf/.': Operation not permitted`，容器 `exit 1`、重启 12 次。
  `-a` 隐含 `-p`，会对目标**目录**写回时间戳；而工作根属主是部署账号（`gops sys perms` 对齐），
  容器（999）不是属主 → `EPERM` → `cp` 退 1 → `set -e` 放大成重启循环。
  入口补种子改为 `cp -R --update=none`（单文件同）：只补缺失，不保留时间/属主；
  不再依赖 `conf/connectors/models/topology` 的属主是谁。
- `init-wparse-admin.sh` 与 README 的“老现场一次性 chown”从**整棵 work/** 收窄到检测到的
  **挂载点**，并说明：0.2.12 之前不要把 `conf/connectors/models/topology` 改成部署账号属主
  （旧入口的 `cp -a` 需要它属于容器用户）。

## [0.2.11-alpha] - 2026-10-23

### 工程

- **`wist-stackcheck` 汇总行不再打印为 0 的段**（`wist-stackcheck-core` 0.1.4）：
  `23 项检查：20 ok / 3 warn（结论：warn）`，不再出现 `0 fail` —— 日志查看器 / CI 的
  关键词高亮会把 `fail` 涂红，读起来像“有失败”。总数仍在句首，信息不丢；全好时就是 `N 项检查：N ok`。

## [0.2.10-alpha] - 2026-10-23

### 修复

- **`data-plane-run/work` 里的嵌套挂载点被 Docker 以 root 创建，导致 `gops sys perms --apply`
  整片失败**（`d data-plane-run/work/.run 2755 0:999 → 2770 1000:999 [failed]`，属主 `0`）。
  父挂载 `${WPARSE_RUN_WORK}:/data` 生效后，`/data/data`、`/data/.run`、`/data/identity/*`
  这些子挂载点只能落在**宿主**工作目录里；缺失时由 Docker 守护进程以 root 建（空目录/空文件），
  部署账号既不能 `chown` 也不能 `chmod`。
  `scripts/init-wparse-admin.sh` 现在在 `localize` 阶段（早于 `perms --apply`）**以部署账号预建**
  `work/{data,.run,identity,identity/trust}` 与 `identity/admin-tls.*.pem`；Docker 看到已存在
  就不再创建。老现场会打印一行带 `sudo chown -R "$(id -u)":999 data-plane-run/work` 的提示。
- compose 注释同步修正：之前写「挂载点都建在容器层里、宿主目录保持干净」是不对的。

## [0.2.9-alpha] - 2026-10-23

### 修复

- **`wparse` 因「信任锚被 docker 建成目录」而无限重启**（现场 `restarting` 52 次，日志
  `sink error → build victoriametric client failed`；`exit_code=1`）。
  链路：`identity/gwlinkd/control-center.pem` 缺失时，compose 里那条**单文件** bind 会被 docker
  **静默建成一个同名空目录**（不报错）；`SSL_CERT_FILE` 指到它之后，引擎构造 HTTP 客户端
  （reqwest）失败 ⇒ **每个** sink 都建不起来 ⇒ 进程退出、容器重启循环。症状看着像「连不上
  VictoriaMetrics」，而 VictoriaMetrics 一直是健康的。

  **断根方式（结构契约，不只是打补丁）** —— 中心信任锚是**可选**的（公网 CA 的中心用不到、
  中心还没接入时也不存在），两个状态都必须能跑：

  1. **容器不再挂单文件**：只挂目录 `identity/gwlinkd/trust/`（可能为空），docker 就没有把
     文件建成目录的机会；
  2. **真身与投影分开**：真身仍是 `identity/gwlinkd/control-center.pem`（gwlinkd 页面接入时
     写的就是它，不动）；`scripts/init-gwlinkd-pub.sh` 每次 localize 建目录并投影：
     有可读 PEM 就拷过去，没有就**删掉投影**（不留陈旧 CA）；
  3. **入口脚本兜底**：投影不是可读 PEM 时 `unset SSL_CERT_FILE` / `GIT_SSL_CAINFO`
     （回落系统根）并打一行 info —— 文件再缺也不会拖死容器。

### 工程

- **`identity.trust_anchor`（新）**：信任锚路径是**目录**（docker 建的）或不是 `BEGIN CERTIFICATE`
  ⇒ **阻断 FAIL**，并给出 `rmdir` 的修法；文件缺失仍按「回落系统根」放行。
- **`identity.trust_projection`（新）**：真身与容器投影必须同步（缺失/陈旧 → WARN，
  提示跑 `gops sys localize`）；两头都没有 = 合法现场，报 OK。
- **`layout.bind_source_type`（新）**：compose 里**文件类** bind 源（容器目标末段含 `.`，如
  `*.pem` / `*.toml` / `*.conf`）在宿主上必须是文件；「源是目录、目标像文件」直接 FAIL。
  变量源（`${PACKAGE_DIR}`）与缺失源不在此判。
- **`identity.gwlinkd_paths` 的相对路径解析**：`GWLINKD_TRUST_BUNDLE=./identity/...` 原先
  按进程 CWD 判存在，`--root` 指到别处时会把正常部署报成悬空；改为相对**栈根**解析。
- `scripts/init-gwlinkd-pub.sh` 额外清掉信任锚位置上的**空目录**（只删空目录）：那是 docker
  留下的残骸，会把「CA 写回原位」永久堵死。
- 新增脚本回归 `dev/tests/init-gwlinkd-pub.test.sh`：空目录清理 / 非空目录不碰 / 真 PEM 幂等 /
  死键清理 / 投影同步与撤销 / 投影位被占时明确报错。

## [0.2.8-alpha] - 2026-10-23

### 组件

- **初始知识库 `0.5.0`**（`KNOWLEDGE_PATH = v0.5.0/wist-knowledge-0.5.0.tar.gz`）：
  `linux-kernel-system` 改为 `Exporter journalctl-kernel`（`journalctl -k -p 4 -o json`，
  游标续读、周期 60s），并用 `match = "path_exists:/run/systemd/journal"` 在非 systemd 主机上
  不展开（不做文件回退）；`catalog_version` 8 → 9。
- 网关 / 前端 / 观测 / wparse 镜像不变，仍是 `v0.20.0-alpha` / `v0.14.0-alpha` /
  `victoria-metrics v1.154.0` / `warp-parse 0.32.1-alpha`。

### 升级提示

- **顺序：先装/升级本栈（含 agentd 0.9），再让知识库 0.5.0 生效**：旧网关不认识
  `journalctl-kernel`，会把整份目录判为非法（装载失败）；旧 agentd 会把该单元如实报 `unsupported`。
  本栈的初始包指针已经是 0.5.0 —— 升级到本版本即等同于把它推下去，**别在网关 / agentd 之前
  单独换知识库**。
- 已跑过 `localize` 的现场会因文件名变化重新下载（`gx.download` 按 URL 判重）；
  旧版本包留在 `packages/` 不影响，只是历史。

### 修复

- **初始知识库只拉包、不拉签名旁文件**：`packages/` 是现场态（不入库，`localize` 每次重下拉），
  而 `localize` 的 `gx.download` 只拉 `wist-knowledge-<版本>.tar.gz` —— 新装的栈因此停在
  「有包、没 `.sig`」，配了验签公钥（公钥随栈交付）的网关在管理面「本地来源」录入时报
  **422 `package_signature_invalid`**，`wist-stackcheck` 也会报 `package.knowledge_signature`。
  `localize` 里补上第二个 `gx.download`（`<包>.sig`，与包同目录；两个 URL 各自 `reuse_cache`，
  「包在、签名缺」时也只补拉签名）—— 制品源缺这份旁文件会在 localize 就失败，不再装出
  「有包没签名」的栈。`install-initial-knowledge.sh` 核对它在不在、缺了告警但不阻断
  （启动期知识源 `source_dir` 不验签，与 stackcheck 该判据的非阻断口径一致）；
  `import-knowledge.sh` 手工导入时也把源目录的 `.sig` 一并拷过去。

### 工程

- **新增 `prereq.container_gid`**：从 compose 里**有 bind 挂载的非 root 服务**的 `user:` 派生容器 gid，
  与当前进程的组（`/proc/self/status`）比对；缺组就 FAIL 并给出 `groupadd` / `usermod -aG`。
  `localize` 第一步的 `--gate --only prereq` 因此能在任何写盘之前拦住——它对应
  `gops sys perms --apply` 整片 `Operation not permitted`（`0 项待修 / N 项失败`）的真正原因。
  命名卷、root 服务、非数字 `user:` 分别不参与 / 不参与 / 只 WARN。

## [0.2.7-alpha] - 2026-10-23

### 组件

- **网关 `v0.20.0-alpha`**：采集目录支持容器选源过滤器（`namespace_in` / `pod_not_in`），
  并按 agent 自报的日志能力裁剪派活（旧 agentd 行为不变）；内核面改走 journald 后无需网关侧改动。
- **前端 `v0.14.0-alpha`**：过滤器直接渲染成「ns in [...]」「pod not in [...]」；
  「内核与系统」不再被误标成「未接」。
- 观测镜像与 wparse 未动（`victoria-metrics v1.154.0` / `warp-parse 0.32.1-alpha` 已确认在 TCR）。

### 升级提示

- **先升级本栈，再升级 agentd**：新网关才收得下 agentd 0.9 上报的能力清单
  （旧网关会整份拒收状态报文）。
- 知识库 `0.5.0`（内核面改走 journald）可在本栈升级后再推给网关；
  旧网关不认识 `journalctl-kernel`，会把整份目录判为非法。

### 工程

- **`tools/stackcheck` 的通用引擎抽到公共仓 `wist-stack-tools/stackcheck-core`**（tag 固定）：
  Flow Result / CLI / 渲染/密钥/端口/镜像/compose/x509 只有一份实现；本仓保留 gateway profile、
  package / knowledge / identity / prereq / TLS 策略与薄 main。
- 共享引擎顺带修掉两栈已经分叉的边界（判据数量不变，仍 19 项）：
  - `docker ps --format` 多行输出按 `,` + `\n` 切分（之前每行第一个发布端口会被静默漏掉，导致
    本栈端口误报冲突）；
  - 端口短语法支持 `[::1]:…` 与行内 `ports: […]`（之前静默跳过 = 假绿）；
  - `.env` 存在但不可读/为空时不再静默回落默认值；
  - 只有渲染产物、找不到值文件/模板时报 WARN（不再报 OK）；
  - 端口按 compose 的 bind IP 探测，镜像探测去重。
- 本地自检：`cargo test --manifest-path tools/stackcheck/Cargo.toml` 现在会拉取公共 core（首次需网络）。
- **补齐「权限与运行身份」的**一次性宿主前置：`gops sys perms --apply` 以部署账号身份只做
  `chmod`/`chgrp`，不在容器 gid（`999`）组里时整片挂载一起报 `Operation not permitted`
  （结论 `0 项待修 / N 项失败`）；README 与「主机要求」表给出 `groupadd` / `usermod -aG`
  与重登验证的具体步骤。

## [0.2.6-alpha] - 2026-10-23

### 修复

- **升级在 `regenerate` 阶段静默失败（无任何可读报错）** —— 现场表现为「打完两行 CA note 就 exit 1，
  stderr 空白」。根因不是证书逻辑：`init-gateway.sh` 用了 `openssl x509 -ext`，而 **macOS 自带的
  LibreSSL 不支持该选项**；升级流程由 gwlinkd 派生，它的 PATH 里没有 Homebrew，解析到的正是它。
  `set -e` + `pipefail` 让管道直接退出，`2>/dev/null` 把原因一起吞掉。
  - 新增 `scripts/lib/tls-san.sh`：SAN 的读取与「是否覆盖域名」**只此一处实现**，改用
    `x509 -text`（两种实现都支持），与 `tools/stackcheck` 的 `san_covers` 同口径；
    读不出时告警并按「不覆盖」重签，不再静默。
  - `init-web-tls.sh` 顺带修同类问题：原来在升级 PATH 下**每轮都重签** web 证书（且是子串匹配）。
- **两处「裸反引号被当命令替换执行」**：`init-knowledge-signing.sh` 的报错文案
  （实际输出 `-----BEGIN: command not found`，关键信息丢失）、`restore-gateway.sh` 的恢复后自检标题
  （真跑了一遍 stackcheck 并把输出塞进标题）。
- **`sed … | head -n1` 在 `pipefail` 下的 SIGPIPE 静默退出**：知识库 `manifest.json` 出现多处
  `"version"` 时整个 localize 退 141（用 123 KB manifest 复现 3/3）；`init-gateway` / `import-*` /
  `show-wparse-state` 的同类位置一并改掉。
- **知识库验签公钥指纹在 LibreSSL 下恒为空**：`openssl pkey -pubin` 读不了 Ed25519 公钥，
  且原先依赖只有 macOS 才有的 `shasum`。改用 python3 对 PEM 的 DER 取 sha256，两个平台一致
  （仍是 `502d6b90a96afb0b…`），并有测试钉住。
- `shasum` 不再硬编码（`import-package` / `import-knowledge` 回落 `sha256sum`）；
  `init-gateway` / `init-knowledge-signing` 缺 python3 时前置报错，不再半途死掉。
- ERR trap 的提示自身也是错的：`$(basename "$0")` 是命令替换，同串里会先把 `$?` 冲成 0。
  改为 `trap 'echo "$0 失败：第 ${LINENO} 行（退出码 $?）" >&2' ERR`。

### 新增

- **`wist-stackcheck` 增加 `prereq.*`（判据 17 → 19）** —— 判的是「这台机器能不能跑这个栈的 localize」，
  不是「栈生成的东西对不对」：
  - `prereq.toolchain`：`bash` / `openssl` / `python3` / sha256 工具在**当前 PATH** 与
    **守护进程最低 PATH**（`/usr/bin:/bin:/usr/sbin:/sbin`）下是否都在。当前 PATH 缺 → **阻断**；
    只有守护进程的 PATH 缺 → **WARN**（本机能用，不拦开发机）。
  - `prereq.tls_san_reader`：用**随包** `scripts/lib/tls-san.sh` 在两份 PATH 下各读一次叶证书 SAN。
    「读不出」与「**静默读空**」（老实现在 LibreSSL 下的形态：退出 0、输出为空）都算失败，
    并在 detail 里点明用的是哪份 openssl。「随包 helper 缺失」单独一类（修法是重新解包，不是换 openssl）。
  - `--only <前缀>`：只跑一组判据；`flow localize` **开头**新增
    `./scripts/check-stack.sh --gate --only prereq` —— 前置条件不成立时，在改证书/回滚**之前**就失败。
    不用全量闸门放开头是因为那一刻包刚换完、还没重渲，`render.freshness.*` 会合理地判 FAIL。

### 工程

- `dev/tests/`：新增 `localize-cert-paths`（42 条）、`knowledge-signing-fingerprint`（16 条），
  并给知识库测试加「大 manifest 不许 SIGPIPE」一组。**全部故意用守护进程的最小 PATH 跑**
  （macOS 那一路才能复现 LibreSSL / bash 3.2 的差异）。
- `./dev/lint.sh`：shellcheck 两道 —— `-S warning`（错误/警告）+ `-S style --include=SC2006`（反引号，
  默认会被 `-S warning` 过滤掉）。CI 与本地跑的是同一条命令。
- CI：新增 `scripts.yml`（`scripts/**`、`dev/**`、`sys/**` 变更即跑，**ubuntu + macOS 双平台**）；
  `release.yml` 新增 shellcheck 且 `package` 依赖它与脚本测试 —— 脚本不干净就出不了包。
- README「开发态」补「本地自检」三项（lint / 脚本回归 / 检查器单测）与「为什么要换 PATH」。

## [0.2.5-alpha] - 2026-10-23

### 新增

- **`wist-stackcheck`：栈级配置检查器**（`tools/stackcheck` + `scripts/check-stack.sh`）。
  只查**栈自己生成的东西**，17 项判据：
  - `package.*`：投放目录 / 容器路径 / compose 挂载三者与 `PACKAGE_DIR` 派生值自洽；
    **键落在别的 TOML 段**时明确指出真实位置（本次现场故障的判据）；
  - `render.freshness.*`：渲染产物不得早于它的值文件（改了值没重渲）；
  - `render.placeholder`：渲染产物里还有 `example.com` 之类占位值；
  - `secret.*`：栈根密钥与私钥不得对其他用户开放（按内容识别私钥，不靠文件名猜）；
  - `package.knowledge_signature*`：最新知识库包必须有 `.sig`，历史包缺失只计数。
  输出对齐 `gops run diagnose` 的 Flow Result v1（`schema_version` + `checks[]`），
  设了 `GOPS_DIAGNOSE_RESULT` 时始终退出 0（结论在 `checks[]` 里），否则退出码即判定。

  分工：**栈检查器管文件与约定**（模板渲染、挂载、包配对），**组件管自己的键语义**
  （`deny_unknown_fields` + `diagnose`）—— 只有组件知道键是什么意思。

- **体检接入**：`flow diagnose` 现在跑两段——wparse 漂移（重建结果文件）+ 栈级检查（**追加** `checks[]`）。
  结果文件已有合法 Flow Result 时追加而不是覆盖，所以一个 flow 里多个诊断动作不会互相吞掉。
  注：栈级检查必须排在重建者之后。

- **升级/部署守门**：`flow localize` 末尾挂 `scripts/check-stack.sh --gate`。
  因为 `gops prj upgrade` 的 `regenerate` 阶段跑的就是 `gops sys localize` ——
  **新模板渲染出来是错的，会在 `pull` / `up` 之前就暴露**，并由 `--on-failure rollback-all` 回滚；
  首次部署也一样（`docker compose up` 之前就拦）。

  > 
  > 升级流水线里**只有这一道**是自动拦截：`prj upgrade` 的 `diagnose` 步用的是项目级
  > `project_diagnose`（values / sys_models / contract），**不跑**系统的 `flow diagnose`。
  > 想看全量体检得手工跑 `gops run diagnose`。

  闸门只看**阻断类**失败：WARN、以及「失败但不阻断」都不拦。目前唯一的不阻断项是
  知识库包缺 `.sig` —— 它让「以后导入」失败，但当前跑着的栈是好的，不该因此卡住升级。

  闸门优先级高于结果文件模式：环境里恰好存在 `GOPS_DIAGNOSE_RESULT` 时，
  「结果模式始终退 0」不能把守门绕过。

  另有三组判据把原来只在脚本里「闪一下」的提示变成常驻体检（`diagnose` 与闸门都覆盖）：
  - `identity.signing_pubkey`：配了知识库验签公钥就必须找得到它在三个候选落点之一
    （栈根 / `configs/gateway/` / `identity/gateway/`）；缺失不阻断，但以后导入会 422。
  - `identity.gwlinkd_paths`：`state_dir` / `identity_dir` / `GWLINKD_TRUST_BUNDLE`
    指向不存在的路径时提示（悬空信任锚会让 gwlinkd 报 UnknownIssuer）。
  - `knowledge.initial_layout`：`configs/gateway/knowledge/initial/` 的五份数据文件必须齐
    （`install-initial-knowledge.sh` 只在解包那一刻校验过，之后没人再管）。
  - `tls.san_covers_domain`：网关叶证书必须在有效期内，且 SAN **精确**覆盖 `WEB_DOMAIN`
    （支持 `*.example.com` 但只覆盖一层）。原来 `init-gateway.sh` 里是
    `openssl x509 … | grep -q "DNS:${domain}"` —— 正则 `.` 是通配符、且是子串匹配，
    证书 SAN 为 `gw.example.com.evil.net` 时也会放过。
  - `port.available`：宿主端口是否真的空着。排除**本栈自己**已发布的端口
    （按 compose 项目名认出本栈容器 —— 用 `workdir` 标签会在栈目录改过位置后漏掉自己）；
    其余端口做 bind 试探，被别的进程占就报**阻断类** FAIL（`compose up` 必然失败）。
  - `image.reachable`：镜像在源上是否存在。**本地已有的直接跳过网络**（55ms），
    其余并行取 manifest（各 6s 超时）；整个站点离线时收敛成**一条** WARN 而不是按镜像刷屏。
    离线站点用 `--offline` 或 `STACKCHECK_OFFLINE=1` 关掉。

  > 后两项需要宿主 `docker` CLI；不可用时分别报「无法确认端口归属」/「docker 不可用」，不误报。

- **`restore-gateway.sh` 还原后自检**：恢复完成时对栈根跑一次检查（只读），把
  「文件写回去了但互相矛盾」当场报出来，而不是等下次 `localize`。不改变恢复的退出码。

### 修复

- **检查器拿的是默认值，不是生效值**：原先只读 `sys/merged_vars.yml`，而那是 gops 的
  **INITIAL**（`sys localize` 输出的 INITIAL 列），生效值写在栈根 `.env`。站点一旦覆盖
  `PACKAGE_DIR`（完全合法的现场选择），路径自洽就永远对不上 —— 而这条一旦误判，
  就是「升级被闸门拦住」。现在优先读 `.env`，没有才回落默认值并在 detail 里写明来源。
  同一处也修了 `WEB_DOMAIN`（证书 SAN 判定）：它不仅看错值，还因为字段在 `[server]` 段
  而不是文档根而报「没有 tls_cert_file」。

- **`public_base_url` 是派生值但只在新建时写**（`scripts/init-gateway.sh`）：
  `value.json` 已存在时只同步 `victoria_metrics_url`，域名之后怎么改都不再落进去。
  典型症状：脚本拿着 `https://gw.example.com` 去 POST——**占位值不会报错，只会连到不存在的域名**
  （知识库导入就踩过）。现在显式给了 `WEB_DOMAIN` 就同步对齐。

- **`push-agent-package` 计划必然失败（「未配置 agent_package_drop_dir」）**：
  `agent_package_drop_dir` / `agent_package_container_dir` 被渲染在 `[[upgrade.component]]` **之后**，
  按 TOML 规则它们属于最后一个 component 表，gwlinkd 在文档根读到的是 `None` → ② 走 fail-closed。
  两项已移到所有段头之前，并加注「必须写在任何段头之前」，避免以后被挪回去。

### 变更

- **② Agent 包交付区独立到 `packages/agents`**：gwlinkd 交付后按 mtime 只保留最新 N 份，
  且 `prune_drop_dir` **不区分文件类型** —— 与知识库包、人工投放包共用 `packages/` 时，
  多交付几轮就会把 `wist-knowledge-*.tar.gz` 及其 `.sig` 当旧的删掉。
  现在宿主落 `<PACKAGE_DIR>/agents`、容器路径为 `<GWLINKD_AGENT_PACKAGE_CONTAINER_DIR>/agents`
  （同一个 compose 挂载，不需要新增 volume）。

- **发布包内含栈检查器**：CI 为 `x86_64-unknown-linux-musl` / `aarch64-unknown-linux-musl` /
  `aarch64-apple-darwin` 三个平台编译 `wist-stackcheck`，`tar -rf` 追加到**同一个**部署包里
  （`bin/<triple>/`）。制品仍是平台无关的单包、同一个下载地址，升级协议不用改；
  体积 +约 2 MB（单平台 672 KB）。其他架构运行时会明确报错（不静默跳过）。

### 升级注意

- 旧部署的交付文件还在 `packages/` 根下；升级后重派一次 `push-agent-package` 计划即可
  （网关按 platform **upsert**，不会留重复条目），随后可手工清掉根目录里的旧文件。
- **`localize` 现在会因配置阻断类 FAIL 而失败**（升级时即回滚）。如果现场被拦，按输出里的
  `code` 逐条处理；确认是误判时先用 `scripts/check-stack.sh` 手工跑一遍看全文。

## [0.2.4-alpha] - 2026-10-22

### 变更

- **初始知识库包地址拆成「源基址 + 稳定路径」**：`ARTIFACT_HOME` 现在包含**仓库 + 发布渠道前缀**
  （COS 镜像或 GitHub 的 `…/releases/download`），`KNOWLEDGE_PATH` 只写**跨源稳定**的
  `<版本>/<文件名>`。换制品源/换网络**只改 `ARTIFACT_HOME`**，不再需要跟着改路径。
  - 缺省源改为 COS 镜像：`https://github-1347593047.cos.ap-hongkong.myqcloud.com/wist-knowledge`，
    `KNOWLEDGE_PATH = v0.4.0/wist-knowledge-0.4.0.tar.gz`。
  - 直连 GitHub 时把 `ARTIFACT_HOME` 覆盖成
    `https://github.com/dayu-sec/wist-knowledge/releases/download` 即可（路径不变）。

### 升级注意

- **覆盖过 `ARTIFACT_HOME` 的部署要跟着改**：旧口径里它是裸基址（如 `https://github.com/dayu-sec`），
  现在要写成**含仓库/渠道前缀**的形式，否则拼出来的地址会 404。
- COS 镜像需要**随知识库发版同步**：新版本（如 `v0.5.0`）上传到 `wist-knowledge/v0.5.0/…` 后，
  只改本栈的 `KNOWLEDGE_PATH` 版本段即可；`gx.download` 按文件名判重，不会复用旧包。
- `gx.download` 对已存在的同名包会跳过（`reuse_cache`）；网络不可达时仍可把包手工放进
  `packages/` —— `install-initial-knowledge.sh` 会照常解包并在缺包时明确报错。

## [0.2.3-alpha] - 2026-10-22

### 变更

- **网关 `v0.19.0-alpha` / 前端 `v0.13.0-alpha`**：采集目录接受「文件族」来源 ——
  `FileGlob` 的目标可以是绝对路径 + 单层 glob（`*` 不跨目录、`**` 不支持），
  并可声明 `exclude_globs` 把不该采的文件剔掉；页面同步显示排除项与可采判定。
- **初始知识库 `0.4.0`**：`audit.log` 改为整文件采集（`linux-audit-log`，8 个 `host_audit_*`
  由数据面按 `type=` 分派），auth 面加 `path_exists` 门控（Debian 派 `auth.log`、RHEL 派 `secure`，
  不存在的路径在派活时被裁掉）。

### 升级注意

- **agentd 需 `0.8.0-alpha` 才能采文件族**：旧 agentd 会把 glob 来源如实报成 `unsupported`
  （不影响其它面）。知识库里靠通配的单元仍是 `draft`，等机队升级验证后再单独发一版目录翻 `active`。
- 本版目录里没有单元声明 `exclude_globs`，所以**网关不必与目录同版**；将来目录一旦带上排除项，
  就需要网关 ≥ 0.19。
- 初始知识库版本变了：`gops sys localize` 会重新下载并覆盖 `configs/gateway/knowledge/initial/`
  （该目录是生成物，不入库）。

## [0.2.2-alpha] - 2026-10-22

### 修复

- **gwlinkd 开发态安装兼容中心布局**（`dev/install-gwlinkd-dev.sh`）：当
  `/usr/local/bin/wist-gwlinkd` 是指向 `/usr/local/lib/wist-gwlinkd/wist-gwlinkd` 的符号链接时，
  按**真身**替换（不再把符号链接换成 root 属主的普通文件）；同时保证真身目录与文件归运行用户，
  避免中心推送的 gwlinkd 自更新在 preflight 写探测处 `EACCES`。服务定义仍以入口路径为准。
- **站点目录搬家后自愈信任锚路径**（`scripts/init-gwlinkd-pub.sh`）：`.env` 里路径型现场值
  （`GWLINKD_TRUST_BUNDLE`）指向的文件已不存在、而现场态目录下 `control-center.pem` 确实存在时，
  自动改写回期望位置；自定义路径仍有效则保留，两边都没有只告警、不猜。解决搬家后
  gwlinkd 回落系统根、自签中心报 `UnknownIssuer`。

### 升级注意

- 本次**不改组件 tag**（gateway `v0.18.1-alpha` / web `v0.12.1-alpha` / wparse `0.32.1-alpha` / VM `v1.154.0`），
  升级只需替换 stack 包，再 `gops sys localize`（会对 `.env` 重新做一次路径自愈）。
- TCR 里 `warp-parse:0.32.1-alpha` 仍未同步（推送 401：当前账号没有 `cloud/warp-parse` 的 push 权限）；
  只拉 TCR 的现场升级前，先用有权限的账号补推。

## [0.2.1-alpha] - 2026-10-22

### 变更

- **wparse `0.31.1-alpha` → `0.32.1-alpha`**（`wp-motor v1.33.0`）。该版本把**管理面配置移出远程托管目录**，
  并修复远程同步后模型文件可能缺失（缓存 checkout 改为 hard reset）。
- **`[admin_api]` 迁到项目根 `wparse.local.toml`**：从 `sys/data-plane/conf/wparse.toml` 拆到
  `sys/data-plane/wparse.local.toml`。`[project_remote]` 的 infra 同步会整体替换 `conf/`，旧写法会在
  每次远程发布后把 `admin_api.bind` 重置成远端模板值，导致管理端口失效。
  - 优先级：`wparse.local.toml` > `conf/wparse.toml` 中遗留的 `[admin_api]`（旧文件仍可启动，但会告警）。
  - 种子补缺：`wparse` 容器 entrypoint 与 `dev/svc.sh` 都会把该文件 `cp -an` 到工作根（已存在不覆盖）。
  - 开发态由 `dev/svc.sh` 生成宿主可用的一份（`127.0.0.1:19091`、无 TLS）并补 `admin token`；
    发布态仍是容器内 `0.0.0.0:19090` + TLS。

### 升级注意

- 现场升级后执行 `gops sys update && gops sys localize`，再 `gops run start`（`WPARSE_TAG` 变化会重建
  `wparse` 容器）—— 新 entrypoint 才会把 `wparse.local.toml` 补进 `data-plane-run/work`。
- 首次远程 infra 同步后，工作根 `conf/wparse.toml` 会变成远端模板（可能没有 `[admin_api]`），
  管理面仍由 `wparse.local.toml` 提供；若现场曾手工改过端口/TLS，请同步改到该文件。

## [0.2.0-alpha] - 2026-10-22

### 变更（**破坏性：目录布局**）

- **wparse 工程种子 `data-plane/` → `sys/data-plane/`**。它只是发布态的只读种子（挂到容器 `/seed`，
  启动时 `cp -an` 到工作根），放到 `sys/` 才符合“系统定义随包交付”；打包/交付行为不变。
- **开发态运行根独立**：`dev/svc.sh` 的工作根从 `data-plane/` 改为 `data-plane-run/dev/`，
  启动时从 `sys/data-plane/` 补缺（`cp -an`，与发布态同口径）；可用 `WPARSE_SEED` /
  `WPARSE_WORK_ROOT` 覆盖。开发态的 `data/`、`.run/` 不再落在种子目录里。
- 发布态路径不变：`sys/data-plane/` → `data-plane-run/work/`（可写运行根），运行态
  `data-plane-run/{data,.run}/` 与命名卷 `wist-gateway-stack-wparse-run` 不变。

### 升级注意

- 现场升级后执行 `gops sys update && gops sys localize`（`WPARSE_WORK_DIR` 默认值变了，`.env` 会重新生成），
  再 `gops run start` / 重建 `wparse` 容器；旧的 `data-plane/` 可删除。
- `data-plane-run/` 在 `sys-prj.yml` 的 `protect`/`ignore` 里，工作根与运行态不会被升级覆盖；
  若你手工在旧 `data-plane/{data,.run}` 里留有开发产物，需要自己挪到 `data-plane-run/dev/`。

## [0.1.55-alpha] - 2026-10-21

### 新增

- **gwlinkd 的本机组件目录（`[[upgrade.component]]`）**：`galaxy-ops` / `galaxy-flow` 声明为
  `install = "tool-copy"`（宿主二进制 `gops` / `gx`）。中心派来的这两个组件升级会**就地覆盖二进制**，
  不再落到 `gops prj upgrade <组件名>` 而以「未知系统或无效版本 spec：galaxy-ops」失败。

### 升级注意

- 该段是**模板渲染物**：`gops sys localize`（含 `gops prj upgrade` 的 regenerate 阶段）会自动重渲补齐，
  站点不需要配任何新变量。
- gwlinkd **只在启动时**读配置：升级本栈后要重启 gwlinkd（服务管理器或中心「重启 gwlinkd」），
  组件目录才生效。
- `binary` 取 `upgrader_program`（未配则 `gops`）；`gx` 按 `$HOME/bin` → `PATH` 定位，
  找不到就停在前置校验里（fail-closed，不会猜）。

## [0.1.54-alpha] - 2026-10-21

### 新增

- **`flow diagnose`（`gops run diagnose` 的系统扩展）**：一条命令就能回答“工作目录跟远端仓库到底差在哪”。
  - `wparse.work_drift`：`remote-models/models` 与 `remote-infra/{conf,topology,connectors}` 对比 `/data`，
    逐文件 sha256；区分 `only-clone` / `only-work` / `changed`，并跟上次结果比出“本次新增 / 已修复”。
  - `wparse.applied_version.{models,infra}`：`project_remote_state.json` 的 revision 与克隆 HEAD 是否一致。
  - 典型现场：发布/同步只更新了 clone、`/data` 没落到底 —— 规则静默不生效；现在一眼看出来。

### 注意

- 需要 `gops >= 2.10`（`gops run diagnose`）；老 gops 不会调用该流程，无副作用。
- **只读**：容器里只 `find` + 算 hash，不写 `/data`、不改权限、不重启。
- 豁免：`WPARSE_DRIFT_IGNORE` 或 `sys/diagnose/drift-ignore.txt` 可声明不参与全等比对的文件
  （典型：模版渲染出来的配置）。

## [0.1.53-alpha] - 2026-10-21

### 新增

- **`scripts/show-wparse-state.sh`（排障脚本）**：查看运行态命名卷里 `remote-models` / `remote-infra`
  的克隆信息（origin / state / HEAD / tag），并与工作根（`models` / `conf` / `topology` / `connectors`）
  **逐文件 sha256 比对**，直接回答「发布版本和引擎实际在跑的内容是否一致」。
  - 容器在跑走 `docker exec`（Linux 不需要 sudo 翻 `/var/lib/docker`）；容器没起时回退
    OrbStack 卷视图 / 可读的 Mountpoint，两种环境都能用。
  - `--raw` 打 `project_remote_state.json` 原文，`--logs N` 看发布日志，`--copy DIR` 把克隆导出给宿主 git / IDE。
  - 起因：`/data/.run` 是命名卷（admin token 要求 0600/属主 999），`data-plane-run/` 下看不到 git 仓库。

### 注意

- 本次**不改组件 tag**（gateway `v0.18.1-alpha` / web `v0.12.1-alpha` / wparse `0.31.1-alpha` /
  VM `v1.154.0` 均不变），升级只需替换 stack 包。
- TCR 里 `warp-parse:0.31.1-alpha` 仍未同步（本轮 `dev/push-images.sh` 推送 401：当前登录账号
  没有 `cloud/warp-parse` 的 push 权限）；只拉 TCR 的现场升级前，先用有权限的账号补推。

## [0.1.52-alpha] - 2026-10-21

### 变更

- **数据面引擎 `WPARSE_TAG` `0.30.0-alpha` → `0.31.1-alpha`**。

  升级前做过的验证（不是只看版本号）：
  - `wproj check -w <data-plane>` 全绿：Engine config、9 个 source / 24 个 sink 连接器、
    Sources 结构与 runtime、Sink targets、WPL 1/1、OML 1/1、语义词典、内网网段、wpgen；
  - 用新镜像 **真起 daemon**（同一份 `conf/wparse.toml`）并打两个管理面路径：
    `/admin/v1/runtime/status` 返回结构与 0.30 一致（`instance_id` / `version` /
    `accepting_commands` / `reloading` / `last_reload_*`）；`/admin/v1/reloads/model` 正常
    受理并回显 `X-Request-Id` —— **gwlinkd `[wparse_relay]` 的双白名单路径没变**。

  数据面工程（conf / connectors / models / topology）无需改动。

### 注意

- 升级后 `data-plane-run/work` 里的可写副本**不会**被覆盖（`cp -an` 只补缺失）。现场如果
  改过 `conf/`，新引擎的默认项不会自动生效 —— 需要时按变更点手动合。
- WarpStation 工具链（center-stack 的 `WARPPARSE_IMAGE_TAG`）已同步到 `0.31.1-alpha`，
  两边必须对齐（规则在网关上跑、在 station 里校验）。

## [0.1.51-alpha] - 2026-10-20

### 新增

- **WarpStation 规则发布链路（网关侧）**：`wparse` 管理面启用 TLS + bearer token
  （容器内 `0.0.0.0:19090`，宿主**只发布** `127.0.0.1:${WPARSE_ADMIN_PORT}`）；gwlinkd 新增
  `[wparse_relay]`，按 1.5s 短轮询 Center 命令队列，用本机 HTTPS + admin token 调 wparse，
  结果回传中心。网关仍然**不开放任何入站控制端口**。
  - 需要 **gwlinkd ≥ 0.15.0**；旧版会忽略 `[wparse_relay]`，表现为 WarpStation 设备探活超时、
    Center `gateway_commands` 一直 `pending`。
  - 路径白名单两端各自校验：只放行 `/admin/v1/runtime/status` 与 `/admin/v1/reloads/model`。
- **`wparse-run-init` + `wparse-run` 命名卷**：wparse 的 `/data/.run` 从 bind 改成命名卷。
  原因：WarpParse 要求 token 文件 `0600` 且属主=运行用户，而 `gops sys perms` 会把 bind
  文件统一成 `0660`，两者冲突。现在由 init 容器以 999 身份把宿主 seed 里的 token 复制进卷并
  `chmod 600`；宿主那份 `.host` 留给 gwlinkd 读。
- **可写运行根 `WPARSE_RUN_WORK`**：`data-plane/` 降为只读种子，启动时复制到
  `data-plane-run/work`，`[project_remote]` 才能把 Git 同步内容写进去。
- **`[project_remote]` 接入 Center Git Proxy**：`WPARSE_PROJECT_MODELS_REPO` /
  `WPARSE_PROJECT_INFRA_REPO`（Gateway 主机视角），网关不持有 CNB 凭据；
  `CENTER_DOMAIN` 用于单机部署时把 Center 域名在 wparse 容器里指回宿主网关（`extra_hosts`）。
- **`scripts/init-wparse-admin.sh`**：建可写运行根 + 生成 admin API token（缺失才生成，`0600`）。

### 变更

- `data-plane/conf/wparse.toml`：`[admin_api]` 打开（容器内非回环绑定 + TLS，证书复用网关
  admin-tls），`[project_remote]` 打开并分 models / infra 两个仓库。
- 网关页面左下角的全栈版本改读只读挂载的 `version.txt`（`WIST_GATEWAY_STACK_VERSION_FILE`），
  不再在环境变量里复制一份版本号。

## [0.1.50-alpha] - 2026-10-19

### 组件版本

- 网关 `v0.18.1-alpha`、前端 `v0.12.1-alpha`；WarpParse / VictoriaMetrics 不变。

### 变更

- 主机列表摘要带出 `maxFilesystemUsageMount`；前端列表显示「最紧张挂载点路径」，详情页磁贴
  改为「最紧张挂载点」。

## [0.1.49-alpha] - 2026-10-19

### 组件版本

- 网关 `v0.18.0-alpha`、前端 `v0.12.0-alpha`；WarpParse `0.30.0-alpha`、
  VictoriaMetrics `v1.154.0` 不变。

### 新增

- **数据面透传逐挂载点容量标签**：`agent_uplink` 的指标帧增加可选 `mount` / `fstype`，
  随网关 / 前端一起把 `system.filesystem.*` 落进 VictoriaMetrics；非文件系统指标不写空标签。
  新增回归脚本 `dev/tests/agent-uplink-metric-labels.test.sh`。

### 变更

- **web 的 resolver 缓存 `10s → 3s`**：网关重建 / 换 IP 后最多 3s 生效（`resolver 127.0.0.11 valid=3s`）。
- COS 示例桶名对齐当前对象存储：`wist-1347593047` → `github-1347593047`。

## [0.1.48-alpha] - 2026-10-18

### 组件版本

- WarpParse `0.30.0-alpha`（沿用工作区既有值；VictoriaMetrics `v1.154.0`、网关 `v0.17.0-alpha`、
  前端 `v0.11.0-alpha` 不变）。

### 修复

- **权限漂移（日志 500 / `readonly database` / 安装包无法覆盖）统一交给 `gops sys perms`**：
  它从 `docker compose config` 派生 bind 挂载，递归覆盖运行态新文件，不再靠本仓维护名单。
  现场已检出的类型：`state/install-package/{current,history}/*`、`state/logs/*.ndjson*`、
  `logs/wist-gateway.log` 为 `root:999 644`（容器只能读，写不进去）。
  `localize` 的阶段流程把它放在**最后**：`gx.download` / 初始知识库解包产生的文件也会被覆盖到。
- **备份恢复 / root 跑过的现场，网关日志写不进去**：`configs/gateway/logs/*.log`、
  `state/logs/*.ndjson*` 属主是 `root`、属组 999、模式 `644` —— 容器（uid 999）只剩属组这条路，
  append 失败后报 `log_ingest_append_failed … Permission denied`（启动时还会 `打开日志文件 … 失败`）。
  现由上面的 `gops sys perms` 覆盖。
- **网关重启时 web 连带重启循环**：web 的 nginx 原先写死 `proxy_pass https://gateway:3000`，
  upstream 只在启动时解析一次，网关没起来（或容器换 IP）就 `[emerg] host not found in upstream "gateway"`
  直接退出，`restart: unless-stopped` 于是反复拉起。现在改为 `resolver 127.0.0.11 valid=10s` +
  变量式 `proxy_pass`，运行时解析：网关短暂不在时 `/api` 回 502，web 不再重启；网关重建/IP 变化 10s 内生效。

### 变更

- **网关配置按语义拆开挂载**（compose 契约 = 真实意图）：`wist-gateway.toml`、`knowledge/` 只读；
  `state/`（store 库 / agent 日志 / 安装包与知识库副本）、`logs/`（进程日志）各自读写。
  不再把 `configs/gateway` 整目录 rw 挂到 `/config`。因此：
  - `gops sys perms`（gops ≥ 2.7）能把配置/知识库精确对齐成 `0640/2750`，而不是放宽成可写；
  - **「本地来源」不再接受 `/config/<文件名>`**：安装包统一放 `packages/`，填 `/packages/<文件名>`；
  - `wist-gateway.value.json` 不再进容器（渲染源，容器不读）。
  - `configs/gateway/` **本身不再是挂载源**：必须由 `gops sys localize` 以部署账号创建；
    **不要先 `docker compose up` 再 localize**（Docker 会以 root 建源，且缺失的 `wist-gateway.toml`
    会被建成同名目录）。
- **权限对齐统一为 `gops sys perms`**（gops ≥ 2.7，本栈硬要求）：localize 流程、
  `run start` preflight、`prj restore` / `prj upgrade` 自动 apply 均由 gops 提供；
  `sys-prj.yml` 已加 `perms:` 覆盖项说明（rootless / 根外路径）。**不再提供仓内 fallback**。

### 移除

- `scripts/align-host-perms.sh` 与 `dev/tests/align-host-perms.test.sh` 删除：
  权限逻辑由 gops 的 `sys perms` 承接（上游有自己的单测）；本栈不再维护第二套实现。
- **破坏性要求**：`gops` 必须 **≥ 2.7**（旧版没有 `sys perms`；`localize` 会直接失败并提示）。

## [0.1.47-alpha] - 2026-10-18

### 修复（组件版本）

- **WarpParse 回退 `0.30.0-alpha → 0.29.1-alpha`**：本栈暂不发布 `0.30.0-alpha`，
  数据面回到上一稳定版本；`data-plane/` 工程配置无需改动。
- VictoriaMetrics 保持 `v1.154.0`；网关 `v0.17.0-alpha`、前端 `v0.11.0-alpha` 不变。

## [0.1.46-alpha] - 2026-10-18

### 变更（组件版本）

- **WarpParse `0.29.1-alpha → 0.30.0-alpha`**：新增 OML 内联脱敏（`mask` / `hash` / `tokenize` / `remove`）
  与零配置脱敏密钥（`.warp_parse/sec_key.toml`）；随 `wp-motor 1.30.0`。**无破坏性变更**，
  `data-plane/` 的 conf / connectors / models / topology 不需要同步修改。
  镜像 tag 仍是不带 `v` 的 `0.30.0-alpha`（上游惯例）。
- **VictoriaMetrics `v1.153.0 → v1.154.0`**（常规小版本）。

### 备注

- 网关 / 前端 / gwlinkd 的版本不在本栈钉：网关 `v0.17.0-alpha`、前端 `v0.11.0-alpha` 不变，
  gwlinkd 由中心推送（当前 `0.14.0-alpha`）。

## [0.1.45-alpha] - 2026-10-18

### 变更

- **网关镜像 tag 跟进 `v0.17.0-alpha`**：gwlinkd 心跳新增 `gops_version` / `gx_version`
  （宿主侧依赖工具版本），网关落库并在「接入代理」明细里展示。

### 升级说明

- 这次是**数据可见性**变更：不改变采集 / 上报行为。页面要看到 gops / gx 版本，需要
  网关 ≥ `v0.17.0-alpha` + gwlinkd ≥ `0.14.0-alpha`（由中心推送，不在本栈内钉版本）。

## [0.1.44-alpha] - 2026-10-18

### 变更

- **网关镜像 tag 跟进 `v0.16.0-alpha`**：新增环回端点
  `POST /api/v1/gateway/knowledge-package`（中心下发知识库包的接收面）。

### 升级说明

- **知识库下发要求三层都就位**：网关 `v0.16.0-alpha` → gwlinkd `0.13.0-alpha` →
  中心 `0.16.0-alpha` / 前端 `0.9.0-alpha`。
- **旧 gwlinkd（< 0.13.0）会把 `push-knowledge-package` 当 `upgrade` 执行**，拿知识库包去跑 gops
  （报「未知系统 `wist-knowledge`」）。如果已经派过这样的计划：先把 gwlinkd 升到 0.13.0
  （它会跳过未知动作并落游标，不再每轮重试），再重派计划。

## [0.1.43-alpha] - 2026-10-18

### 变更

- **镜像 tag 跟进：网关 `v0.15.0-alpha`、前端 `v0.11.0-alpha`**。本轮：
  - 网关：新增 `POST /api/v1/admin/cos/resolve`，按 `桶/组件/版本` 前缀展开各平台制品
    （无凭据：公有读桶 + 对象元数据里的 sha256；region 未给时逐个探测，整体 60s 上限）。
  - 前端：安装包 / 知识库录入页新增「COS 路径」一键填充（与 GitHub Release 同形）；
    修复 `/gwlinkd`、`/revocations` 面包屑落到「未知页面」；补齐版式尺度 token。

### 升级说明

- 本栈内网关与前端**必须成对升**：0.11.0 的 COS 一键填充调网关 0.15.0 的新接口，
  旧网关会 404（其余功能不受影响，仅「解析」按钮报错）。

## [0.1.42-alpha] - 2026-10-18

### 变更

- **镜像 tag 跟进：网关 `v0.14.0-alpha`、前端 `v0.10.0-alpha`**。本轮：
  - 网关：采集单元明细随目录接口曝光；`match` 支持 `path_exists`（三态求值）；
    按目录里的 `path_exists` 条件推导 `probe_paths` 随发现策略下发；事实落库参与 `fact-v2` 摘要。
  - 前端：`/knowledge` 新增「采集面」全景 tab（`?view=families`），可展开看每个面具体采什么。
- **初始知识库包跟进 `wist-knowledge v0.3.0`**（`KNOWLEDGE_PATH`）：`catalog_version` 7；
  `linux-privilege-exec` 拆为 `linux-sudo-log`（`path_exists:/var/log/sudo.log` 门控）
  与 `linux-auditd-exec`（`auditd-execve` 导出器）。

### 升级说明

- **顺序固定：网关 → agentd → 知识包**。
  - 新 agentd 会多报 `probed_paths` / `present_paths`，旧网关是 `deny_unknown_fields`，会拒整份
    事实上报 —— 所以网关必须先升（`v0.14.0-alpha`）；
  - 旧 agentd 不探路径，`path_exists` 永远是「无法判定」，相关单元按 `fact_not_collected` 排除，
    所以知识包最后上（agentd ≥ 0.5.0）。
- 策略拉取有轮询节流，新增路径条件最多滞后一个周期；这段时间里对应单元显式可见为未采，
  不是静默不采。

## [0.1.41-alpha] - 2026-10-18

### 变更

- **镜像 tag 跟进：网关 `v0.13.0-alpha`、前端 `v0.9.0-alpha`**。本轮：
  - 网关：采集面词表改由知识库装载（`[[families]]`），**新增采集面不再发网关**；激活知识包时
    做追加式校验（删面 / 改名即拒，回滚除外）；`GET /api/v1/admin/content` 返回 `families`。
  - 前端：面名与说明改从内容目录取词，删除前端硬编码的 18 条文案表。
- **初始知识库包跟进 `wist-knowledge v0.2.0`**（`KNOWLEDGE_PATH`）：包内新增 18 个采集面的
  词表（ID / 平台归属 / 中英文名称与说明），`catalog_version` 6。

### 升级说明

- **必须先把网关升到 `v0.13.0-alpha`，再激活 `wist-knowledge v0.2.0`**：旧网关的目录结构是
  `deny_unknown_fields`，遇到 `[[families]]` 会拒载整包。

## [0.1.40-alpha] - 2026-10-17

### 变更

- **镜像 tag 跟进：前端 `v0.8.0-alpha`**（网关仍 `v0.12.0-alpha`）。本轮前端：
  Agent 工作页「常驻工作」卡片新增中英双语**工作名**与**说明文字**（覆盖 18 个采集面），
  原始面名仍保留在卡头，便于查日志 / 对协议值；未收录的面回落成面名本身，不编造说明。
  右上角切语言时名称与说明一起变。

## [0.1.39-alpha] - 2026-10-17

### 变更

- **镜像 tag 跟进：网关 `v0.12.0-alpha`**（前端仍 `v0.7.0-alpha`）。本轮网关侧：
  **安装命令不再要求目标机有 OpenSSL ≥ 3** —— 改用「命令内嵌的脚本 sha256」校验
  （`sha256sum`，缺失时 `shasum`），一致才执行。此前 EL7/8、Ubuntu 16.04–20.04、Debian 8–11
  一律报 `pkeyutl: Option unknown option -rawin`，agent 装不上。现在底线是「curl + systemd」的
  老发行版（Ubuntu 20.04+ / Debian 11+ / EL8+ / macOS 11+）。
- **不再生成 / 备份 / 对齐「安装脚本签名私钥」**：网关 0.12.0 移除了 `.sig` 与
  `[agent] signing_key_file`，栈侧同步：`init-gateway.sh` 不再生成
  `identity/gateway/private/install-script-signing-ed25519.pkcs8.pem`，模板去掉该键，
  `backup-gateway.sh` 与 `align-host-perms.sh` 不再引用它。

### 升级说明

- 旧部署**无需迁移**：配置里残留的 `signing_key_file` 会被新网关静默忽略；
- 磁盘上旧的 `identity/gateway/private/install-script-signing-ed25519.pkcs8.pem` 已无消费者，
  **升级到本版本后可以删除**（它属于 `identity/` 契约，留着会一直被收进 contract 导出）；
- 已发出的旧安装命令（若还留着）会因摘要不匹配而拒跑 —— 重新复制一次命令即可。

## [0.1.38-alpha] - 2026-10-16

### 修复

- **Linux 上网关因读不到栈根密钥文件而无限重启**：`.wist/sec-value.yml`（网关 admin token 的来源）
  由 `scripts/init-gateway.sh` 以 `600` 生成，而网关容器固定以 `999:999` 运行 —— 属主是部署账号或
  root 时容器读不到，网关以 `failed to load secrets /secrets/sec-value.yml: system error` 反复退出
  （前端随后报 `host not found in upstream "gateway"`，它只是被拖累）。现在 `gops sys localize` 会把
  `.wist/`（2755）与 `.wist/sec-value.yml`（640）一并纳入宿主权限对齐，与 `configs/`、`identity/`
  同一套口径。**已部署的宿主机升级后跑一次 `gops sys localize`（或栈根 `scripts/align-host-perms.sh`）
  即可恢复**；macOS 因 bind 挂载不校验属主，没有这个问题。

## [0.1.37-alpha] - 2026-10-16

### 变更

- **镜像 tag 跟进**：网关 `v0.11.0-alpha`（前端仍 `v0.7.0-alpha`）。
  本轮带来：**容器部署下宿主侧常驻（`wist-gwlinkd`）连不上网关**的修复 —— 网关在容器里时，
  本机环回面（自述面 / 接入请求 / gwlinkd 心跳 / agent 包下发）曾把宿主自己的连接当成「外来」
  而一律 403（表现为 `journalctl -u wist-gwlinkd` 每 30s 一对 `LinkRequestFailed` /
  `LinkdStatusPushFailed`、网关页报「未检测到 gwlinkd 心跳」）；现在会把**容器所在网络的网关**
  （= 宿主在该网络上的地址）也认作本机，**外部客户端仍被拒**。另新增 `[server] self_face_allow`
  （非标准网络兜底；`/0` 拒启）。排查入口：网关启动日志 `event=LocalHostPeers …`。

## [0.1.36-alpha] - 2026-10-15

### 变更

- **初始知识库包 `KNOWLEDGE_PATH` 跟进到 `v0.1.6`**（原 `v0.1.4`）：pin 不再落后于最新的已发布制品，
  内网 / 镜像源可按同一 tag 对齐取件。**内容与 `v0.1.4` 相同** —— `v0.1.5` / `v0.1.6` 只动了发布侧
  （制品推 COS + 自带 sha256），知识内容本身没变（验签公钥也是同一把）。

## [0.1.35-alpha] - 2026-10-15

### 变更

- **镜像 tag 跟进**：网关 `v0.10.0-alpha`、前端 `v0.7.0-alpha`。
  本轮带来：网关侧**安装脚本支持「重装（替换客户端证书）」**（`WIST_AGENTD_REINSTALL=1`，用于证书已过期 /
  换过网关 / 本机身份错乱）、装错平台立刻拒绝、总览「最近上线注册 Agent」不再硬截到 6 张；
  前端侧**新增浅色主题**（默认仍深色）、管理令牌入口挪到右上角状态条、数据采集页与总览的可读性调整。

## [0.1.34-alpha] - 2026-10-15

### 新增

- **`dev/install-gwlinkd-dev.sh`：把本机编译的 gwlinkd 发布到已装的系统服务**（开发机自用）——
  构建 → 备份旧二进制 → 换上 → 重写服务定义并重启 → 验证；带 `--dry-run` / `--status` / `--rollback`。
- **`dev/gwlinkd.sh`：在服务那份配置上跑 gwlinkd 子命令**（`diagnose` / `service status` …）——
  bin / 主配置 / 现场态都从已装的服务定义里读，不必再敲那几串长路径；`--paths` 只看落点。

### 变更

- **gwlinkd 不再由 `dev/svc.sh` 管**：不构建、不起、不停、不看（组件、`--no-gwlinkd` 与相关变量 / 函数
  全部移除）。宿主侧常驻改由**系统服务**托管 —— 发布态仍由中心下发的安装脚本装，开发态装/更新/回滚走
  `dev/install-gwlinkd-dev.sh`。
- **`dev/unlink-center.sh` 改为「服务感知」**：停 / 起走服务管理器（`launchctl` / `systemctl`），
  bin / 主配置 / 现场态从服务定义读 —— 清的是**服务那一份**注册态，不再猜。
- **gwlinkd 现场态变量名统一为 `GWLINKD_*`**（`CENTER_ENDPOINT` → `GWLINKD_CENTER_ENDPOINT`、
  `TRUST_BUNDLE` → `GWLINKD_TRUST_BUNDLE`；`GWLINKD_GATEWAY_ID` 原本就带前缀）：与 gwlinkd 仓骨架同一套名，
  避免「值写在一个名下、声明引用另一个名」的死键（最坑的是 `TRUST_BUNDLE=` 空着 —— 看着像信任锚没配，
  实际生效的是 `GWLINKD_TRUST_BUNDLE`）。初始化脚本还会按**声明里引用的 `${VAR}`**
  清掉未被引用的死键（读不到声明就不清，防清空）。

### 升级注意

- **已有现场：`.env` 里旧键的值要先搬到新键**（`CENTER_ENDPOINT` → `GWLINKD_CENTER_ENDPOINT`、
  `TRUST_BUNDLE` → `GWLINKD_TRUST_BUNDLE`），再跑 `gops sys localize` —— 重渲会把未被声明引用的旧键
  **自动清掉**，值不会跟着搬（中心地址 / 信任锚会变空 → 网关侧显示「未接入」）。
- **gwlinkd 宿主侧常驻改由系统服务托管**：发布态由中心下发的安装脚本装（无需额外动作）；开发态用
  `./dev/install-gwlinkd-dev.sh`。`svc.sh` 不再带 gwlinkd —— `./dev/svc.sh status` 也不会再列它。
  macOS 上带 `--run-as` 的服务需 `wist-gwlinkd >= 0.10.0-alpha`（修了日志目录属主）。

## [0.1.33-alpha] - 2026-10-14

### 变更

- **制品推送到 COS 时自带 sha256**：上传的每个对象带自定义元数据 `x-cos-meta-artifact-sha256`
  （COS 只存 MD5 ETag，GitHub 资产摘要过不来）；可用 `coscli stat`（HEAD）读回。`x-cos-meta-`
  是 COS 对自定义元数据的强制前缀。

## [0.1.32-alpha] - 2026-10-14

### 变更

- **镜像源可各自指定，不再一刀切**：镜像源前缀由单个 `IMAGE_SPC` 拆成三个 —— `WIST_SPC`（网关 / 前端）、
  `WARP_SPC`（wparse）、`VM_SPC`（VictoriaMetrics），可分别指向不同 registry，在 `values/value.yml`
  覆盖后 `gops sys localize` 生效。**破坏性**：旧变量名 `IMAGE_SPC` / `WPARSE_IMAGE` 不再识别，
  现场用旧名的覆盖需改名（`IMAGE_SPC` → `WIST_SPC`，`WPARSE_IMAGE` → `WARP_SPC`）。
- **VictoriaMetrics 默认源改为 `quay.io/victoriametrics`**：避开 Docker Hub 匿名拉取限流
  （`429 Too Many Requests`），现场 / CI 拉取更稳。
- **数据面引擎升级到 wparse `0.29.1-alpha`**（`WPARSE_TAG`）。

### 新增

- **`dev/push-images.sh`：把上游镜像同步到 TCR**：把发布态 compose 里**非 wist\*** 的镜像
  （VictoriaMetrics / wparse）推到指定 registry（默认 `dy-sec.tencentcloudcr.com/cloud`），供内网 /
  客户环境统一从 TCR 拉取。推前先探目标（已存在且 digest 一致则跳过）、做登录预检；推完自动 inspect
  校验 digest 落地。用法见 `dev/README.md`。

## [0.1.31-alpha] - 2026-10-13

### 变更

- **初始知识库包地址拆成两段，便于整段替换制品源**：`KNOWLEDGE_PKG_URL` 拆为 `ARTIFACT_HOME`
  （制品基址）+ `KNOWLEDGE_PATH`（相对路径，带版本）。换内网 / 镜像源时只需改 `ARTIFACT_HOME`
  并写对应的 `KNOWLEDGE_PATH`，不用再维护一整条 URL；任一为空即跳过初始知识库包。

### 移除

- **仓内不再携带现场站点值**：删除 `values/value.yml`；现场覆盖（如 `WEB_DOMAIN`）改在
  `values/sys_value.yml` 里改（该文件不入库）。

## [0.1.30-alpha] - 2026-10-13

### 变更

- **发布时可选把制品推送到腾讯云 COS**：打 tag 时新增 `upload-cos` job，把
  `wist-gateway-stack-<tag>.tar.gz` 上传到 `cos://<桶>/wist-gateway-stack/<tag>/` 与
  `.../latest/`（未配置 `COS_BUCKET` 时自动跳过，不影响发布）。

## [0.1.29-alpha] - 2026-10-13

### 变更

- **内部依赖包跟进：网关镜像 `GATEWAY_TAG` → `v0.9.1-alpha`**（对应 `wist-gateway` `v0.9.1-alpha`：
  分层配置读取改用共享 `wist-config`）。

## [0.1.28-alpha] - 2026-10-13

### 变更

- **gwlinkd 配置分层：主配置（交付物）+ 现场态 `identity/gwlinkd/pub.toml`**（需 `wist-gwlinkd >= 0.9.0`）：
  - 主配置 `configs/gwlinkd/gwlinkd.toml` 只由模板渲染**交付物类**项（运行态目录 / 环回自述面 /
    投放目录 / 升级参数）—— 升级 / 重渲该覆盖；
  - **现场选择**（上级中心地址 / 本网关在中心侧的标识 / 中心信任锚）与一次性券 `link_token`
    移到 `identity/gwlinkd/pub.env`：**形态就是 `.env`**（`KEY=VALUE`，键名 = 配置键名大写；
    `CONTROL_CENTER_ENDPOINT` / `GATEWAY_ID` / `TRUST_BUNDLE`）—— 现场值本就来自环境变量,
    所以**不要模板、不要占位符替换、不产生中间渲染物**；
    `scripts/init-gwlinkd-pub.sh` 只做一件事：按缺（**键不存在或值为空**）把几个键写进去，
    非空一律保留（现场改过 / 页面写过 / 迁移搬来的）。gwlinkd 加载时读**两份**（叶子键不许重复）。
    因为落在 `identity/` 之下，它随既有的 `contract: - identity` **自动**获得“不进包 / 不重渲 /
    必进备份” —— `sys-prj.yml` **无需改动**。
    升级时：把旧的 `identity/gwlinkd/pub.toml` 改成 `pub.env`（键名大写）即可，
    gwlinkd 两种写法都读（键名大小写不敏感、值引号可选）。
- **gwlinkd 身份与运行态分开**：新增变量 `GWLINKD_IDENTITY_DIR`（默认 `./identity/gwlinkd`）——
  不可再生的身份材料（客户端证书 + 私钥、中心信任锚）落这里（进 contract）；
  `GWLINKD_STATE_DIR`（默认 `./configs/gwlinkd/state`）只剩单实例锁 / 升级簿记 / 临时注册券。
  中心 CA 的路径由 `GWLINKD_TRUST_BUNDLE` 改为 `./identity/gwlinkd/control-center.pem`。
- **dev 态与发布态共用一份身份 / 现场态**（与网关的 `identity/` 同口径）：
  `dev/svc.sh` 启 gwlinkd 时注入 `WIST_GWLINKD_PUB_CONFIG=<栈根>/identity/gwlinkd/pub.toml`，
  并幂等补 `identity_dir`；`dev/unlink-center.sh` 同步。

### 升级注意

- 已有现场需跑一次 `gops sys localize` 补出 `identity/gwlinkd/pub.toml`。
- **必须重装宿主服务**（否则进程拿不到 `WIST_GWLINKD_PUB_CONFIG`，会报“未接入上级”）：
  `wist-gwlinkd service install --system --run-as <用户> --bin … --config …/configs/gwlinkd/gwlinkd.toml --pub-config …/identity/gwlinkd/pub.toml --force`
  （重跑中心下发的安装脚本即可）。
- 老现场的 `configs/gwlinkd/control-center.pem` 与 `configs/gwlinkd/state/credential.json`
  需搬到 `identity/gwlinkd/` 下（**先备份**），否则会被当成“尚未接入” —— 而中心无“重置实例”接口，
  丢了身份只能**新建实例、换 `gateway_id`**。

## [0.1.27-alpha] - 2026-10-12

### 变更

- **镜像 tag 跟进**：网关 `v0.9.0-alpha`（新增**接口层配置** `wist-gateway-pub.toml` 支持 —— 本栈配置拆两层依赖它；
  并新增公开 `GET /api/v1/version` 供页面显示后端版本）。前端 `v0.6.0-alpha`（左下角新增前后端版本块；
  前端版本 = 发布 tag 注入，后端版本读同一公开端点）。
- **身份与资源分离：站点身份（CA / 证书 / 私钥 / 对外域名）提到栈根 `identity/`，dev 与发布态共用一份**：
  - 以前证书/私钥与 store 混在 `configs/gateway/state/`；现在：
    - `identity/gateway/{public,private}/` —— 证书（公开）/ 私钥（私密）+ `wist-gateway-pub.toml`（对外域名 / 归属）；
    - `identity/web/{public,private}/` —— 前端站点证书 / 私钥；
    - `configs/gateway/state/` —— **只剩**每部署一份的 store 库。
  - 好处：资源树（`configs` / `dev/configs`）在 `sys-prj.yml` 里可**整目录**声明；身份独立且**整体**（含私钥）作 `contract`——可 `gops prj contract export/import`；
    身份不再各态一份 —— 避免 dev / 发布态各建一套 CA、agent 信任分叉。
  - **`sys-prj.yml: contract` = 整个 `identity/`（含私钥）**：身份是「证书 + 私钥」一对，**只留公开半不自足**（丢私钥 = 签不出新叶/客户端证书 = 换锚），
    故让 `contract export` 的归档**独立复原站点身份**。代价：该归档**含私钥 → 按密件处理**（落点要安全 / 离机）。
  - 网关容器多挂一个只读卷 `identity/gateway → /config/identity`，tpl 里证书路径改 `identity/public|private/...`；
    web 容器挂 `identity/web → /certs`（nginx 走 `/certs/public|private/...`）。
  - **升级 / 迁移注意**：老现场的 `configs/gateway/state/*.pem`、`configs/web/tls/*` 需搬到 `identity/` 下对应的 `public|private`
    子目录；dev 侧 `dev/configs/gateway/identity` 改为指向栈根共享身份的 symlink、`wist-gateway-pub.toml` 同样 symlink。**搬前先备份。**
    另：若 `dev/configs/gwlinkd/gwlinkd.toml` / 现场 `gwlinkd` 配置里的 `gateway_self_ca` 仍指旧的
    `…/configs/gateway/state/gateway-ca.crt.pem`（身份已不在那里），改成 `identity/gateway/public/gateway-ca.crt.pem`
    —— 否则 gwlinkd 启动即报「读取信任锚失败」。
  - `scripts/promote-dev-identity.sh` **移除**：身份已共用，无需再从 dev 搬身份（要搬 dev 的 store 库，直接拷 `state/`）。
- **网关配置拆两层：`wist-gateway.toml`（impl，交付物）+ `wist-gateway-pub.toml`（接口层，现场态）**：
  “这台网关**对外是什么**”的三个键（`public_base_url` / `tenant_id` / `environment_id`）**移出**主配置模板，
  改由新增的 `scripts/init-gateway-pub.sh` 写到同目录的 `wist-gateway-pub.toml`（localize 里的 ①'' 步）。
  该脚本**按缺补齐、已有值一律保留**（可每次 localize 跑，**永不覆盖现场值**）。
  网关加载时读**两份**（段可重合、**叶子键不许重复**；见 wist-gateway 的 `load_from_path`）。
  好处：主配置成了**纯渲染物**（升级/重渲可覆盖），对外基址与归属有了**唯一对象** —— `wist-gateway-pub.toml`
  随之声明进 `sys-prj.yml: contract`（对外契约，见下条；主配置 `wist-gateway.toml` 是渲染物，不入备份）。
  **升级注意**：已有现场需跑一次 `gops sys localize`（或单独跑该脚本）补出 `wist-gateway-pub.toml`，
  否则网关会以“缺 `public_base_url`”拒绝启动。dev 侧配置不走这条（仍是单文件），不受影响。
- **`sys-prj.yml` 跟进 gops 2.3.0**：`preserve:` 更名为 `protect:`；`backup:` 由分级 `{restore, rebuild}`
  改为**扁平列表**（`packages` 属可重投的“可重建”，不再入表）；新增 `contract:` 声明**不可重建的公开现场事实**：
  `wist-gateway-pub.toml`（对外域名）+ `configs/gateway/state/*.crt.pem`（与 agentd 的信任契约：
  `gateway-ca.crt.pem` 是 agent 的信任锚、`agent-ca.crt.pem` 是给 agent 签客户端证书的根）+ `*.pub.pem`
  （公开验签公钥）+ `configs/web/tls/*.crt.pem`（前端/浏览器的公开证书）。
  语义自足（声明即自动 `protect` + `backup`），可 `gops prj contract export/import`
  单独做**可公开携带**的归档。**私钥**（`*.key.pem` / `*.pkcs8.pem`）是私密身份，只走 `backup`，**绝不进 `contract`**。
  注意：`contract` 路径**不与 `ignore`/`protect` 交叠**，故 `configs/`、`configs/gateway/state`、`configs/web`
  由“整目录”改为**逐项列出**（私钥材料仍逐条被挡，`--full` 护栏不降级）。`gops prj diagnose` 全绿。
- **网关配置模板键名精简**：`sys/configs/gateway/wist-gateway.toml.tpl` 的 `[agent]` 段改名为
  `ca_cert_file` / `ca_key_file` / `bootstrap_ttl_seconds` / `signing_key_file`
  （与网关新版配置结构同口径）；`scripts/init-gateway.sh` 注释同步。
- **网关模板补 `[log]`（本进程运行日志）**：模板原先未暴露该段；现给出**活跃**的 `[log]`
  （`level` / `format` + `file` 与轮转），落文件到已挂载持久化的 `<config>/logs/wist-gateway.log`。
  注意：网关给了 `file` 就不写 stderr（打开失败才回落 stderr）—— 需要 `docker logs` 看网关自身日志就别配 `file`。
- **管理 token 从配置里拆出，走密钥文件**：模板的 `admin_api_token` 不再渲染明文，改写
  `${SEC_ADMIN_TOKEN}`；token 落**栈根 `.wist/sec-value.yml`**（键 `admin_token`，`scripts/init-gateway.sh`
  缺则生成），compose 把该文件只读挂进容器并 `WIST_GATEWAY_SEC_FILE=/secrets/sec-value.yml`，
  网关加载时解析。`.wist/` 已 `.gitignore`。（网关侧见 wist-gateway 的 orion-sec 接入。）

## [0.1.26-alpha] - 2026-10-07

### 变更

- **镜像 tag 跟进**：网关 `v0.3.0-alpha`、前端 `v0.2.0-alpha`。
- 本轮带来：网关侧**主机指标带上机器身份**（`node_id` / `hostname` / `ip_addresses`，由网关 join 注册表
  补齐，不往指标标签里塞）；安装包 / 知识库包摘要改为必填。前端主机指标页显示主机名与主地址
  （多网卡不再铺十几条 IPv6 链路本地地址）。

## [0.1.25-alpha] - 2026-10-05

### 变更

- **镜像 tag 跟进**：网关 `v0.1.19-alpha`、前端 `v0.1.15-alpha`。
- 本轮网关侧带来：自述面富化（进程 / 机队 / 存储 / 数据面 / 主机资源）、gwlinkd 状态通道、
  接入请求 CA 按 scheme 条件必需；依赖版本对齐（`wist-control` 0.6 / `wist-contracts` 0.2）。
  前端「链接上级」接入状态置顶 + gwlinkd 状态 / 中心地址展示。

## [0.1.24-alpha] - 2026-10-05

### 变更

- **开发态网关 home 迁到仓库内**：`./dev/svc.sh start gateway` 的默认 home 从 `~/.wist-gateway`
  改为 `<栈根>/dev/configs/gateway`（对称发布态 `configs/gateway`，且 `.gitignore` 忽略）——
  不必再记「配置在哪个家目录」。已有 `~/.wist-gateway` 的机器把该目录搬到 `dev/configs/gateway` 即可，
  agent 注册表随库一起走、无需重装。
- 新增 `./dev/svc.sh token`：打印**开发态**网关的 admin token 与出处（只认开发态 home），
  避免与发布态 `configs/gateway/wist-gateway.toml` 的同名配置混拿。

## [0.1.23-alpha] - 2026-10-03

### 变更

- **镜像 tag 跟进**：网关 `v0.1.15-alpha`、前端 `v0.1.13-alpha`。
- **管理面能认出「这是哪台机器」**：机队页新增 IP 列，Agent 工作页头部显示**主机名 · IP**。
  此前凭客户端证书首触注册的机器只剩一个 ID —— 现在由 agent 的状态上报补上机器画像
  （配套 agentd `v0.1.24-alpha`，契约 `wist-contracts` 0.1.14）。

### 升级注意

- **先布新网关、再布新 agentd**：状态上报契约新增了字段，旧网关会拒收带新字段的上报。
  顺序：`gops sys download`（拉新镜像）→ `gops sys start` → 再把 agent 升到 `v0.1.24-alpha`。
- **页面显示主机名 / IP 需要 agentd `v0.1.24-alpha`**：仍停在 `v0.1.23` 的机器不发机器画像，
  升到 0.1.24 后下一次状态上报（≤3s）即补齐。

## [0.1.22-alpha] - 2026-10-03

### 变更

- **镜像 tag 跟进**：网关 `v0.1.14-alpha`、前端 `v0.1.12-alpha`。
- **初始知识库包抬到 `v0.1.4`**：LinuxHost 现在有 10 个采集面可采（新增 4 个「导出器」面：
  服务生命周期 / 崩溃与 panic / 网络与防火墙 / 关机重启，外加存储健康）。
- 配套 agentd `v0.1.22-alpha` 新增**定时导出器**能力（journald / `last` / `smartctl` / `nft` /
  `iptables-save` / `dmesg` / `auditd`）：导出器**跑前预检工具是否存在**，缺失记入
  `state/exporters.json` 并由 `wist-agentd diagnose` 报出（装 `smartmontools` 等即自动恢复）。

### 升级注意

- **先布新网关与新 agentd，再上知识包**：旧网关会把新目录里 `active` 的 `Exporter` 单元判成
  「不可采」而不装载。顺序：`gops sys download`（拉新镜像）→ `gops sys start` → 布 agentd
  `v0.1.22-alpha` → `gops sys localize`（拉 v0.1.4 知识包）→ 重启网关。
- 升完给那台 LinuxHost **重新授权**（旧授权锁在旧 `catalog_version`，只会带旧面）。
- 存储健康面需目标机装 `smartmontools`（否则该面采不到，`diagnose` 会报缺件）。

## [0.1.21-alpha] - 2026-10-02

### 变更

- **镜像 tag 跟进**：网关 `v0.1.13-alpha`、前端 `v0.1.11-alpha`。
- **出厂初始知识库包跟进 `wist-knowledge v0.1.2`**：里面多了「通用 Linux 服务器」类别 `LinuxHost`
  与 Linux 侧第一个能真正派下去的采集面（主机指标）。普通 Linux 机器由此**第一次**有用途建议可采纳、
  并且能派出一份常驻工作 —— 以前它在网关里既没有可采纳的建议，也没有任何采集就绪的面。

### 修复

- **`gops sys localize` 的初始知识库步骤不再静默跳过**：`KNOWLEDGE_PKG_URL` 为空时会**显式告警**
  并说清后果（网关将空载：不产用途建议、也派不出活）；设了地址但包没落盘时**直接失败**，报错点明
  「多半是这台机器不可达（外网 / GitHub 被墙）」并给出手工放包或换可达镜像的处置。
  以前这两种情况都只留下一句轻描淡写的「跳过」，装出来的网关看起来正常、实际什么都不采。
  新增回归测试 `dev/tests/install-initial-knowledge.test.sh`（纯本地、不需要 docker）。

## [0.1.20-alpha] - 2026-10-02

### 修复

- **用备份在新机器重建后网关起不来（SQLite 打不开库）**：`--level restore` 备份里带的
  `wist-gateway-store.db` 是**部署账号**解出来的（属主/属组都不是容器身份）→ 容器只能读不能写，
  网关报 `unable to open database file` / `readonly database` 后反复重启。
  现在 `align-host-perms.sh` 会把「不是容器身份建的」库放开到属组可写（`660`，属组=容器 gid）；
  容器自己建的库（`999:999`）**不碰** —— 否则每次 `localize` 都要提权。
- 顺带把 `state/*.srl`（CA 序列号文件）也归到部署账号：它由宿主 `openssl` 在重新签叶时写入，
  一旦曾被 root 跑过就会卡住后续非 root 的签叶（同一类「谁先创建就归谁」的残留）。

## [0.1.19-alpha] - 2026-10-02

### 修复

- **全新 Linux 主机上的部署不再需要手工 `chown`** —— 修掉两个「干净机器必踩、容器无限重启」的阻断：
  - 数据面：`flock: cannot open lock file /data/.run/.wparse.lock: Permission denied`（容器以 75 退出、反复重启）；
  - 网关：`failed to read install script signing key …: Permission denied (os error 13)`。

  根因相同：业务镜像固定以 `999:999` 运行，而 Linux 的 bind 挂载**不改属主** —— 目录/私钥归「谁先创建就归谁」
  （`docker compose up` 会先把缺失的挂载源目录建成 `root:root`），容器于是写不了、读不到。
  现在由 `scripts/align-host-perms.sh` 在 `gops sys localize` 里自动对齐：
  **属主 = 部署账号、属组 = 容器 gid、挂载目录 2770(setgid)、私钥与含 token 的 `wist-gateway.toml` 为 640**。
  由此：容器读写自如，**备份/恢复仍以部署账号身份工作（不需要提权）**，其它宿主账号连目录都进不去；
  对齐是幂等的（已对齐就不写盘、不要权限），非 Linux 自动跳过。

### 变更

- `gateway` / `wparse` 的**运行身份显式钉死**为 `user: "999:999"`（不再依赖镜像声明的用户 —— 镜像重建
  换了 uid，宿主侧按 999 对齐的目录就会错位，而症状只是「容器无限重启」）。
- 端口注释与实际编排对齐（原来写 `3000:3000` / `8443:80`，实际是变量宿主端口 + 容器内 `3000`/`443`）。
- 文档里的运行时命令改成 gops 2.x 的正确写法（`gops sys start|stop|…` → `gops run …`，2.0.4 起已拆分），
  并补上「前置：Docker + Compose V2 + 执行账号在 docker 组」与「权限与运行身份」两节。

### 其它

- 去掉 wparse 知识库配置注释示例里的 `${SEC_PWD}`：引擎对**整份文本**做变量替换（注释也算），
  会白打 `vars not value: SEC_PWD` 的噪音。
- 新增 `dev/tests/align-host-perms.test.sh`：在一次 Linux 容器里回归宿主属主/权限语义（27 项断言，
  `docker` 即可跑；开发机多是 macOS，那里验证不了这类内核行为）。

## [0.1.18-alpha] - 2026-10-02

### 修复

- **Debian/Ubuntu 上 `gops sys localize` 会在渲染前端站点配置时中断**（`gx.tpl` 报
  `parse json data file`，或上下文里带 `need-fmt: json`），于是 `configs/web/nginx.conf` 不生成、
  `gops sys start` 起不来 web 容器；同样的操作在 macOS 上却一切正常 —— 典型「本机好好的、上云才炸」。
  原因是那份渲染值由一行内联命令拼装，在 Ubuntu（`/bin/sh` 是 dash）会写出非法 JSON。
  现在改由 `scripts/init-web-conf.sh` 生成，两种系统产物一致。
- 附带收益：`WEB_DOMAIN` 为空或含非法字符时**当场明确报错**（旧行为是安静地写出一个坏值，
  把问题推到下一步）；域名没变时重复 `gops sys localize` **不再改动该文件**。

## [0.1.17-alpha] - 2026-10-01

### 新增

- **升级 / 备份 / 还原改成“声明式”，不再靠现场手写脚本**（配合 gops `prj update` / `prj backup` / `prj restore`）：
  `sys-prj.yml` 补上两节——
  - `preserve:` 现场态（`.env` / `configs` / `packages` / `data-plane-run` / `dev/bin`）：升级**不覆盖、也不删**；
  - `backup.restore:` 丢了要重装/换身份的那几样（网关 CA 与 admin TLS 私钥、安装脚本签名私钥、
    网关 store 库、`wist-gateway.toml` / `wist-gateway.value.json`、web CA），`backup.rebuild:` 只收 `packages`。

  现场价值：换版本用 `gops prj update`（包内覆盖、身份材料与运行态不碰）；备份与还原用
  `gops prj backup` / `prj restore`，含清单 + sha256 并点名私钥。`configs/gateway/state/logs/`（约 11 GB/天）
  与 `data-plane-run/` **不在任何备份档**：不收、不碰。

### 变更

- **前端镜像跟进 `v0.1.10-alpha`**（取数失败优先透出服务端正文，不再一律说“服务未启动”）。

## [0.1.16-alpha] - 2026-10-01

### 变更

- **前端页面的证书改成「CA + 由它签的叶」**（原来是一张自签叶）。自签叶不能被当作 CA 信任，
  浏览器只给“按站点例外”——而例外按证书绑定，**证书一换（换域名 / 到期重签 / 重建 configs）
  就失效**，于是又弹一次安全警告。改后只需把 **CA 导入一次**，之后它签的叶浏览器自动接受，
  换叶零动作。`gops sys localize` 会打印该导入哪一份 CA（路径 + 指纹）。
  - 新文件：`configs/web/tls/web-ca.crt.pem`（导入浏览器的那张）与 `web-ca.key.pem`
    （0600，只在本机保管；**丢了 = 换锚 = 每台浏览器都要重新导入**）。
  - 幂等：CA **只建一次、绝不重生成**；叶仅在「缺失 / 与当前 CA 不对应 / SAN 缺当前域名」时重签。
  - 可用 `WEB_CA_CRT` / `WEB_CA_KEY` 复用**外部 CA**（已有 CA，或 KMS/HSM 导出的）。
  - 同时修掉一个潜伏问题：以前 localize 用 `test -f web-tls.crt.pem || …` 短路，
    **改了 `WEB_DOMAIN` 不会重签**（叶的 SAN 里一直没有新域名，浏览器报域名不匹配）；
    现在由脚本自己判断，换域名会正确重签。

## [0.1.15-alpha] - 2026-10-01

### 修复

- **交付出去的栈不再“验签默默关闭”**。知识库内容包的验签公钥以前只从“同级 wist-knowledge 仓”找，
  而交付物里**没有**同级仓 —— 于是现场跑 `localize` 永远找不到公钥，网关静默变成不验签（只记
  sha256）。现在公钥**随栈入库**（`sys/keys/knowledge-signing.pub.pem`），localize 就地取材；
  `KNOWLEDGE_SIGNING_PUBKEY` 仍可覆盖（现场换键），同级仓那份留作开发便利。
  随包的那把与发布制品对过：摘要一致 + Ed25519 验签通过（指纹 `502d6b90…`），
  且 localize 会打印**来源与指纹** —— 换错/漂移一眼可见。
- **本地 `gops sys package --full` 不再可能把身份材料打进去**：`sys-prj.yml` 加 `ignore:` ——
  `configs/`（现场生成的 CA / TLS / 安装脚本签名**私钥**与 store 库）、`data-plane-run/`
  （引擎运行态）、`dev/bin/`（~92M 本地二进制）。默认模式本来就只收 git 入库文件，这条是护栏；
  CI 的交付包走 `git archive`，不受影响。

## [0.1.14-alpha] - 2026-10-01

### 新增

- **出厂自带一个初始知识库内容包，装上就有内容**。`gops sys localize` 会从 `wist-knowledge`
  的发布制品拉一份包（`KNOWLEDGE_PKG_URL`）并解开到网关了 **启动期知识源**目录；网关在
  管理面还没激活过任何包时就直接用它。以前新装/重置库后网关是“空载”的（不产系统类型建议、
  不产用途建议），要人工去「知识库」页录入一次；现在不必。管理面一旦切了可用的包，包就接管。
  离线/不需要时把 `KNOWLEDGE_PKG_URL` 置空即可跳过（`values/value.yml` 里改，不用动模板）。
- 包**升级**只需改 `KNOWLEDGE_PKG_URL` 里的版本 —— 文件名随版本变，不会复用上一版；
  解开时目录先清空再解，不会留旧文件。

### 变更

- **镜像 tag 跟进**：网关 `v0.1.12-alpha`（知识库来源改为按优先级解析、坏包不再阻止启动、
  新增 `[knowledge] source_dir` 与启动来源日志）、前端 `v0.1.9-alpha`（「知识库」页把
  “出厂初始包”与“过渡态”分开说）。
- `[knowledge]` 段从“配了验签公钥才渲染”改为**总是渲染**，同时给出 `source_dir`；
  两者各管一头，都不配也不会出错。

## [0.1.13-alpha] - 2026-10-01

### 变更

- **镜像 tag 跟进**：网关 `v0.1.11-alpha`（新增数据面上送的**部署级启用开关**）、
  前端 `v0.1.8-alpha`（开放该开关与上送地址的录入）。两者都是给“新装的机器什么也干不了”
  那个问题的：现在不必先逐台派工，网关侧一开关就能让所有 Agent 开始上送。
- **单实例保障（发布态）**：`docker-compose.yml` 给四个服务钉上**固定 `container_name`**。
  默认名字里带**项目名**（默认取目录名），两份同名目录的栈会共用同一批容器名 —— 第二个 `up`
  不报错，而是静默接管第一个的容器（“停了却还在跑”就是这么来的）。钉死后第二个栈当场报名字冲突。
  这是“一个操作系统上只允许一套本栈”的发布态那一半（容器内还有网关自己的锁）。
- **网关查询观测后端的地址参数化**（`VICTORIA_METRICS_URL`）：默认仍是容器服务名
  `http://victoria-metrics:8428`；网关跑在**宿主**的开发态需在 `values/` 里覆盖成宿主可达地址，
  否则「数据采集」页会 502（宿主进程解析不到 compose 服务名），而地址其实配得好好的。
- **开发态脚本整理**（`dev/`）：网关跑在宿主时补上“443 → 网关端口”的那一跳转发
  （发布态由 docker 提供），`agentd` 按默认端口即可连上；本地开发说明同步更新。

### 修复

- **`scripts/init-knowledge-signing.sh` 缺少可执行位**：`gops sys localize` 会以
  `Permission denied（exit 126）` 当场失败，从而**整套配置生成都跑不下去**（v0.1.12-alpha 起的
  问题）。已补上可执行位，并实测 `gops sys localize` 从头到底通过。

## [0.1.12-alpha] - 2026-09-29

### 变更

- **启用 agent 客户端证书（mTLS）**：`scripts/init-gateway.sh` 现在会生成一把**独立的 agent CA**
  （`state/agent-ca.crt.pem` / `agent-ca.key.pem`，`CN=Wist Agent CA`），网关配置模板声明
  `agent.agent_ca_cert_file` / `agent_ca_key_file`。效果：**新装/重装的 Agent 注册时即用本地 CSR
  换到客户端证书**，于是**网关换库/丢库后 agent 能自动重建身份**（网关按证书重建登记）—— 否则只能
  人工逐个重新注册。agent CA 与网关 CA 分开两把，且都会随 `backup-gateway.sh` /`restore-gateway.sh` /
  `promote-dev-identity.sh` 一并带走（同一份身份材料）。
- 镜像顶版：网关 **`v0.1.9-alpha`**（新装 Agent 的注册材料改申请客户端证书）。
- 宿主端口：网关对外端口由 3000 改为 **443**（`GATEWAY_PORT`）。

### 升级注意

- 首次 `gops sys localize` 会新建 agent CA（已存在则复用，**绝不重生成**）——它必须与网关 CA **一起备份**；
  丢了 = 之后丢库的 agent 无法自动重建。
- 已在跑的 bearer-only Agent 不会追溯获得证书，需要重新注册（`wist-agentd enroll --force --token <t>`）一次。
- `GATEWAY_TAG` 已指到 `v0.1.9-alpha`：先 `gops sys download` 再 `gops sys start`。

## [0.1.11-alpha] - 2026-09-29

### 变更

- `.gitignore`：把 `gops sys package` 生成的 **交付锁 `deliver.lock`** 纳入忽略。它是每次打包重生的记录
  （version + generated_at + merged_vars/values 的哈希），而且 package 会自己把它塞进交付包里 ——
  入库只会多一份“写着旧版本号 + 旧哈希”的会漂移文件。

## [0.1.10-alpha] - 2026-09-29

### 变更

- **现场值收敛到一处 `values/value.yml`（入库）**：域名、宿主端口等改这里，跑**一条命令 `gops sys localize`**
  即生效 —— 不再需要 `gops sys update`，也不必动 `sys/merged_vars.yml`；覆盖值会在同一次 localize 内
  一致地进入 `.env`、渲染出的配置（nginx / 网关 toml）与证书 SAN。`sys/setting/vars.yml` 退回**产品默认值**
  （域名默认换成占位），只有碰它才需要 `update` 并把 `sys/merged_vars.yml` 一起提交。
- 文档：`README.md`「变量与本地化」改成这条规则，并写清「改了 `vars.yml` 却没生效」的原因
  （`localize` 不重解析变量，`sys/merged_vars.yml` 在即视为已解析）。

### 修复

- `.gitignore`：同类运行目录的副本（`configs_x/` 等）一并忽略 —— 它们同样含 CA 私钥与 store，别误提交。

## [0.1.9-alpha] - 2026-09-29

### 变更

- 镜像顶版：网关 `v0.1.8-alpha`、前端 `v0.1.7-alpha`。两版带来的变化：
  - 网关：新装 Agent 的**上送目标由部署配置派生**（与网关对外地址同域 + 数据面端口），
    待命期就会把进程列表等事实摘要推上去，派活即开始上送 —— **不必再人工录地址**（录过的仍优先）。
  - 前端：「Gateway 初始化」页改名「Gateway 信息」（`/gateway-info`）并改为只读；去掉控制中心页。
- 安装包改为**只在管理面录入**（`scripts/import-package.sh --set` 或界面「安装包」页）：
  `agent.package_file` 已从配置里删除，不再有「配置里的内置包」这条退路。

### 升级注意

- 新渲染出来的配置（不再含 `agent.package_file`）**不能配 0.1.7 及更早的网关镜像**：
  旧版认这个键为必填，会以 `missing field` 拒绝启动。顺序是**先顶镜像 tag、再 `gops sys localize`**
  —— 本次 tag 已顶好，本地跑过 `gops sys update && gops sys localize` 后即一致。
- 开发态不再自动把本仓 agentd 二进制写进网关配置：要发安装命令时，在「安装包」页录一次它的宿主路径即可（录入会落库，不必每次重启再录）。

## [0.1.8-alpha] - 2026-09-29

### 变更

- 网关镜像顶到 `v0.1.7-alpha`——该版起「内置 agent 安装包」缺失或为空**不再阻断网关启动**，只让安装包分发不可用（需要它的端点被调用时才明确报错）。
- 文档：纠正「`agent.package_file` 指向的文件必须存在」的旧说法。

## [0.1.7-alpha] - 2026-09-29

### 新增

- **一步接管开发态网关**：`scripts/promote-dev-identity.sh` —— 把开发态的**身份 + 管理面状态（SQLite 库）**
  搬成发布态的（只搬文件、**不碰容器**）。库里存着 agent 的凭据，只搬身份不搬库，老 agent 会 401。

### 变更

- `scripts/restore-gateway.sh` 增加恢复范围：`--pem-only`（只身份 PEM）/ `--no-config`（身份 PEM + 库，配置保留目标自己的）。
- 网关 CA 文件统一为 `state/gateway-ca.*`（开发态与发布态**同名**，便于直接对拷）；旧的 `dev-ca.*` 首次运行自动改名迁移（内容/锚不变）。
- 镜像 tag 刷新：VictoriaMetrics → `v1.153.0`、warp-parse → `0.27.1-alpha`（两者均与 `data-plane/`、上游镜像对齐）。

## [0.1.6-alpha] - 2026-09-29

### 新增

- **网关身份备份 / 恢复**：新增 `scripts/backup-gateway.sh`（分 `rebuild` 可重建级 / `restore` 可还原级）与
  `scripts/restore-gateway.sh`。在新机器上用备份即可把网关重建起来，持有效证书的 agent 会自动回连，无需逐台重装。
- **一键切域名**：新增 `dev/setup-domain.sh` —— 换域名只重签叶证书、不动信任锚，agent 无感。

### 变更

- 系统定义收敛到 `sys/`（由 `gops sys` 统一管理）：`docker-compose.yml`、变量（`sys/setting/vars.yml`）、
  配置模板（`sys/configs/`）；部署时经 `gops sys localize` 渲染出运行配置，`configs/` 只放现场生成物。
- 开发态起停收敛为单一入口 `dev/svc.sh`（`start|stop|status`，组件 `vm|wparse|web|gateway`）。
- wparse 运行态拆为两个挂载（输出 `/data/data`、状态 `/data/.run`），不再在宿主运行目录里留下空白挂载点。
- 数据面内置「agent 日志上送网关」的 sink，采集面 OML/WPL 随之入库。
- 网关 / 前端镜像顶到 `v0.1.6-alpha`。
