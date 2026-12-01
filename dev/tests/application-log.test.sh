#!/usr/bin/env bash
# 回归测试：`ApplicationLog` 的日志帧能被**自己的规则**接住（而不是落 `raw_log` 兜底）。
#
# 钉四件事：
#   1. WPL 按信封 `family = ApplicationLog` 守卫命中，正文整段进 `raw`；
#   2. OML 产出 `log_type = application_log`，并**留住归属**（`family` / `unit` / `agent`）；
#   3. 落**专属分组** `log_application`（`application_log.json`），不混进安全日志池；
#   4. `sec_log.json` / `raw_log.json` 兜底分组**都收不到**这条记录。
#
# 为什么第 3/4 条单列：未命中时引擎不报错，只是静默落 `raw_log`；而命中却被 `*`
# 兜底接走时会混进 `sec_log.json`（安全日志池）—— 两种都很难从页面反查。
#
# 模型与 sink 默认取**栈里这份**（`sys/data-plane`）—— 它就是随版本发布的种子。
# 依赖 `wparse` 二进制（默认 dev/bin/wparse，可用 WPARSE 覆盖）。找不到时跳过。
#
#   dev/tests/application-log.test.sh
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
WPARSE="${WPARSE:-${STACK_ROOT}/dev/bin/wparse}"
DATA_PLANE="${STACK_ROOT}/sys/data-plane"

if [[ ! -x "${WPARSE}" ]]; then
  echo "skip: wparse not found or not executable: ${WPARSE}" >&2
  exit 0
fi
[[ -f "${DATA_PLANE}/models/wpl/application_log/parse.wpl" ]] || {
  echo "missing application_log WPL: ${DATA_PLANE}" >&2
  exit 1
}
[[ -f "${DATA_PLANE}/topology/sinks/business.d/log_std.toml" ]] || {
  echo "missing log_std sink: ${DATA_PLANE}" >&2
  exit 1
}
[[ -f "${DATA_PLANE}/topology/sinks/business.d/log_application.toml" ]] || {
  echo "missing log_application sink: ${DATA_PLANE}" >&2
  exit 1
}

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT INT TERM
WORK="${TMP}/work"
cp -R "${DATA_PLANE}" "${WORK}"
rm -rf "${WORK}/.run" "${WORK}/data"

# 引擎会对配置文件做全文 ${VAR} 替换（注释也算）——把带 ${...} 的注释行剥掉。
if [[ -f "${WORK}/models/knowledge/knowdb.toml" ]]; then
  grep -v '\${' "${WORK}/models/knowledge/knowdb.toml" > "${WORK}/models/knowledge/knowdb.clean.toml"
  mv "${WORK}/models/knowledge/knowdb.clean.toml" "${WORK}/models/knowledge/knowdb.toml"
fi
# 管理面配置在项目根 `wparse.local.toml`（batch 不启管理面），移除后不依赖 token 文件。
rm -f "${WORK}/wparse.local.toml"

# 只保留 file source，避免测试去 bind TCP/syslog 端口。
rm -rf "${WORK}/topology/sources"
mkdir -p "${WORK}/topology/sources"
cat > "${WORK}/topology/sources/file_1.toml" <<'EOF'
key = "file_1"
enable = true
connect = "file_src"
tags = []

[params]
base = "./data/in_dat"
data_format = "ndjson"
encode = "text"
file = "gen.dat"
EOF

# 三条日志路由：应用日志走专属 `log_application`（`oml = ["application_log"]`）；
# `log_std`（`oml = ["*"]`）与 `log_raw`（`oml = ["raw_log"]`）保留，
# 用来断言「没被兜底接走」。
rm -rf "${WORK}/topology/sinks/business.d"
mkdir -p "${WORK}/topology/sinks/business.d"
cp "${DATA_PLANE}/topology/sinks/business.d/log_application.toml" "${WORK}/topology/sinks/business.d/log_application.toml"
cp "${DATA_PLANE}/topology/sinks/business.d/log_std.toml" "${WORK}/topology/sinks/business.d/log_std.toml"
cp "${DATA_PLANE}/topology/sinks/business.d/log_raw.toml" "${WORK}/topology/sinks/business.d/log_raw.toml"

