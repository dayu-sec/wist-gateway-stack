#!/usr/bin/env bash
# 成本入库（`cost` profile）接线：vars → compose。
#
#   dev/tests/cost-config.test.sh
#
# 钉住的东西（都是“看着对、跑起来不对”的那一类）：
#   1. 四个成本容器都在 `cost` profile 下（默认不启，站点显式开启）；
#   2. `harvest-cost` 跑的是 `cost-run`（**自己带调度**），不是 `cost`（一次一个范围）；
#   3. `cost-ingest` 跑 `watch`，只读挂采集区，且**不写**采集区的任何东西；
#   4. 两个业务容器都跑 999:999 —— 要和 `harvest`（999）共享 `harvest-run/state`，
#      属组只能对一个 uid，混用就有一边读不到（症状：cost-ingest 永远看不到 manifest）；
#   5. 成本库是**独立的 PG**（不复用证据/资产库），数据在命名卷里；
#   6. 连接串指向同栈 `cost-pg`，不在 compose 里写死外部地址，也不把口令渲染成明文；
#   7. 成本容器不开宿主端口（没有入站面）；
#   8. 健康检查是 `healthz`（缺库/缺 schema 必须非 0，不能“看着健康”）。
set -uo pipefail

S="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE="${S}/sys/docker-compose.yml"
VARS="${S}/sys/setting/vars.yml"

pass=0
fail=0
ok() { pass=$((pass + 1)); printf '  ok   %s\n' "$*"; }
no() { fail=$((fail + 1)); printf '  FAIL %s\n' "$*" >&2; }

# 取一个 compose service 的块（到下一个 service 或顶层 `volumes:` 为止）。
svc() {
  awk -v svc="  $1:" '
    $0 == svc { inside = 1 }
    inside && $0 != svc && /^  [A-Za-z0-9_.-]+:/ { exit }
    inside && /^volumes:/ { exit }
    inside { print }
  ' "${COMPOSE}"
}

# 取 vars.yml 里某个 name: 的 value 行（`- name: X` 后紧跟 `value:`）。
var_value() {
  awk -v n="- name: $1" '
    $0 == "  " n { want = 1; next }
    want && /^ *value:/ { sub(/^ *value: */, ""); print; exit }
    want && /^  - name:/ { exit }
  ' "${VARS}"
}

has() { # has <服务块> <正则> <描述>
  # 用 -e：正则可能以 `-` 开头（compose 的列表项），不加会被当成 grep 选项。
  if printf '%s\n' "$1" | grep -qE -e "$2"; then ok "$3"; else no "$3"; fi
}
lacks() { # lacks <服务块> <正则> <描述>
  if printf '%s\n' "$1" | grep -qE -e "$2"; then no "$3"; else ok "$3"; fi
}

echo "① vars：成本项的默认值都在"
for name in COST_TAG COST_RUN_INTERVAL COST_SCAN_INTERVAL_SECS \
  COST_PG_REGISTRY COST_PG_IMAGE_TAG COST_PG_DB COST_PG_USER COST_PG_PASSWORD; do
  if [ -n "$(var_value "${name}")" ]; then
    ok "vars.yml 有 ${name}=$(var_value "${name}")"
  else
    no "vars.yml 缺 ${name}（compose 里的 \${${name}} 会解析成空）"
  fi
done
if grep -qE 'name: COMPOSE_PROFILES' "${VARS}"; then
  ok "COMPOSE_PROFILES 在 vars 里（站点用它开 cost）"
else
  no "vars.yml 缺 COMPOSE_PROFILES"
fi

echo "② 三个容器都在 cost profile 下"
for service in cost-pg cost-migrate cost-ingest; do
  block="$(svc "${service}")"
  if [ -z "${block}" ]; then
    no "compose 里没有 ${service}"
    continue
  fi
  has "${block}" 'profiles: *\["cost"\]' "${service} 挂在 cost profile"
  lacks "${block}" '^ *ports:' "${service} 不开宿主端口"
done

