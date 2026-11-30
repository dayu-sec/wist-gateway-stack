#!/usr/bin/env bash
# 账单采集在**本栈只做“拉 + 落盘”**，入库在计算区。
#
#   dev/tests/cost-config.test.sh
#
# 为什么要有这条门禁（都是真实发生过的偏差）：
#   按设计「成本不进数据平面，由计算区独立的 wist-cost 接收，harvest 只产分片 + manifest」，
#   而曾经把 cost-pg / cost-ingest 直接放进了本栈 compose、还只读挂 `${HARVEST_RUN_DIR}/state`。
#   那只在「harvest 与 ingest 同机」时成立，而且把财务库放在了客户边缘站。
#   这条测试钉住：**本栈不许出现成本库 / 成本入库服务 / 成本连接串**。
set -uo pipefail

S="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE="${S}/sys/docker-compose.yml"
VARS="${S}/sys/setting/vars.yml"

pass=0
fail=0
ok() { pass=$((pass + 1)); printf '  ok   %s\n' "$*"; }
no() { fail=$((fail + 1)); printf '  FAIL %s\n' "$*" >&2; }

svc() {
  awk -v svc="  $1:" '
    $0 == svc { inside = 1 }
    inside && $0 != svc && /^  [A-Za-z0-9_.-]+:/ { exit }
    inside && /^volumes:/ { exit }
    inside { print }
  ' "${COMPOSE}"
}

has() { # has <块> <正则> <描述>（-e：正则可能以 - 开头）
  if printf '%s\n' "$1" | grep -qE -e "$2"; then ok "$3"; else no "$3"; fi
}

echo "① 本栈不承载成本库 / 成本入库"
for name in cost-pg cost-migrate cost-ingest harvest-cost; do
  if [ -n "$(svc "${name}")" ]; then
    no "compose 里出现了 ${name}（成本库应在计算区，不在网关栈）"
  else
    ok "compose 里没有 ${name}"
  fi
done
if grep -qE '^\s+cost-pg-data:' "${COMPOSE}"; then
  no "还声明着成本库命名卷 cost-pg-data"
else
  ok "没有成本库命名卷"
fi
if grep -qE 'WIST_COST_DATABASE_URL|wist-cost:' "${COMPOSE}"; then
  no "compose 里还有成本连接串 / wist-cost 镜像"
else
  ok "compose 里没有 wist-cost 镜像与连接串"
fi

echo "② vars 只保留采集节奏，不保留库参数"
if grep -qE 'name: COST_RUN_INTERVAL' "${VARS}"; then
  ok "vars.yml 有 COST_RUN_INTERVAL（账单采集节奏）"
else
  no "vars.yml 缺 COST_RUN_INTERVAL"
fi
for name in COST_PG_DB COST_PG_USER COST_PG_PASSWORD COST_PG_REGISTRY COST_PG_IMAGE_TAG \
  COST_SCAN_INTERVAL_SECS COST_TAG; do
  if grep -qE "name: ${name}$" "${VARS}"; then
    no "vars.yml 还有 ${name}（本栈不再入库，不该有库参数）"
  else
    ok "vars.yml 没有 ${name}"
  fi
done

echo "③ harvest 负责采集与落盘"
block="$(svc harvest)"
has "${block}" '- *"--cost"' "harvest 传了 --cost"
has "${block}" '- *"--cost-interval"' "harvest 传了 --cost-interval"
has "${block}" '- *"\$\{COST_RUN_INTERVAL\}"' "账单间隔取 COST_RUN_INTERVAL"

printf '\n%d passed, %d failed\n' "${pass}" "${fail}"
[ "${fail}" -eq 0 ]