# monitor 原配置引用 ${WPARSE_VM_ENDPOINT}（本测试不跑它）：换成纯文件 sink，输出干净。
cat > "${WORK}/topology/sinks/infra.d/monitor.toml" <<'EOF'
[sink_group]
name = "monitor"
batch_size = 1
batch_timeout_ms = 300

[[sink_group.sinks]]
connect = "file_proto_text_sink"

[sink_group.sinks.params]
file = "monitor.dat"

[sink_group.sinks.expect]
max = 1.0
EOF

# 租户绑定：`defaults.toml` 的全局 tag 读 `WIST_TENANT_ID`（与其它用例同一条机制）。
printf 'WIST_TENANT_ID=1000000000000000001\n' > "${WORK}/.env"

mkdir -p "${WORK}/data/in_dat"
cat > "${WORK}/data/in_dat/gen.dat" <<'EOF'
{"schema":"v1","agent":"agent-host-abc123","ts":"2026-12-01T02:00:00Z","seq":7,"family":"ApplicationLog","unit":"application-log-42"} LOGRAW: 2026-12-01 10:00:00 ERROR order-service: failed to charge order 9f2c
EOF

"${WPARSE}" batch --work-root "${WORK}" >/dev/null

APP_OUT="${WORK}/data/out_dat/application_log.json"
LOG_OUT="${WORK}/data/out_dat/sec_log.json"
RAW_OUT="${WORK}/data/out_dat/raw_log.json"

[[ -f "${APP_OUT}" ]] || {
  echo "missing dedicated sink output: ${APP_OUT}（帧没被 log_application 专属分组接住）" >&2
  exit 1
}

fail=0
chk() { if [[ "$2" == "$3" ]]; then echo "  [OK]   $1"; else echo "  [FAIL] $1（期望 $2，实际 $3）"; fail=1; fi; }
has() { case "$2" in *"$1"*) echo "  [OK]   $3" ;; *) echo "  [FAIL] $3：$2"; fail=1 ;; esac; }
hasnt() { case "$2" in *"$1"*) echo "  [FAIL] $3（不该出现：$1）" ; fail=1 ;; *) echo "  [OK]   $3" ;; esac; }

line="$(head -n 1 "${APP_OUT}")"

chk "一帧进 → 一条记录出" "1" "$(wc -l < "${APP_OUT}" | tr -d ' ')"

# 第 1、2 条：命中本面的规则，归属留住。
has '"log_type":"application_log"' "${line}" "log_type 命中 application_log"
has '"family":"ApplicationLog"' "${line}" "信封 family 保留"
has '"unit":"application-log-42"' "${line}" "信封 unit 保留（哪条采集目录）"
has '"agent":"agent-host-abc123"' "${line}" "信封 agent 保留（哪台机器）"
has 'failed to charge order 9f2c' "${line}" "正文整段进 raw"

# 第 3、4 条：专属文件里有；安全日志池 `sec_log.json` 与兜底 `raw_log.json` 都没有。
if [[ -f "${LOG_OUT}" ]]; then
  hasnt '"family":"ApplicationLog"' "$(cat "${LOG_OUT}")" "sec_log 安全日志池未收到应用日志"
else
  echo "  [OK]   sec_log.json 未产生（没落安全日志池）"
fi
if [[ -f "${RAW_OUT}" ]]; then
  hasnt '"family":"ApplicationLog"' "$(cat "${RAW_OUT}")" "raw_log 兜底未收到这条记录"
else
  echo "  [OK]   raw_log.json 未产生（没被兜底）"
fi

if [[ "${fail}" -ne 0 ]]; then
  echo
  echo "输出："
  cat "${APP_OUT}"
  [[ -f "${LOG_OUT}" ]] && { echo "sec_log："; cat "${LOG_OUT}"; }
  [[ -f "${RAW_OUT}" ]] && { echo "raw_log："; cat "${RAW_OUT}"; }
  exit 1
fi

echo
echo "application log test passed"