echo "③ 账单采集在 harvest 容器里（不另起容器）"
block="$(svc harvest)"
has "${block}" '- *"--cost"' "harvest 传了 --cost（同进程拉账单）"
has "${block}" '- *"--cost-interval"' "harvest 传了 --cost-interval"
has "${block}" '- *"\$\{COST_RUN_INTERVAL\}"' "账单间隔取 COST_RUN_INTERVAL"
has "${block}" 'user: *"999:999"' "harvest 以 999:999 运行（同时写资产与成本 state）"
if printf '%s\n' "$(svc harvest-cost)" | grep -q .; then
  no "又冒出了独立的 harvest-cost 容器（账单应和资产同一个进程）"
else
  ok "没有独立的 harvest-cost 容器"
fi

echo "④ cost-ingest：扫 manifest 入账"
block="$(svc cost-ingest)"
has "${block}" '^ *- *"watch"' "cost-ingest 跑 watch"
has "${block}" '"/var/lib/wist-harvest/state/cost"' "watch 的对象根是采集区的 cost 子目录"
has "${block}" 'user: *"999:999"' "cost-ingest 以 999:999 运行（读 harvest 写的文件）"
has "${block}" '\$\{HARVEST_RUN_DIR\}/state:/var/lib/wist-harvest/state:ro' "cost-ingest 只读挂采集区"
has "${block}" 'condition: service_completed_successfully' "cost-ingest 等 migrate 成功后才起"
has "${block}" 'healthz' "健康检查用 healthz（缺库/缺 schema 必须非 0）"

echo "⑤ 成本库：独立 PG + 命名卷"
block="$(svc cost-pg)"
has "${block}" '\$\{COST_PG_REGISTRY\}/postgres:\$\{COST_PG_IMAGE_TAG\}' "cost-pg 用可配镜像源与 tag"
has "${block}" 'POSTGRES_PASSWORD: *\$\{COST_PG_PASSWORD\}' "cost-pg 口令来自 COST_PG_PASSWORD"
has "${block}" 'cost-pg-data:/var/lib/postgresql/data' "数据落命名卷 cost-pg-data"
has "${block}" 'pg_isready' "cost-pg 有 pg_isready 健康检查"
has "${block}" 'POSTGRES_DB: *\$\{COST_PG_DB\}' "库名来自 COST_PG_DB"

if grep -qE '^  cost-pg-data:' "${COMPOSE}"; then
  ok "命名卷 cost-pg-data 在 volumes 段声明"
else
  no "volumes 段缺 cost-pg-data"
fi

block="$(svc cost-migrate)"
has "${block}" '^ *command: *\["migrate"\]' "cost-migrate 跑 migrate"
has "${block}" 'restart: *"no"' "cost-migrate 是一次性任务"
has "${block}" 'condition: service_healthy' "cost-migrate 等 PG 健康"

echo "⑥ 连接串：指向同栈 cost-pg，不写死外部地址"
for service in cost-migrate cost-ingest; do
  block="$(svc "${service}")"
  if printf '%s\n' "${block}" | grep -qE 'WIST_COST_DATABASE_URL: *"postgres://\$\{COST_PG_USER\}:\$\{COST_PG_PASSWORD\}@cost-pg:5432/\$\{COST_PG_DB\}"'; then
    ok "${service} 的连接串由 COST_PG_* 拼出、主机是 cost-pg"
  else
    no "${service} 的连接串形状不对（应 postgres://\${COST_PG_USER}:\${COST_PG_PASSWORD}@cost-pg:5432/\${COST_PG_DB}）"
  fi
done
if grep -qE 'cost-dev-only' "${COMPOSE}"; then
  no "compose 里出现了口令字面量（应只经 COST_PG_PASSWORD 变量）"
else
  ok "compose 里没有口令字面量"
fi

echo "⑦ 镜像来自 CI 的 tag（不在 compose 里写死具体版本）"
for service in cost-migrate cost-ingest; do
  has "$(svc "${service}")" 'image: *\$\{WIST_SPC\}/wist-cost:\$\{COST_TAG\}' "${service} 的镜像用 WIST_SPC/COST_TAG"
done
has "$(svc harvest)" 'image: *\$\{WIST_SPC\}/wist-harvest:\$\{HARVEST_TAG\}' "harvest 的镜像用 WIST_SPC/HARVEST_TAG"

printf '\n%d passed, %d failed\n' "${pass}" "${fail}"
[ "${fail}" -eq 0 ]
