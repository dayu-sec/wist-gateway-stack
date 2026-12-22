#!/usr/bin/env bash
# 提取 Compose 的实际初始化循环，在仓库内的临时工作根模拟多次启动。
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
tmp="$(mktemp -d "$PWD/.seed-init.XXXXXXXX")"
trap 'find "$tmp" -depth -delete' EXIT
awk '
  /^        for d in conf .*; do$/ { active = 1 }
  active { print }
  active && /^        done$/ { exit }
' sys/docker-compose.yml | sed -e 's/\$\$/$/g' -e 's#/seed/#./seed/#g' -e 's#/data/#./data/#g' > "$tmp/init.sh"
[[ -s "$tmp/init.sh" ]] || { echo "未找到种子初始化循环" >&2; exit 1; }

cd "$tmp"
dirs=(conf connectors/source.d connectors/sink.d models topology/sources topology/sinks)
restart() { sh -e init.sh; }
fail() { echo "失败：$1" >&2; exit 1; }

for d in "${dirs[@]}"; do
  mkdir -p "seed/$d/nested"
  echo DEFAULT > "seed/$d/default"
  echo ORIGINAL > "seed/$d/nested/adm.oml"
done
restart
for d in "${dirs[@]}"; do
  diff -r "seed/$d" "data/$d" || fail "$d 首次初始化不完整"
  # 模拟发布删除旧文件、修改已有文件、添加自定义文件，以及新版种子增加文件。
  mv "data/$d/default" "data/$d/custom"
  echo REMOTE > "data/$d/nested/adm.oml"
  echo NEW > "seed/$d/new"
done
cp -R data expected
restart
restart
diff -r expected data || fail "重启改变了已发布的内容"

# 每次只移走一个目录，检查同级目录也未受影响。
for d in "${dirs[@]}"; do
  mv "data/$d" saved
  restart
  diff -r "seed/$d" "data/$d" || fail "$d 整目录缺失后未恢复默认"
  mv "data/$d" "backup-${d//\//-}"
  mv saved "data/$d"
  diff -r expected data || fail "恢复 $d 时修改了其他目录"
done
mv data published
for d in "${dirs[@]}"; do
  mkdir -p "data/$d"
done
restart
for d in "${dirs[@]}"; do
  [[ -d "data/$d" && -z "$(ls -A "data/$d")" ]] || fail "$d 空目录被修改"
done
echo "种子初始化门禁通过（六个目录）"
