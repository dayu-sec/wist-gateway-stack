#!/usr/bin/env bash
# 数据面配置自检（薄壳）：挑本机 triple 的预编译件；没有就回落到源码现编（开发态）。
#
# 逻辑全在 Rust：`tools/stackcheck/src/data_plane.rs`（`wist-stackcheck data-plane`）。
# 判据仍然在引擎（`wparse check`，见 wp-labs/warp-parse#375），本脚本只负责：
# 把调用路由到随包的 `bin/<triple>/wist-stackcheck`（开发态没有预编译件时 cargo run）。
#
# 用法：
#   ./scripts/check-data-plane.sh [--image <ref>] [--seed <dir>] [--work <dir>]
#   CI 用公开源：--image ghcr.io/wp-labs/warp-parse:<WPARSE_TAG>
#   详见：wist-stackcheck data-plane --help
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

case "$(uname -s)-$(uname -m)" in
  Linux-aarch64 | Linux-arm64) triple="aarch64-unknown-linux-musl" ;;
  Linux-x86_64 | Linux-amd64) triple="x86_64-unknown-linux-musl" ;;
  Darwin-arm64) triple="aarch64-apple-darwin" ;;
  *)
    echo "没有 $(uname -s)-$(uname -m) 的 stackcheck 预编译件；已支持：Linux-aarch64 / Linux-x86_64 / Darwin-arm64" >&2
    exit 2
    ;;
esac

BIN="${ROOT}/bin/${triple}/wist-stackcheck"

if [ -x "${BIN}" ]; then
  # 先自报版本：预编译件可能是别的架构（手工拷错 / 平台包拿错），
  # 失败就明确说架构问题，而不是让 `exec` 报 126/127 让人去猜。
  if ! "$BIN" --version >/dev/null 2>&1; then
    echo "预编译件无法执行：${BIN}" >&2
    echo "  （本机 triple=${triple}；多半是包里的二进制属于别的平台）" >&2
    echo "  处置：换对应平台的包，或删掉该文件改走下面的 cargo 回落" >&2
    exit 2
  fi
  # 老包里的二进制可能还没有 `data-plane` 子命令（只在本地源码升级、没重新打包时）：
  # 再探一下能力，别把用户推进「未知参数：data-plane」的歧义里。
  if ! "$BIN" data-plane --help >/dev/null 2>&1; then
    echo "预编译件不支持 data-plane 子命令（包与源码不同步）：${BIN}" >&2
    echo "  处置：重新构建（cargo build --release --manifest-path tools/stackcheck/Cargo.toml）或用新包" >&2
    exit 2
  fi
  exec "$BIN" data-plane --root "$ROOT" "$@"
fi

# 开发态回落：仓里带源码就现编现跑（发布包里一定带预编译件，不会走到这里）。
if [ -f "${ROOT}/tools/stackcheck/Cargo.toml" ] && command -v cargo >/dev/null 2>&1; then
  echo "（bin/${triple}/wist-stackcheck 不存在，回落到 cargo run）" >&2
  exec cargo run --quiet --manifest-path "${ROOT}/tools/stackcheck/Cargo.toml" -- \
    data-plane --root "$ROOT" "$@"
fi

echo "缺少 stackcheck 预编译件：${BIN}" >&2
echo "  处置：重新解包部署包（bin/ 随包发布），或安装 cargo 走源码回落" >&2
exit 2
