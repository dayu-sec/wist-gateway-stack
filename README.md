# wist-gateway-stack

`wist-gateway`（控制面）+ `wist-gateway-web`（前端）+ `WarpParse`（数据平台）+ 观测的一站式编排。

本仓**只做编排**：网关的镜像/二进制制品来自 [`wist-gateway`](https://github.com/dayu-sec/wist-gateway) 仓的 release 流水线，这里引用它们并负责把它们连起来跑。

## 运行方式

- **发布态**：Docker 编排（gops 系统，`kind: docker-compose`），`gops run start` 拉起整个栈 —— 变量定义与本地化见「发布态」。
- **开发调试**：不重建镜像；宿主侧编译后把产物替换进运行中的容器（见 `wist-stack-layout` skill §9）。

`sys/data-plane/` 是 wparse 业务配置唯一源（发布态只读挂载），环境差异（VictoriaMetrics 地址）通过 `WPARSE_VM_ENDPOINT` 注入，不产生配置漂移；运行态落 `data-plane-run/data`（`WPARSE_RUN_DATA`）与 `data-plane-run/.run`（`WPARSE_RUN_STATE`）。

### 配置与运行态：谁分、谁不分

一条判据：**这份东西「每个环境是否不同」**。

- **`configs/` —— 每部署一份**：发布态 `configs/*` 里是**每环境不同**的量
  （`admin_api_token`、`public_base_url`、`victoria_metrics_url`、`[content]` …）且含**密钥**，
  **绝不入库**。
- **`identity/` —— 不分开（dev/prod 共用一份）**：站点身份（CA / 证书 / 私钥 / 对外域名）是**站点级**的，
  已从资源树里拆出来放**栈根** `identity/gateway/{public,private}`（数据面独立服务端证书在 `identity/data-plane/{public,private}`、wparse 管理面在 `identity/wparse-admin/{public,private}`，前端那份是 `identity/web/{public,private}`）——
  这样换域名 / 重签叶证书只动**一处**，两边看到的是同一张 CA 与信任锚。配置里按相对配置目录的
  `identity/public|private/…` 引用它。
- **`sys/data-plane/` —— 不用分开**：`sys/data-plane/{conf,connectors,models,topology}` 是 warp-parse 的
  **业务配置（只读种子）**，发布态只读挂载；站点本地覆盖层
  `sys/data-plane/wparse.local.toml`（管理面）同样随种子交付，但**不在** `conf/` 里。环境差异靠
  `WPARSE_VM_ENDPOINT` / `WPARSE_GATEWAY_ENDPOINT` 注入，不复制配置、也就不产生漂移。

运行态不是配置：网关 `configs/gateway/state`（每部署一份的 **store 库** —— 证书 / 私钥已在共享身份
`identity/` 里）；wparse `data-plane-run/{data,.run}`。

## 组件

| 服务 | 作用 | 端口（宿主:容器） | 镜像来源 |
|---|---|---|---|
| `gateway` | 控制面后端（HTTPS API，rustls） | `${GATEWAY_PORT}:3000` | `dy-sec.tencentcloudcr.com/cloud/wist-gateway` |
| `web` | 前端入口（nginx：TLS + 静态 + `/api` 反代） | `${WEB_PORT}:443`（HTTPS） | `dy-sec.tencentcloudcr.com/cloud/wist-gateway-web` |
| `wparse` | 数据平台 ELT 引擎 | `${WPARSE_PORT}:9000`（数据面明文过渡入口）<br>`${WPARSE_TLS_PORT}:9443`（数据面 TLS + mTLS 入口）<br>`${WPARSE_SYSLOG_TCP_PORT}:1514/tcp`（syslog TCP 采集）<br>`${WPARSE_SYSLOG_UDP_PORT}:1514/udp`（syslog UDP 采集）<br>`127.0.0.1:${WPARSE_ADMIN_PORT}:19090`（本机管理面） | 上游 `ghcr.io/wp-labs/warp-parse`（变量 `WARP_SPC` + `WPARSE_TAG`） |
| `victoria-metrics` | 指标存储 | `127.0.0.1:${VM_PORT}:8428`（仅本机） | `victoriametrics/victoria-metrics` |
| `wist-light-ctrl` | 办公灯塔控制面（internal vantage）：向中心拉测试许可 + agent mTLS 认领 | `${LIGHT_API_BIND_IP}:${LIGHT_API_HOST_PORT}:19500` | `wist-light-ctrl`（变量 `LIGHT_TAG`） |

> **镜像两处源**：两个发布流水线都双推 —— `ghcr.io/dayu-sec/*`（境外）与 `dy-sec.tencentcloudcr.com/cloud/*`（腾讯云 TCR，国内快）。compose 里的镜像源与 tag 都是变量：改**产品默认**改 `sys/setting/vars.yml`（默认 TCR），改**本环境用什么**改 `values/value.yml`（推荐，一条命令生效，见「变量与本地化」）。
>
> **wparse 不同**：它是**上游镜像**（默认 `ghcr.io/wp-labs/warp-parse`）—— 拉不到 ghcr.io 的环境把 `WARP_SPC` 指向 `dy-sec.tencentcloudcr.com/cloud`（本项目发布时会把同版本同步一份到 TCR；换其它版本仍需先同步）即可，`WPARSE_TAG` 不变。它还与 `sys/data-plane/` **强耦合**：引擎版本一变，`conf/connectors/models/topology` 的 schema 可能跟着变，所以 `WPARSE_TAG` 必须钉版本（当前 `0.44.1-alpha`），升级时**连同 `sys/data-plane/` 一起升**。
>
> **办公灯塔（`wist-light-ctrl`）**：随本栈集成的 `internal` vantage（与 `wist-light-stack`
> 的共享互联网灯塔同镜像；`kind` / `vantage_id` / 中心地址均固定推导，没有部署变量）。
> 办公灯塔启用/关闭是网关运行态开关，在控制台「节点配置」页切换（默认开启，热生效）。
> 控制台已并入 gateway-web 的「灯塔探测」页：
> 探测记录由网关管理面 `GET /api/v1/admin/light/probe-records` 代理到镜像内 ctrl 的明文只读面（19501，不发布宿主端口），
> 与其它管理面同一套鉴权（`admin_token`）。它只**出站**向中心拉测试许可（复用本栈
> gwlinkd 节点身份：`identity/light/center-credential.json` 由 `scripts/init-light.sh` 从
> `identity/gwlinkd/credential.json` 投影），入站只服务 agentd 的 mTLS 认领（信任锚 = 本栈 `agent-ca.crt.pem`，
> 服务端叶由网关 CA 签发，agentd 信任根与网关一致）。配置与身份渲染/投影在 `localize` 的 ①d 完成；
> `identity/gwlinkd/credential.json` 需 gwlinkd 写成「身份目录属组可读（0640）」（否则部署账号读不到、无法投影，
> localize 会告警但不停栈，灯塔进程会重试到投影就绪）。
>
> **挂载约定**（镜像里 `/data` 属非 root 用户 `wparse`(uid 999)）：`sys/data-plane/` 是**只读种子**，
> 启动时由镜像内的 `wpadm init --work-root /data --seed /seed`（warp-parse ≥ `0.43.0-alpha`）初始化可写工作根 `${WPARSE_RUN_WORK} → /data`：
> 受管顶层目录 `conf`、`models`、`topology`、`connectors` 与 `[project_remote]` 共用同一份清单，
> 仅当目标目录不存在时才从种子整目录初始化。已有目录即使为空也不补文件、不刷新内容。整目录被删除后，下次启动会恢复该目录的栈默认内容；
> 父目录（如 `topology` / `connectors`）存在时，其内部缺失的子目录（如 `topology/sinks`）不会单独补回。
> 内容更新由 `[project_remote]` 远程发布整体覆盖。纯种子站点升级时，已有目录不会自动获得发布包中的新增文件或内容更新。
> 根目录的 `wparse.local.toml` 仅在文件缺失时从种子复制，远程发布不会替换它。输出 `${WPARSE_RUN_DATA} → /data/data`。
> 运行态 `${WPARSE_RUN_STATE}` 只作为**一次性种子**复制进命名卷 `wist-gateway-stack-wparse-run`
> （`/data/.run`）—— 因为 admin token 必须是 0600，而 `gops sys perms` 会把 bind 文件改成 0660。
> **Linux 部署要保证 `data-plane-run/work` 与 `data-plane-run/data` 对 uid 999 可写**
> （`gops sys perms --apply` 会从 compose 派生并对齐；也可手工 `sudo chown -R 999:999 data-plane-run/work`）。
> ⚠ 手工 chown 时**不要**改成部署账号（0.2.12 之前的入口用 `cp -a` 补种子，要求 `conf/connectors/models/topology` 属主是容器用户）。
>
> **网关侧只读复用同一份工作根**：`gateway` 容器把 `${WPARSE_RUN_WORK}` 只读挂到 `/data-plane`
> （`[data_plane] work_dir = "/data-plane"`），只用于管理面「数据采集 → 配置与规则」页面浏览
> `conf / topology / connectors / models` 与 `wparse.local.toml`；可浏览范围由网关白名单收窄，
> `identity/`、`data/`、`.run/` 不在其中。只读挂载不改变属主，`gops sys perms` 按只读口径
> （文件 0640 / 目录 2750）对齐即可。
>
> **输出目录单独挂到 `/data-plane/data`**：`${WPARSE_RUN_DATA}` 只读挂进 gateway 容器，
> 管理面「采集日志」页按 wparse 的布局 `work_root/data/out_dat` tail 文本输出
> （`*.log` / `*.json` / `*.jsonl` 等）。输出目录不在配置浏览白名单里，走独立的
> 输出 tail 接口（仍是只读 + 白名单 + 禁符号链接）。
>
> **一次性调查报告目录**（`INVESTIGATION_REPORT_DIR`，缺省 `data/out_dat`）：
> 只渲染网关的 `[investigations] report_dir`。数据面**不再单独开目录**：
> `agent_ivsrep.toml` 不写 `base`，报告跟其它输出一起落连接器的默认 `./data/out_dat/`
> （与 raw / parsed / ignore 同目录）。
> **两侧必须同步**：换回单独目录时 wp-infra 要把 `base` 加回去，并把这个变量一起改；
> 只改一边的现场表现是「agentd 说发了、调查页一帧报告都没有」。
> `out_dat` 是混放目录，网关读取端按「报告文件优先」排序（网关 ≥ `0.34.1-alpha`），
> 否则报告会被日志 JSON 挤掉文件数 / 字节预算。
>
> **单实例保障**（同一 work root 只能一个引擎；引擎自身没有这层保护）：容器 entrypoint 先用
> `flock --verbose -n -E 75 -F /data/.run/.wparse.lock` 持锁，再把引擎交给 PID 1（`-F` 不 fork，所以
> `docker stop` 的 SIGTERM 直达引擎、能优雅退出；拿不到锁时日志 `flock: failed to get lock`、容器 `Exited (75)`）。
> 宿主进程启动 wparse 时用**同一位置**的锁（`<work-root>/.run/.wparse.lock`）并额外用
> `docker ps --filter volume=<work-root>` 探测容器。已知边界：macOS 上容器与宿主**不共享** flock
> （work root 是 virtiofs），因此只做到“宿主能发现容器”；反方向靠**运行态目录隔离**（两者默认就不在同一处），
> Linux 上同一内核同一 inode，flock 天然共享。
>
> 这层包装是**绕上游**：引擎本该自己持锁。已提 [wp-labs/warp-parse#365](https://github.com/wp-labs/warp-parse/issues/365)——
> 上游实现单实例保护后，container entrypoint 与 dev 脚本里的锁都可以去掉。
>
> **改了 `sys/setting/vars.yml` 却没生效？** 先看有没有跑 `gops sys update`（`localize` 不重解析它，见「变量与本地化」）。
> 另：`gops 1.3.0` 起 `values/sys_value.yml` 的语义是「覆盖层（注释模板）」，基线是 `sys/merged_vars.yml`；**旧版 gops 留下的全量快照会把所有默认值钉死**。遇到就重生一份：
>
> ```bash
> rm values/sys_value.yml && gops sys update && gops sys localize   # 重生为注释模板；需要覆盖再取消注释
> ```

只接 `victoria-metrics`，不接 `victoria-logs`、`wp-monitor`。

> **端口口径**：网关那侧 **HTTPS**（宿主 `443` → 容器 `3000`，**agentd 直连**，不经代理）；前端那侧 `8443:443`，nginx **自己终止 TLS**（证书是**页面自己的**，`scripts/init-web-tls.sh` 生成），入口 `https://<host>:8443`。两个入口各自独立：页面 nginx 只把浏览器的 `/api` 反代回网关，agentd 直接走网关端口。
>
> **数据面入口**：有两条同帧格式、同路由的入口 —— 控制面 `443` 是另一条独立通道。
> - **`9443`（`${WPARSE_TLS_PORT}`，source `tcp_tls`）**：TLS + mTLS，服务端用独立的 `identity/data-plane` 叶证书（**SAN 只含 `wparse`**，不含站点域名，数据面私钥泄露不能冒充控制面），客户端证书由 `agent CA` 校验；agentd 按 `wparse` 做 SNI/主机名校验，同栈 harvest 用 bootstrap 换来的 agent CA 证书走这里。
> - **`9000`（`${WPARSE_PORT}`，source `tcp_1`）**：明文过渡入口，保留给尚未升级的旧 agentd / 旧客户端；机队切换完成后可下线。
>
> agent 用的上送地址由网关管理面下发（`/api/v1/admin/agent/uplink`），要与实际入口一致。
>
> **syslog 采集入口**：设备/中间件直接发的裸 syslog（RFC3164/5424）可用 **TCP 与 UDP 两种传输**，容器内都监听 `1514`（协议不同、同号不冲突）：
> `TCP` → `${WPARSE_SYSLOG_TCP_PORT}:1514/tcp`（source `syslog_tcp_1`），`UDP` → `${WPARSE_SYSLOG_UDP_PORT}:1514/udp`（source `syslog_udp_1`），宿主默认都是 `1514`。**只发布端口不配 source 不会出数**。
> 两个入口**同号也必须同语义**：`syslog_tcp_1` / `syslog_udp_1` 都显式 `header_mode = "keep"`，保留 `<pri>`/RFC5424 头，裸 syslog 规则才匹配得上。一边 keep、一边 skip 的话，同一条报文走 UDP 能解析、走 TCP 只进 `miss.dat`，看起来就像“同端口冲突”。需要“只要 body”（例如 rsyslog 转 JSON）请另开专用 source 与端口，不要改这两个。
> 为什么不用标准 `514`：容器里 wparse 以 `999` 运行、绑不了 <1024，宿主 `514` 也常被 rsyslog 占用、rootless Docker 更发布不了特权端口。设备只能发 `514` 时，在 `values/value.yml` 把对应宿主端口改成 `514`（容器内仍 `1514`；要求宿主端口空闲、daemon 能绑）。
> 其余常见替代口：`5514`、`5140`（避冲突时用），`6514/tcp` 是 syslog over TLS（非裸 TCP）。

## 部署模式（Gateway 多模式）

Gateway 支持两种部署模式（自建模式 / 平台模式），**安装时确定**，写入网关配置文件 `configs/gateway/wist-gateway.toml` 的
`[deployment] mode`：

| 模式 | 值 | 管理方 | wparse infra 仓库 |
|---|---|---|---|
| 平台模式 | `platform` | 运营平台 | Center 的 `PLATFORM_INFRA_REPO_URL`（未配则回落 `WP_INFRA_REPO_URL`） |
| 自建模式 | `self`（默认） | 客户 | Center 的 `WP_INFRA_REPO_URL` |

安装方式：

- 中心脚本安装：`curl ... /api/v1/gateway/install-all?... | bash`；可在运行时加 `GATEWAY_MODE=platform bash`
  （或给 URL 加 `&mode=platform`，即平台模式），脚本把 `GATEWAY_MODE` 与对应的 `WPARSE_PROJECT_INFRA_REPO`
  写进 `values/wist-gateway-stack/sys_value.yml`，再由 `gops sys localize` 渲染进配置；
- 手工部署：在 `values/<系统名>/sys_value.yml` 里显式设置 `GATEWAY_MODE: platform|self` 后再 localize。

模式是安装事实，升级 / 重渲不应改变它；中心发布页的 `wparse-infra`（自建）与
`wparse-infra-platform`（平台模式）分别对应两种模式的 infra 仓库。

## 规则发布（WarpStation / Center）

数据面支持由 `wist-center-stack` 的 WarpStation 做规则维护、版本化与发布：

- **配置来源**：`sys/data-plane/` 是只读**种子**；容器启动时复制到 `data-plane-run/work`（可写运行根），
  之后 `[project_remote]` 从 **Center Git Proxy** 拉取 `wp-rules`（models）/ `wp-infra`（infra），
  真实地址由容器环境 `WPARSE_PROJECT_MODELS_REPO` / `WPARSE_PROJECT_INFRA_REPO` 注入。
  Gateway **不持有 CNB 凭据**；只为 `wparse` 挂载 Center CA（`GIT_SSL_CAINFO`）。
- **管理面**：配置在**项目根的 `wparse.local.toml`**（`sys/data-plane/wparse.local.toml` 随种子落到工作根），
  不在 `conf/wparse.toml` —— 否则 `project_remote` 的 infra 同步会整体替换 `conf/`，把管理面端口重置成远端模板值。
  容器内绑 `0.0.0.0:19090` + TLS（用独立的 `identity/wparse-admin` 叶证书，SAN 仅 `127.0.0.1`/`localhost`，
  **不挂网关控制面的 admin-tls** —— 否则 wparse 被攻破就能拿到控制面服务端私钥）；数据面 `9443` 用独立的
  `identity/data-plane` 叶证书/私钥（SAN 只含 `wparse`，只挂进 wparse）。
  宿主**只发布** `127.0.0.1:${WPARSE_ADMIN_PORT}:19090`，由本机 `gwlinkd` 调用。
  **不要**改成 `0.0.0.0:19090:19090`。
  TLS **不能关**：WarpParse 硬校验 `non-loopback admin_api.bind '<bind>' requires admin_api.tls.enabled=true`；
  而容器内绑回环后宿主又访问不到（bridge 网络），所以没有“HTTP 也能通”的方案。
- **admin token**：`scripts/init-wparse-admin.sh` 生成宿主侧
  `data-plane-run/.run/admin_api.token.host`（0600，gwlinkd 读）；`wparse-run-init` 在容器内
  以 999 身份复制到命名卷并 `chmod 600`（WarpParse 要求 owner-only）。
- **上线顺序**：两个 CNB 仓库需先有 baseline 内容（models/ 与 conf/topology/connectors/），
  再让 Gateway 以 `project_remote.enabled = true` 启动；远端为空时 wparse 会因
  `load ... route confs` 起不来。
- **排障**：`./scripts/show-wparse-state.sh` 对比 `remote-models` / `remote-infra` 的克隆
  （origin / state / HEAD / tag）与工作目录（`models` / `conf` / `topology` / `connectors`）是否逐文件一致；
  `--raw` 打状态文件原文，`--logs 50` 看发布日志，`--copy DIR` 把克隆导出给宿主 git / IDE。
  git 克隆在**命名卷**（`wist-gateway-stack-wparse-run`）里，不在 `data-plane-run/` 下。

> 完整设计与安全约束见 `wist-design/doc/design/center/warpstation-rule-publishing.md`。

## 目录

```
wist-gateway-stack/
  sys-prj.yml               # gops 项目描述
  sys/                      # gops 系统定义（声明文件；随库入库/交付）
    docker-compose.yml      # 发布态：Docker 编排（易变量用 ${VAR} 占位；gops 1.3.3+ 默认在 sys/ 查找）
    sys_model.yml           # kind: docker-compose（gops run 据此分发到 docker compose）
    setting/vars.yml        # 系统变量定义（改默认值改这里）
    resolved_vars.yml       # 生成：gops sys update
    workflows/operators.gxl # 系统运维流程（**本地定义**，不引外部 ops-gxl；含 localize 阶段扩展点）
    configs/
      web/nginx.conf.tpl    # 前端站点配置模板（localize 渲染出 configs/web/nginx.conf，注入 WEB_DOMAIN）
      gateway/wist-gateway.toml.tpl   # 网关配置模板（gx.tpl 渲染出 configs/gateway/wist-gateway.toml）
      gwlinkd/gwlinkd.toml.tpl        # gwlinkd（宿主侧常驻）配置模板（渲染出 configs/gwlinkd/gwlinkd.toml）
      light/wist-light-ctrl.toml.tpl  # 办公灯塔 ctrl 配置模板（渲染出 configs/light/wist-light-ctrl.toml）
    data-plane/               # wparse 工程（只读种子）：配置的唯一源（conf/connectors/models/topology + wparse.local.toml）
      conf/ connectors/ topology/ models/
      wparse.local.toml       # 站点本地覆盖层（admin_api）；在 conf/ 外，project_remote 不替换
  data-plane-run/           # wparse 运行态根：data/ + .run/ + work/（都不入 git）
  dev/                      # 开发辅助：一次性工具、本地二进制、回归测试
    setup-domain.sh         # 按需：切域名（建/复用 dev CA + 签叶证书 + 改配置）
    bin/                    # wparse 本地二进制
  identity/                 # **站点身份（dev/prod 共用一份）**：CA / 证书 / 私钥 / 对外域名；不入 git / 不入包
    gateway/{public,private}/  # 网关：CA、叶证书、agent CA、私钥（私）、wist-gateway-pub.toml（公）
    web/{public,private}/      # 前端（浏览器）侧：web CA + 叶证书（公）、CA 私钥（私）
  configs/                  # 运行期资源（现场生成，不入 git / 不入包）
    gateway/                # 发布态：wist-gateway.toml（由模板渲染）+ wist-gateway.value.json + state/（**只剩 store 库**）
    web/                    # 发布态：nginx.conf（由模板渲染）+ nginx.value.json
  packages/                 # 安装包投放目录（宿主；只读挂到网关 /packages；不入 git）
  scripts/                  # 发布态初始化脚本
    init-gateway.sh         # 网关 CA/叶证书/渲染值（幂等；由 localize 阶段流程调用）
    init-web-tls.sh         # 前端站点 TLS 证书（幂等）
    init-web-conf.sh        # 前端站点配置的渲染值 configs/web/nginx.value.json（幂等；域名取 WEB_DOMAIN）
    import-package.sh       # 导入 agent 安装包到 packages/（--set 可顺手设为分发来源）
    import-knowledge.sh     # 导入知识库内容包到 packages/（连 `.sig` 旁文件一起；--set 录入、--activate 当场生效）
    init-knowledge-signing.sh # （可选）放置知识库验签公钥；给了就**强制验签**内容包
    backup-gateway.sh       # 备份网关**身份与配置**（两级 --level）；数据库与历史不用备（见「备份与恢复」）
    restore-gateway.sh      # 从备份恢复（新机器重建）；库/历史不需要恢复
    clear-runtime-history.sh # 清理运行历史（数据面输出 / 日志 / 指标 / 历史安装包 / 采集历史）；默认 dry-run，--apply 走 gops 停/起栈
  .github/workflows/release.yml     # 打包发布（见「制品包」）
  README.md
```

> **数据目录**：运行态挂 `configs/gateway/`（`victoria_metrics_url`、`public_base_url`、是否装 `[content]` 等每环境不同的量，含密钥）。它是 `wist-gateway.toml` + `state/`（**现只剩 store 库**），与运行期临时目录分离，清 `.run` 不会丢 agents 注册表。**证书 / 私钥 / 信任锚不在这里**，而在栈根 `identity/gateway/{public,private}`（见上「谁分、谁不分」）。发布态通过 `sys/docker-compose.yml` 把 `configs/gateway` **按语义拆开**挂进容器：`wist-gateway.toml`、`knowledge/` 只读，`state/`（store 库 / agent 日志 / 安装包与知识库副本）、`logs/`（进程日志）**各自**读写挂到 `/config/...`；`./identity/gateway` 只读挂到 `/config/identity`。

> **持久化**：网关把 Agent 注册表与注册 Token 存在内嵌 SQLite 库里（默认 `configs/gateway/state/wist-gateway.db`，即已挂载的卷内），**不需要额外容器或端口**，compose 无需改动；schema 在启动时自动迁移。**这个库不用备份**：库丢了，持有效客户端证书的 agent 会在重连时自动重新登记（mTLS 自愈）——真正不可再生的只有 PEM（见「备份与恢复」）。若将来要多副本负载均衡，需换成共享数据库（网关支持用 `WIST_GATEWAY_DATABASE_URL` 指定 DSN，当前实现只支持 `sqlite:`）。

## 发布态（经 gops 管理）

本栈是一个 gops 系统（`sys/sys_model.yml` 里 `kind: docker-compose`），起停走 `gops run`，它分发到对应的 `docker compose` 子命令：

### 前置：主机要求

| 项 | 要求 | 怎么验 |
|---|---|---|
| Docker + Compose V2 | `docker compose` 是 **CLI 插件**；只有老的 `docker-compose` v1 不够 | `docker compose version` 能打印 `v2.x` |
| gops | **必须 ≥ 2.7**（权限对齐由 `gops sys perms` 提供；旧版没有该子命令） | `gops -V` |
| gx | **≥ 0.14**（`localize` 阶段流程；缺失时 `localize` 只写 `.env`，权限 `--apply` 也不会执行） | `gx -V` |
| 执行账号 | 普通账号 + **已加入 `docker` 组**（等价于本机高权限，按安全要求评估）；部署目录由它拥有 | `id -nG`（输出里应含 `docker`） |
| 容器组 | 部署账号**已在容器 gid（`999`）组里** —— `gops sys perms --apply` 只 `chmod`/`chgrp`、不改属主、不提权，不在组里会整片挂载一起报 `Operation not permitted`（见「权限与运行身份」） | `id -G`（输出里应含 `999`）；或 `./scripts/check-stack.sh --only prereq`（`prereq.container_gid`） |
| 端口 | 宿主 `443`（网关，agentd 直连）、`8443`（页面）、`9000`（数据面明文过渡）、`9443`（数据面 TLS + mTLS）、`1514/tcp` + `1514/udp`（syslog 采集）、`127.0.0.1:18429`（指标，仅本机）、`19600`（办公灯塔 API，agentd 关联）、`127.0.0.1:19643`（办公灯塔控制台，仅本机） | 见 `sys/setting/vars.yml` |

> 为什么必须 Compose V2：`gops run` 固定发 `docker compose …`，**没有 v1 回退**。缺插件时报的是
> `unknown shorthand flag: 'f' in -f`（docker 认不出 `compose`，就继续把后面的 `-f` 当自己的全局选项），
> 很误导。Ubuntu 上装 `docker-compose-v2`（或 Docker 官方源的 `docker-compose-plugin`）即可。

| 命令 | 实际执行 |
|---|---|
| `gops run download` | `docker compose pull` |
| `gops run install` | `docker compose create` |
| `gops run start` | `docker compose up -d` |
| `gops run stop` | `docker compose stop` |
| `gops run uninstall` | `docker compose down` |
| `gops run status` | `docker compose ps` |
| `gops run diagnose` | `docker compose config` |

### 变量与本地化

**一条规则：现场值只写 `values/value.yml`（入库），改完跑 `gops sys localize` 即生效** ——
不需要 `update`，也不用动 `sys/merged_vars.yml`。覆盖值会在同一次 localize 内一致地进入
`.env`、渲染出的配置（nginx / 网关 toml）与证书 SAN。

```bash
vim values/value.yml      # 改域名 / 宿主端口等现场值（已跟踪，不忽略）
gops sys localize         # 一条命令：渲染配置 + 导出 .env（compose 读它）
```

`sys/setting/vars.yml` 是**产品默认值**（随仓走的基线），现场一般**不用碰**。确实要改产品默认时：

```bash
gops sys update           # 解析 vars.yml → sys/merged_vars.yml（入库，要一起提交）
gops sys localize
```

> 为什么区分：`localize` **不会**重新解析 `vars.yml`（`sys/merged_vars.yml` 在就等于「已解析」，
> 只在它缺失时才自动补跑 update）。所以改了 `vars.yml` 不跑 `update` 不生效 —— 而覆盖值是在
> localize 的合并阶段生效的，一条命令就够。

**`localize` 还会跑项目自己的阶段流程**：写完 `.env` 后，若系统定义了 `localize` 流程，`gops sys localize` 就执行 `gx run localize`（galaxy-ops ≥ 1.3.4 / galaxy-flow ≥ 0.14）。本栈把它定义在 `sys/workflows/operators.gxl`（**本地定义**，不引外部 ops-gxl），由 `_gal/work.gxl` 的 `mod main : operators` 纳入；合并后的值以**环境变量**注入该流程（用 `$(printenv XXX)` 读）。流程里做六件**幂等**的事：

1. 备料：身份材料（网关 CA / TLS 证书，写入栈根 `identity/gateway/{public,private}`）与渲染值 `configs/gateway/wist-gateway.value.json`（`scripts/init-gateway.sh`，缺什么补什么）；
2. 渲染 `configs/gateway/wist-gateway.toml`（模板在 `sys/configs/gateway/wist-gateway.toml.tpl`）；
3. 生成前端站点 TLS 证书（`scripts/init-web-tls.sh`，存在即跳过；域名取 `WEB_DOMAIN`）；
4. 写前端站点配置的**渲染值** `configs/web/nginx.value.json`（`scripts/init-web-conf.sh`；域名取 `WEB_DOMAIN`）；
5. 渲染前端站点配置 `configs/web/nginx.conf`（模板 `sys/configs/web/nginx.conf.tpl`，注入 `WEB_DOMAIN`）；
6. **宿主属主/权限对齐**（`gops sys perms --apply`，gops ≥ 2.7；见下「权限与运行身份」；非 Linux 自动跳过）。

> 第 6 步必须在 `docker compose up` **之前**：Docker 会把缺失的挂载源目录自行建成 `root:root`，
> 属主一旦是 root，之后的部署账号就写不动了（见「权限与运行身份」）。

`gops sys localize --no-flow` 可跳过该流程；未装 gx 或无该流程时静默跳过（此时权限 `--apply` 也不会执行，
但 `gops run start` 的 preflight 会拦住未对齐的启动）。

> 网关的 admin token 走密钥文件（栈根 `.wist/sec-value.yml`，键 `admin_token`，只读挂进网关容器、`WIST_GATEWAY_SEC_FILE` 指定）；该文件由 `scripts/init-gateway.sh` 生成、`.gitignore`。其它密钥如需，仍可用 `${SEC_xxx}` 占位由 `gops run start` 从 `~/.galaxy/sec_value.yml` 注入、不落盘。

> **`WP_INS_ID`（wparse ≥ 0.36.2）**：`wp_event_id` 的布局是 `秒 | 实例 | 计数器`，实例段取
> `WP_INS_ID`（`100..=1123`，默认 `100`）。它**不在栈变量里配**：中心「绑定客户」时随
> `wp_ins_id` 下发，gwlinkd 落到 wparse 工作根 `.env`；compose **刻意不注入**这个进程变量
> （wparse 的优先级是进程环境 > `.env`，注入了绑定值就不生效）。多个站点汇到同一个中心时，
> 在中心给每台网关分配互不相同的实例号。非数字 / 越界会让 wparse **启动失败**（上游有意的 fail-closed）。

### 前置：挂载文件

compose 还挂这些路径：

1. `configs/gateway/` —— 网关配置 + `wist-gateway.value.json`。**仓库不含**，由 `scripts/init-gateway.sh` 现场备料 + 模板渲染（见下 A）。compose **只挂其中四块**：`wist-gateway.toml`、`knowledge/`（只读）、`state/`、`logs/`（读写）；`wist-gateway.value.json` 是渲染源，不进容器。另有站点身份 `identity/gateway/`（证书 / 私钥 / 信任锚 / `wist-gateway-pub.toml`，由同一脚本写入**栈根**），只读挂到容器 `/config/identity`；数据面独立叶证书 `identity/data-plane/` 与 wparse 管理面证书 `identity/wparse-admin/` 只挂进 wparse。
   > `configs/gateway/` **本身不再是挂载源**：它必须由 `gops sys localize` 以**部署账号**创建。
   > **不要先 `docker compose up` 再 localize** —— Docker 会以 root 建出缺失的挂载源，而且缺失的
   > `wist-gateway.toml` 会被建成同名**目录**（之后渲染会失败）。
2. `sys/configs/web/nginx.conf.tpl` —— 前端站点配置**模板**。**仓库自带**，由 `gops sys localize` 渲染到 `configs/web/nginx.conf`（注入 `WEB_DOMAIN` → `server_name`）：443 上终止 TLS、托管前端静态产物、SPA 深链回退到 `index.html`、把 `/api` 反代到 `gateway:3000`（网关那侧是**自签 HTTPS**，已关掉证书校验）。
3. `identity/web/{public,private}/` —— 前端站点 TLS 证书/私钥（**页面自己的**，与网关分开）。用 `scripts/init-web-tls.sh <域名> identity/web` 在目标机现场生成（身份 dev/prod 共用，只读挂到 web 容器 `/certs`）。
4. `packages/`（`${PACKAGE_DIR}`）—— 安装包**投放目录**，只读挂到网关容器 `/packages`。用 `scripts/import-package.sh` 导入（见下 A）；界面「本地来源」填 **`/packages/<文件名>`**（容器读不到宿主任意路径；或改用 `https://...` URL）。
   > **发布 ②（中心下发 agent 包到网关）也走这份目录**：gwlinkd 用中心信任取到包后落到 `PACKAGE_DIR`，再把这个**同一份**以**容器路径**（`GWLINKD_AGENT_PACKAGE_CONTAINER_DIR`，即 `/packages/<文件名>`）交给网关托管。栈已把 `${PACKAGE_DIR}`（宿主）与 `/packages`（容器）由 `scripts/init-gwlinkd.sh` 渲染进 gwlinkd 配置；未配则 ② fail-closed。交付成功后 gwlinkd 按 `agent_package_drop_keep`（缺省 12）保留最新若干份。

### 权限与运行身份（Linux 必读）

两个业务镜像**固定以 `999:999` 运行**（`gateway` 镜像里的 `wist`、`wparse` 镜像里的 `wparse`；compose 里 `user:` 已显式钉死）。bind 挂载在 Linux 上**不改变属主**，所以宿主侧必须显式对齐，否则会出现下面这些稳定故障：

| 症状 | 现场表现 | 根因 |
|---|---|---|
| wparse 无限重启 | `flock: cannot open lock file /data/.run/.wparse.lock: Permission denied`，容器 `Exited (75)` | `data-plane-run/{data,.run}` 对 uid 999 不可写 |
| gateway 无限重启 | `failed to read install script signing key …: Permission denied (os error 13)` | `identity/gateway/private/*`（600 且属主不是 999）容器读不到 |
| gateway 无限重启 | `failed to load secrets /secrets/sec-value.yml: system error`（`-> Info: read file`） | `.wist/sec-value.yml` 被 `init-gateway.sh` 以 `600` 生成，uid 999 读不到 |
| gateway 不重启但日志写入 500 | `log_ingest_append_failed … Permission denied`；启动时 `打开日志文件 … 失败` | `configs/gateway/logs/*.log`、`state/logs/*.ndjson*` 是 `root:999 644`（备份恢复 / 曾被 root 跑过），uid 999 只能读 |
| 安装包无法更新 / 历史清理失败 | 上传同名 `state/install-package/current/<triple>` 报错 | 恢复来的 `state/install-package/**` 属 `root:999 644`，容器能建新文件但不能覆盖旧文件 |
| 权限对齐整片报 `Operation not permitted` | `d data-plane-run/work/.run 2755 0:999 → 2770 1000:999 [failed]` | `work/` 下的**嵌套挂载点**（`data` / `.run` / `identity/*`）是 Docker 守护进程以 **root** 建的；新版本由 `init-wparse-admin.sh` 预建，老现场只需对**这些路径**执行 `sudo chown` |
| wparse 无限重启（exit 1） | `cp: preserving times for '/data/conf/.': Operation not permitted` | 种子副本（`conf`、`connectors`、`models`、`topology`）被改成了部署账号属主，而 **0.2.12 之前**的入口用 `cp -a` 补种子（隐含 `-p`，要对目录 utime）→ `EPERM` → `set -e` → 重启循环。修：`sudo chown -R 999:999` 这几棵树；或升到 0.2.12 以上（现在入口的种子初始化由 `wpadm init --seed` 负责，已有目录不再复制） |

（web 跟着起不来、报 `host not found in upstream "gateway"` 只是被网关拖累。web 的 nginx 已改成
`resolver` + 变量式 `proxy_pass` **运行时**解析 upstream：网关短暂不在时 `/api` 回 502，web 本身不再重启。）

**统一入口是 `gops sys perms`（gops ≥ 2.7，本栈硬要求）**：

```bash
gops sys perms            # 只检查（未对齐 exit≠0）
gops sys perms --apply    # 幂等修复
```

它从 `docker compose config` 派生每个 bind 挂载的 `source` 与 `read_only`，按服务 `user:` 对齐，**不需要本仓维护名单**：

- **属主 = 部署账号**（`SUDO_UID`/euid），**属组 = 容器 gid**；它要改配置、跑备份/恢复 —— 所以 `backup-gateway.sh` / `restore-gateway.sh` **不需要提权**；
- **读写挂载** → 文件 `0660`、目录 `2770`（setgid）；**只读挂载** → 文件 `0640`、目录 `2750`；不放宽到 other；
- **容器自己创建的**（owner = 容器 uid）不碰 —— 零 sudo 幂等；递归整棵挂载源，运行态新文件自动纳入；
- 只处理**系统根内**的 bind source；根外路径要在 `sys-prj.yml: perms.allow_external` 显式声明；
- rootless / userns-remap：容器 uid 与宿主不等价，必须配 `sys-prj.yml: perms.container_uid/gid`（gops 会明确报错，不静默按 999 对齐）；
- 不跟随符号链接、不碰 named volume；**仅 Linux**（macOS / OrbStack 打印 `[SKIP]`）。

> **一次性宿主前置（管理员，`--apply` 修不了）**：`--apply` 以**部署账号**身份跑，`chgrp` 到容器 gid 要求它
> **已经是该组成员**（这不是权限漂移，是宿主预置）。漏了这一步的症状是整片挂载同一个错：
> `设置 … 为 <uid>:999 失败：Operation not permitted (os error 1)`，结论 `0 项待修 / N 项失败`。
>
> ```bash
> id                                   # 确认部署账号 uid / 主组
> getent group 999                     # 999 是否已被占用（镜像里 wist / wparse 的 gid）
> sudo groupadd -g 999 wistcnt         # 仅当 999 还没有对应组
> sudo usermod -aG 999 <部署账号>       # 改完必须重新登录，新会话才带上补充组
> id -G                                # 重登后确认输出里有 999
> gops sys perms --apply
> ```
>
> 若 `999` 已被本机别的高权限组占用（例如 `docker`），先确认它与镜像/部署约定的关系；
> 不要为了让命令通过就把部署账号加进高权限组 —— 这种情况下应改走 rootless / userns-remap 的
> `perms.container_uid/gid` 映射。
>
> **现在有两道闸门会提前拦住它**（不用等到逐项 `EPERM`）：`localize` 第一步的
> `scripts/check-stack.sh --gate --only prereq` 里有 `prereq.container_gid`（从 compose 的
> `user:` 派生 gid、与进程组比对，退出码非 0 就中止）；`gops sys perms`（≥ 2.10.3）也在动手前
> 判定一次，把 N 项失败收成一条带 `usermod` 命令的 `[FAIL]`；属主不可改（root / 别的账号）
> 则收成一条带 `sudo chown -R` 的 `[FAIL]`（gops ≥ 2.10.4）。

> **第二类宿主预置：属主不是部署账号**（现场常见 `0:999`）。`chown` 需要提权，gops 不做；
> 常见来源是 Docker 为**嵌套挂载点**在父 bind（`data-plane-run/work`）里建的空目录/空文件。
> 新现场由 `scripts/init-wparse-admin.sh` 先以部署账号预建（`localize` 阶段，早于 `perms --apply`）；
> 老现场一次性修，**只对这些挂载点**：
>
> ```bash
> sudo chown -R "$(id -u)":999 data-plane-run/work/{data,.run,identity}
> gops sys perms --apply        # 再收模式（0660/2770）
> ```
>
> ⚠ **不要 chown 整棵 `work/`**：`conf/connectors/models/topology` 是容器自己复制/维护的种子副本。
> 0.2.12 之前的入口用 `cp -a`（隐含 `-p`）补种子，需要这些目录的**属主是容器用户**；
> 改成部署账号会让 `cp` 在 `utime` 上 `EPERM`、容器退 1 并无限重启（0.2.12 起已不再依赖属主）。

生命周期：`gops sys localize` 末尾做一次**只告警**的自检；`gops run start` preflight（未对齐即停）；`gops prj restore` / `prj upgrade` 自动 `--apply`。`localize` 的阶段流程也会在最后跑一次 `gops sys perms --apply`，保证「localize 完就能 start」。

> **这些保证只覆盖 gops 入口**：`gops sys localize`（阶段流程 apply）、`gops run start`（preflight）、
> `gops prj restore/upgrade`（自动 apply）。直接 `docker compose up` 会绕过全部检查 —— 部署请始终走 gops。

> `web` 容器是 **root** 运行（镜像没有 `user:`）：`gops sys perms` 会提示「身份无法确定」并跳过它的两个只读挂载，这是**预期的**（root 不需要属主对齐），不影响 `localize` / `start`。



> 新机器用备份重建：`restore-gateway.sh` 解包出的文件属组是「解包账号」的（tar 以非 root 解包保不住属主），
> 所以它在目标为**栈根**时会**自动**再跑一次对齐。

### A. 宿主机显式初始化（推荐生产）

```bash
# ⓪ 一次性宿主前置（管理员 / 每台机器一次）：部署账号必须已在容器 gid（999）组里。
#    localize 最后一步 `gops sys perms --apply` 只 chgrp、不改属主也不提权；不在这个组里，
#    整片挂载会一起报 `Operation not permitted`（结论 `0 项待修 / N 项失败`）。
#    它与「目录是否为空」无关（组是**账号级**的），但必须早于第一次创建挂载源。
id -G                                  # 先看有没有 999
sudo groupadd -g 999 wistcnt           # 仅当 999 还没有对应组
sudo usermod -aG 999 <部署账号>         # 改完必须重新登录；重登后 id -G 应含 999

# 备料 + 渲染 + 生成页面证书，一步到位（就是 localize 的阶段流程）
gops sys update && gops sys localize

# 它做六件事（都幂等）：
#   scripts/init-gateway.sh configs/gateway   # 网关 CA + 叶证书(CA签) → identity/gateway；value.json → configs/gateway
#   gx.tpl 渲染 sys/configs/gateway/wist-gateway.toml.tpl → configs/gateway/wist-gateway.toml
#   scripts/init-web-tls.sh $WEB_DOMAIN       # 前端站点证书
#   scripts/init-web-conf.sh $WEB_DOMAIN      # 前端站点配置的渲染值 nginx.value.json
#   渲染 configs/web/nginx.conf               # 前端站点配置（注入域名）
#   宿主属主/权限对齐                           # `gops sys perms --apply`（gops ≥ 2.7）

# 需要单独复核时：
#   gops sys perms --check
# 未对齐时 `gops run start` 会直接拦住并给出修复命令。

# 起服务（安装包不是配置项：要发安装命令就先录入来源，见下一条；没录也不阻断启动）
gops run start

# 投放 agent 安装包并设为分发来源（容器读**不到**宿主机路径 → 统一走 /packages）：
#   --latest 取 ../wist-agentd/target/package 里**每个平台**最新的一个（macOS ×2 + Linux ×2）
./scripts/import-package.sh --latest --set
#   等价于：cp 到 packages/ + 调管理 API 把来源设为 /packages/<文件名>
#   一次只投放某个包：给具体文件；一次投放多平台：给多个文件（平台名从文件名推导）

# 投放**知识库内容包**（采集目录/包/模板 + 用途规则 + 发现策略）。
# 不录就是空载：不产「系统类型」建议、不产用途建议（发现策略走 agentd 内建默认值）。
#   知识库是**录入 ≠ 生效**：--set 只录入，--activate 才当场切（旧版工作不被追改，见网关设计稿 §8）。
#   包从 wist-knowledge 的 Release 下载（wist-knowledge-<版本>.tar.gz），或本地 `scripts/package.sh` 打一个。
#   发布侧的同名 `<包>.sig` 会被一起拷进 packages/ —— 漏了它（验签开启时）录入直接 422
#   package_signature_invalid；localize 的下载也会把旁文件一起拉进投放目录。
./scripts/import-knowledge.sh --latest --set --activate

# （可选）让网关**强制验签**内容包：给公钥，localize 会渲染出 `[knowledge]` 段
#   公钥在 wist-knowledge 仓的 keys/knowledge-signing.pub.pem（同级仓时自动取，不用给路径）。
#   启用后**只收**发布侧签过的包（未签名的会被拒：package_signature_invalid）。
KNOWLEDGE_SIGNING_PUBKEY=/path/to/knowledge-signing.pub.pem gops sys localize
#   关掉：rm identity/gateway/public/knowledge-signing.pub.pem && gops sys localize

# （默认不需要）登记**审批终端**安装包（与 agent 安装包同一套包管理）：
#   网关会把包拉取并缓存到本地，分发端点只读缓存 —— 于是 install.sh 内嵌的摘要与发出字节同源。
#   本脚本把包放进 packages/（只读挂到容器 /packages），再调管理面把 `/packages/<文件名>` 登记为来源。
#   隔离站点用 --from <离线目录>；国内可用 APPROVER_ARTIFACT_BASE 指向 COS 镜像。
./scripts/install-approver-package.sh --tag "$GATEWAY_TAG"
./scripts/install-approver-package.sh --check          # 看网关当前登记了哪些平台

# 改了证书/配置后，必须**重启网关容器**才生效（`up -d` 不会因挂载文件变化而重建）：
docker compose --project-directory . -f sys/docker-compose.yml restart gateway
```

> 域名 / 端口改 **`values/value.yml`**（现场值的唯一入口），跑 `gops sys localize` 后重启网关容器即生效；只有改产品默认 `sys/setting/vars.yml` 才需要先 `gops sys update`。若换了域名，前端站点叶证书要重签：删掉叶证书 `rm -f identity/web/public/web-tls.crt.pem` 再 `gops sys localize`（**CA 不动、浏览器无需重导**）；网关叶证书会自动重签（同理，锚 = CA 根不变）。
>
> **身份模型（CA 签叶）**：`scripts/init-gateway.sh` 建一张**网关 CA**（栈根 `identity/gateway/public/gateway-ca.crt.pem` + `identity/gateway/private/gateway-ca.key.pem`，dev/prod 共用），网关**叶证书由它签发**，agent 的信任锚 = **CA 根**（配置 `agent.trust_bundle_file = identity/public/gateway-ca.crt.pem`，相对配置目录）。于是**换域名 / 续期 / 换 SAN 只重签叶证书，锚不变、agent 无感**。
> **CA 私钥不可再生**：`identity/gateway/private/gateway-ca.key.pem` 丢了 = 换锚 = **全队 agent 重装**，务必备份（见「备份与恢复」）。

### B. 容器自动初始化（零配置）

bootstrap 镜像首次启动会自己生成 config + 自签证书，并把 `listen_addr` 改成 `0.0.0.0:3000`：

```bash
cd ../wist-gateway/docker
docker build -t wist-gateway:latest -f Dockerfile .
docker build -t wist-gateway:bootstrap -f Dockerfile.bootstrap .

# 把 compose 里 gateway 的 image 改成 wist-gateway:bootstrap（本地联调用），然后
cd ../../wist-gateway-stack
gops sys update && gops sys localize
gops run start
```

生成物落在挂载卷 `configs/gateway/` 里，所以能复用；**不挂卷就会每次重启换一套**（新证书 + 新 admin token，已发出的安装命令和 agent 凭据全部失效）。

### 起停与排查

```bash
gops run status       # 容器状态
gops run stop         # 停
gops run uninstall    # 停并删容器（不删卷）
gops run diagnose     # 渲染后的 compose 配置：排查变量/端口/挂载
```

### 起来之后

- 前端入口：`https://<host>:8443`（nginx 终止 TLS，证书是页面自己的；首访浏览器会提示自签不受信）
- 网关 API：`https://<host>:3000`

### 选云厂商与凭据键

一个网关只服务**一个云账号**，厂商由 `HARVEST_VENDOR` 决定（产品默认 `TENCENT_CLOUD`）。
**启用采集时**换厂商必须同时改 `HARVEST_SOURCE_CODE`（下游的资源匹配 / 作用域隔离键），
否则 `scripts/init-harvest.sh` 会当场失败 —— 沿用 `tencent-cloud-prod` 去采阿里云，等于
把阿里云资产标成腾讯云的数据源，错得静默且彻底。未启用时不渲染可用数据源，允许先选厂商。

| `HARVEST_VENDOR` | 渲染出的 `[credential]` 键 | `.wist/sec-value.yml` 字段 |
| --- | --- | --- |
| `TENCENT_CLOUD`（默认） | `secret_id` / `secret_key` | `toc_secretid` / `toc_secretkey` |
| `ALIYUN` | `access_key_id` / `access_key_secret` | `ali_secretid` / `ali_secretkey` |

阿里云 RAM 用户至少需要：`ecs:DescribeInstances`、`ecs:DescribeRegions`、
`vpc:DescribeEipAddresses`、`vpc:DescribeVpcs`、`vpc:DescribeVSwitches`；
跑 `cost` 另需 `bss:QueryAccountBill`。最省事是直接挂 `AliyunECSReadOnlyAccess` +
`AliyunVPCReadOnlyAccess`（+ `AliyunBSSReadOnlyAccess`）。建号步骤、最小权限策略与
`Forbidden.RAM` 排障见 `wist-harvest` 仓的 `docs/aliyun-account.md`。

站点覆盖写 `values/value.yml`（作为 `wist-dev-gateway` 运维项目的一部分时，写在
`<项目根>/values/wist-gateway-stack/sys_value.yml`；`gops sys localize` 会一并渲染 `.env`
与数据源）：

```yaml
HARVEST_VENDOR: ALIYUN
HARVEST_SOURCE_CODE: aliyun-prod
# 账单账号 ID（阿里云 AccountId / 腾讯云 UIN）：只有 cost 子命令用
HARVEST_BILLING_ACCOUNT: "1726085222517621"
```

**账单在本栈只采集、不存库。** 按设计「成本不进数据平面」，入库由**计算区独立的 `wist-cost`** 负责
（与 atlas / evidence 同区）；本栈只做「拉 + 落盘」：

| 谁 | 做什么 | 节奏 |
| --- | --- | --- |
| `harvest`（`run --cost`） | 拉「上一个自然月」账单，落 NDJSON 分片 + `manifest.json` | 每 `COST_RUN_INTERVAL`（默认 6h）查一次，采过就跳过 |
| 计算区的 `wist-cost` | 读分片 + manifest，校验后整段替换入账 | 在那边定，不在本栈 |

产物落在 `harvest-run/state/cost/{vendor}/{cost_basis}/{yyyy}/{MM}/`。
**本栈不装 PG、不跑 ingest**（`dev/tests/cost-config.test.sh` 钉着这一点）。

> ⚠ **分片怎么从站点到计算区还未定**（对象存储 / 上传接口 / 共享卷）。在这个通道实现前，
> 产物只会就地堆积，不会自动往上走。需要 `HARVEST_ENABLED=true` 且
> `HARVEST_BILLING_ACCOUNT` 非空，否则账单循环会自己停掉。

手动补采某个具体月份（一次性，跑完退出）：

```bash
docker exec wist-gateway-stack-harvest /usr/local/bin/wist-harvest cost \
  --config /etc/wist-harvest/harvest.toml \
  --source /etc/wist-harvest/sources.d/source.toml \
  --month 2026-10
```

回填历史月份 = 对每个月跑一次（外层循环）；同月重跑是替换语义，不会翻倍。
`wist-cost` 与 `wist-harvest` 的 `vendor` 枚举必须同版：`ALIYUN` 需要 `wist-cost >= 0.3.0`，
否则阿里云账单 manifest 会被旧消费方拒收。

> 切换 `source_code` 等于换采集器身份：网关侧要给新的 `source_code` 重新授权
> standing（旧账号的授权不会自动迁移）。
>
> 旧客户端证书也不能复用：`harvest-bootstrap` 会看到「身份已存在」而跳过接入，
> 网关报 `harvest_worker_not_found`。**`wist-harvest >= 0.8.1`**（栈的 `HARVEST_TAG`
> 升到该版本后）会自动把旧身份目录改名备份并重新接入；**0.8.0 及更早**需要手动：
> 把 `harvest-run/state/identity/` 改名备份，再 `gops run start`。
>
> 另外要分清：RAM 权限不足**不会**导致容器启动失败（`harvest` 仍会 healthy，只是每轮
> `Aborted`、不发帧）；启动失败先看 `harvest-bootstrap` 日志（身份 / 网关 / standing）。
>
> 凭据仍只放 `.wist/sec-value.yml`（`gops sec` 维护，0640、属组 = 容器 gid），
> 不要写进 `.env`，那会出现在 `docker inspect` 里。

### 云采集的接入（没有人工步骤）

采集器的身份是**客户端证书**，不是配置里的什么东西。接入由 `harvest-bootstrap` 完成：
它每次启动用管理面 token 向网关现签一张**一次性券**，**当场换成证书**（券只在内存里活几秒，
不落盘），然后 `harvest` 才被拉起（compose 里 `depends_on: harvest-bootstrap: service_completed_successfully`）。

所以：**没有人要搬券、要投文件、要对属主。** 页面「云资产采集」卡上那个「签发接入券」按钮
只在两件事上有用 —— 留痕（库里只存券的 `sha256`，能查谁何时给哪个 `source_code` 签过）
与排障核对。

表一直是空的，按这个顺序查（不要往容器里投券，栈内没有这条路径）：

```bash
docker logs wist-gateway-stack-harvest-bootstrap   # 接入那一步：成功会打「已接入网关」/「已建立初始 standing」
```

1. 日志说拿不到管理面 token → 修栈根 `.wist/sec-value.yml` 的 `admin_token`（`gops sec` 维护）；
2. 日志说连不上 / 验名失败 → 查网关地址（`WEB_DOMAIN` 推导）与服务端信任锚（`identity/gateway/public`）；
3. 改完 `gops run start` —— `harvest-bootstrap` 每次启动都会重新接入，不用重启整栈。

> 券是**一次性**的（默认 24h，上限 7d），也是**短期**的：它**不进** `.wist/sec-value.yml` ——
> 那里是 admin token、云账号 SecretId/Key 这类要轮换、要进备份的长期密钥。

## 开发辅助与本地自检

### 本地自检（改脚本前先跑）

```bash
./dev/lint.sh                    # shellcheck（错误/警告 + 反引号 SC2006），CI 跑的是同一条命令
./dev/check-compose-mounts.sh    # 嵌套挂载：子挂载点必须能在宿主上建起来（改 compose 必跑）
gx run test                      # 统一入口：跑 dev/tests/run-all.sh（全部 dev/tests/*.test.sh）
dev/tests/*.test.sh              # 脚本回归测试：**故意用守护进程的最小 PATH** 跑
cargo test --manifest-path tools/stackcheck/Cargo.toml   # 检查器单测（通用引擎在 wist-stack-tools/stackcheck-core）
```

> **嵌套挂载为什么要单独查**（2026-11-14 事故）：harvest 的信任锚被挂进 `/etc/wist-harvest`
> （配置目录的 `:ro` 挂载），`docker compose config` 干净、`dev/tests/*` 全绿、
> `docker compose create` 也退出 0 —— 只有 `up` 在 runc 里报
> `create mountpoint ... read-only file system`。父挂载可写时更阴：Docker 以 root 建挂载点，
> 到 `gops sys perms --apply` 才整片失败。判据见 `scripts/lib/nested-mounts.sh`：
> **A ⊂ B 且 B 是宿主 bind ⇒ B 的宿主源 + 相对路径必须已存在**（嵌套本身没错，
> wparse 的 `/data/{data,.run,identity}` 就这么用；缺挂载点才是错）。

> **sink 分组重复绑定为什么要查**（2026-11-12 事故，静默 6 天）：升级只加不删，
> `topology/sinks/business.d/` 里新旧两代分组并存（`agent_metrics` / `host_metrics`、
> `raw` / `log_raw`、`parsed` / `log_std`），两个分组绑**同一个** OML。引擎把规则路由给先装载的
> 分组、把 OML 归属给后装载的分组 —— 收数据的分组手里没有 OML，走 passthrough，VM 对缺 `metric`
> 的行回 204，**一条序列都不建**，而 wparse 日志 0 条 ERROR（引擎侧 wp-labs/wp-motor#117）。
> **判据不在本仓、也不在 gops**：已经向上游要 `wparse check`（wp-labs/warp-parse#375），
> 引擎自己用同一个 loader 判，结论永远与运行时一致。本仓只负责三处“叫它跑”：
> `scripts/check-data-plane.sh`（localize ⑦a，薄壳；逻辑在 `wist-stackcheck data-plane`，
> 即 `tools/stackcheck/src/data_plane.rs`，一次命令行容器，跑种子 + 工作根）、
> 同样脚本的 CI 一步、以及 **容器入口 `exec` 之前那次自检（失败即拒绝启动）**。
> 两处都有特性探测：镜像还没带 `check` 时只提示、不拦（升 `WPARSE_TAG` 后自动生效）。

> 真起容器验证（只查挂载 / OCI 层，不断言服务健康）：`./dev/smoke-up.sh --yes <服务...>`
> （带 `--yes`；会 `up -d --no-deps` 后 `rm -sf`，**不要在现场栈上跑**）。
> localize 末尾的 `mounts.nested` 门禁用的是 **strict** 模式（挂载点必须真实存在），
> CI 用 **declared** 模式（干净 checkout 里 `data-plane-run/` 本就不存在，只验“有没有脚本预建”）。

> `tools/stackcheck` 现在只保留 gateway profile 与 package / knowledge / identity / prereq / TLS
> 策略；渲染/密钥/端口/镜像/compose/x509 的通用实现在公共仓
> [`wist-stack-tools`](https://github.com/dayu-sec/wist-stack-tools) 的 `stackcheck-core`；已发布到
> crates.io，本仓依赖 `wist-stackcheck-core = "0.1"`（registry）。

> 为什么测试要换 PATH：升级流程由 gwlinkd 派生，它的 PATH 里没有 `/opt/homebrew/bin` ——
> 2026-10-23 的升级事故就是「交互式跑得过、升级跑不过」（macOS 自带的 LibreSSL 不认 `x509 -ext`）。
> 测试与 CI（`.github/workflows/scripts.yml`）都用最小 PATH，并且必须有 macOS 那一路。

## 制品包（发布）

`.github/workflows/release.yml` 在 `v*.*.*` 标签上打包并发布：**整仓内容（除 CI 自身的 `.github/`）**。

```bash
wist-gateway-stack-<tag>.tar.gz
  sys/ + sys-prj.yml          # gops 系统定义 + 声明文件（docker-compose.yml、sys_model、setting/vars.yml、resolved_vars.yml、configs/{web/nginx.conf.tpl,gateway/*.tpl}）
    data-plane/               # wparse 工程（只读种子：conf/connectors/models/topology + wparse.local.toml）
  dev/                        # 开发态启停脚本（bin/ 不入 git）
  _gal/                       # gx 工作流
  version.txt
  README.md / .gitignore
```

> 全栈版本也会显示在管理界面左下角：compose 把栈根的 `version.txt` 只读挂进网关
> （`/config/stack-version.txt`），网关在 `GET /api/v1/version` 里以 `stack_version` 返回，
> 前端「全栈版本」一行取它。网关/前端镜像需为支持该字段的版本；旧镜像不返回该字段时显示 `—`。

> 包内**不要加顶层目录前缀**：`gops` 解包时会自建同名目录（`~/ds-package/<包名>/`），包内再套一层会导致 `prj import` 找不到 `sys/sys_model.yml`。
>
> 包里的变量解析产物 `sys/merged_vars.yml`（`prj import` 缺了会报“系统变量未解析”）：gops 文档标注它**需入库**，所以它随仓库一起进包 —— **改了 `sys/setting/vars.yml` 后要本地跑一次 `gops sys update` 并提交它**，否则包里带的是旧值。CI 里不跑 gops，包内容完全由 `git archive` 决定。

用 `git archive` 出包，只收 git 跟踪的内容 —— `dev/bin/`（约 92M 二进制）、`data-plane-run/`（发布态与开发态运行根）、`_gal/.report`、以及 gops 生成物（`.env`、`values/`）都没入 git，天然不入包。

> **发版前请在 Linux 预演机跑一次 `./dev/verify-on-linux.sh`**（上一版 → 当前工作树）。
> 包里 `scripts/lib/local-gates.sh` 的本地门禁跑在 `gops sys localize` 的 ⓿/⑥/⑦ 层，
> 这三层**开发机（macOS）与 CI 都到不了**；`lint.sh` / `tests/*.test.sh` / `perms --check --config-only`
> 只能证明脚本自身正确，证不了「新包会不会把自己的升级拦下来」。用法与坑见 `dev/verify-on-linux.sh` 文件头。

包里**含 `sys/configs/web/nginx.conf.tpl`**（前端站点配置随仓走）**但不含任何私钥/证书**：站点身份（`identity/gateway/`、`identity/web/`）与运行配置（`configs/gateway/`、`configs/web/`）都在目标机现场生成。下载解压后跑一次 `gops sys update && gops sys localize` 即可（备料 + 渲染 + 页面证书一步到位，见「发布态 A」）。

## 环境接线

wparse 里指向 VictoriaMetrics 的端点用 `${WPARSE_VM_ENDPOINT}` 占位，由运行环境注入：

- 发布态：compose 注入 `http://victoria-metrics:8428`。
- 宿主进程调试时按需设 `WPARSE_VM_ENDPOINT=http://127.0.0.1:18429`。

**中心信任锚是可选的**（`identity/gwlinkd/control-center.pem`）：公网 CA 的中心不需要它，中心还没接入时也不存在。
compose **不挂单文件**，只挂投影目录 `identity/gwlinkd/trust/`（`init-gwlinkd-pub.sh` 建目录并投影；没有 CA 就留空），
入口脚本看到的不是可读 PEM 时会 `unset SSL_CERT_FILE` 回落系统根。这么设计是因为
docker 会把**缺失的 bind 文件源**静默建成同名空目录，而 wparse 拿它当 `SSL_CERT_FILE` 会直接起不来
（`build victoriametric client failed`）。

## 已知坑

1. **网关启动的硬要求**（缺失即拒绝启动，`wist-gateway` 的 `AdminConfig::validate`）：`wist-gateway.toml` 本身、TLS 证书与私钥；`public_base_url` 必须是 `https://`；`admin_api_token` 要满足长度与熵要求。这就是"为什么必须先初始化"。**安装包不是配置项**：`agent.package_file` 已删（gateway 0.1.8 起），安装包只有「管理面录入」一个来源（用 `scripts/import-package.sh --set` 或界面「安装包」页）；**没录入也不阻断启动**，只让安装包分发不可用（相关端点被调用时才明确报错）。
2. **信任锚走文件，且是 CA 根**。配置写 `agent.trust_bundle_file = identity/public/gateway-ca.crt.pem`（**相对配置目录**，经配置目录下的 `identity` symlink / 挂载落到栈根 `identity/gateway/public/`），由 `scripts/init-gateway.sh` 生成；网关启动时读该文件，并把它下发给 agent（写进 `install.sh` / `agentd.toml`）。旧的 `agent.trust_bundle = """..."""` 内联写法已移除。
3. **叶证书必须带 `basicConstraints=CA:FALSE`（叶形态）、且由网关 CA 签**。`openssl req -x509` 的旧默认会打 `CA:TRUE`，rustls/webpki 会以 `CaUsedAsEndEntity` 拒收；`scripts/init-gateway.sh` 生成的叶证书是 `CA:FALSE` + `serverAuth`，并由网关 CA 签发。**轮换叶证书（换域名 / 续期）是安全的**——锚 = CA 根不变，agent 无感；只有当**锚本身**变了（换 CA / 删掉 `gateway-ca.*` 重生成）才需要**重跑安装**（仅重新注册不刷新锚）。
4. **改证书/配置后要重启网关容器**：`gops run start`（`up -d`）**不会**因挂载文件变化而重建容器，网关只在**启动时**读 `wist-gateway.toml` 与证书。用：`docker compose --project-directory . -f sys/docker-compose.yml restart gateway`。
5. **镜像 tag 是浮动 `:latest`**。同一份 compose 在不同时间拉到的镜像可能不同，升级也对不齐；生产建议钉到固定版本（必要时加 `@sha256:` 摘要），做法就是改 `sys/docker-compose.yml` 里 `gateway` / `web` 的 `image`。
6. **容器读不到宿主路径**（设置安装包来源时最常见）。网关对**以 `/` 开头的来源**是在**它自己的**文件系统里 `fs::read`；compose 下只有被挂进来的目录可见。所以「本地来源」只能是 `/packages/<文件名>`（投放目录，见 `scripts/import-package.sh`）；`/config` 现在只挂配置/状态/日志/知识库，**不再接受任意投放文件**。否则报 `failed to read package from <宿主路径>: No such file or directory`（界面表现为 502）。拉取成功后网关会把包缓存到 `configs/gateway/state/install-package/`（在挂载卷里，可备份）。
   > 提醒：**别删 `packages/` 目录本身**（容器正挂载它）——删了会让挂载失效、容器内 `/packages` 直接消失；重建容器才恢复（`docker compose --project-directory . -f sys/docker-compose.yml up -d --force-recreate gateway`）。
7. **宿主属主/权限没对齐 → 容器无限重启**（Linux 上最常见的部署事故）。症状与处置见「权限与运行身份」：先跑 `gops sys perms --apply`，恢复备份后 `restore-gateway.sh` 会自动重跑对齐。**别用 `docker compose up` 顺手建目录** —— 它建出来的是 `root:root`。
8. **`identity/` 里任何「可能不存在」的文件，都不要直接 bind 成容器里的单文件**。docker 对缺失的 bind 源不报错，而是建一个同名**目录**顶上；读它的进程只会在自己的报错里死掉（`wparse` 的 `build victoriametric client failed` 就是这么来的）。做法是挂**目录**、让文件可选，并由组件自己判断「有就用、没有就回落」。目前中心信任锚按这个契约走（见「环境接线」）。

## 备份与恢复

**要备份的核心是身份 PEM；数据库与历史都不用备**：

```bash
# 备份分两级（--level）：rebuild = 可重建级（默认）；restore = 可还原级
# 打点相对**栈根**（身份在 identity/gateway、资源在 configs/gateway），故 --from 给栈根（默认 `.`）
./scripts/backup-gateway.sh --from .                    # 可重建级 → ./wist-gateway-backup-<时间戳>.tar.gz
./scripts/backup-gateway.sh --level restore --from .    # 可还原级（再加 value.json + SQLite 库）
./scripts/backup-gateway.sh check --from .              # 先看会备份哪些件（不写文件）
./scripts/backup-gateway.sh list                        # 列已备份的归档；list <归档文件> 看它里面有哪些件

# 恢复（独立脚本；默认目标为**栈根**（`.`），默认不覆盖已有文件，加 --force 才覆盖）
./scripts/restore-gateway.sh <备份文件> [--to .] [--pem-only] [--force] [--restart]
```

- **可重建级**（`--level rebuild`，默认）：把网关**重新立起来**所需的全部 —— 身份 PEM（`identity/gateway/private/gateway-ca.key.pem`＝信任锚，丢了 = 全队 agent 用新 CA 重装；`identity/gateway/private/agent-ca.key.pem`＝签客户端证书的 CA；叶证书，带上省一次重签）＋ 渲染好的 `wist-gateway.toml`。恢复后**直接起网关即可**，无需再跑 `gops sys localize`。
- **可还原级**（`--level restore`）：在可重建级之上，再带 `wist-gateway.value.json`（渲染源；保住原 admin token，便于重渲染）与 **SQLite 库**（派活、安装包录入、用途与上送绑定等**管理面状态**）—— 按原样还原运行状态。
- **只搬身份**：`restore-gateway.sh --pem-only` 只恢复 `.pem`（CA / 叶证书 / 私钥），跳过 toml / value.json / 库。**注意**：库里存着 agent 的**凭据**，只搬 PEM 会让老 agent **401**。
- 两级都**不含**（都可重生成/重导入）：指标历史（VictoriaMetrics 卷）、安装包缓存、页面证书、`content/`。
- 恢复后重启网关即可，持有效证书的 agent **自动回来，无需逐台重装**。
- 需要清掉运行历史（日志 / 指标 / 数据面输出 / 历史安装包 / 采集任务历史）时用
  `scripts/clear-runtime-history.sh`：默认 dry-run 只列清单；`--apply` 会先 `gops run stop`、
  清理后 `gops run start`（支持 `--only` 选类别、`--no-restart` 清理后不自动起）。
  身份、配置、store 库、`install-package/current`、知识库与数据面 `work` 不会被碰。
