#!/usr/bin/env bash
# 运行本栈全部脚本回归测试（`dev/tests/*.test.sh`）。
#
# 统一入口：`gx run test`（定义在 `sys/workflows/operators.gxl`）就是调这个脚本。
# 不在别处维护测试清单 —— 新增 `dev/tests/*.test.sh` 自动进入全量运行。
#
# 用法：
#   ./dev/tests/run-all.sh              # 全部
#   ./dev/tests/run-all.sh local-gates  # 只跑文件名包含该子串的用例（可传多个）
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
STACK_ROOT="$(cd "$(dirname "${SELF}")/../.." && pwd)"
cd "${STACK_ROOT}"

tests=()
if [[ "$#" -eq 0 ]]; then
  for file in dev/tests/*.test.sh; do
    [[ -f "${file}" ]] && tests+=("${file}")
  done
else
  for file in dev/tests/*.test.sh; do
    [[ -f "${file}" ]] || continue
    base="$(basename "${file}")"
    for arg in "$@"; do
      case "${base}" in
        *"${arg}"*)
          tests+=("${file}")
          break
          ;;
      esac
    done
  done
fi

if [[ "${#tests[@]}" -eq 0 ]]; then
  echo "没有匹配的测试脚本：dev/tests/*.test.sh $*" >&2
  exit 1
fi

total=0
failed=0
failed_names=()

for t in "${tests[@]}"; do
  total=$((total + 1))
  echo "== ${t}"
  if bash "${t}"; then
    echo "PASS ${t}"
  else
    status=$?
    echo "FAIL ${t}（exit ${status}）" >&2
    failed=$((failed + 1))
    failed_names+=("${t}")
  fi
done

echo
if [[ "${failed}" -ne 0 ]]; then
  echo "测试失败：${failed}/${total}" >&2
  for name in "${failed_names[@]}"; do
    echo "  - ${name}" >&2
  done
  exit 1
fi

echo "全部通过：${total} 个脚本测试"
