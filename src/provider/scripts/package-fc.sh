#!/usr/bin/env bash
# 打函数计算的代码包：把 provider 编成一个名为 bootstrap 的静态二进制，
# 和它一起压成 zip。custom runtime 只认 zip 根目录下的 bootstrap。
#
# 用法：scripts/package-fc.sh [输出目录]
set -euo pipefail

cd "$(dirname "$0")/.."

out_dir="${1:-dist-fc}"
rm -rf "$out_dir"
mkdir -p "$out_dir"

# linux/amd64 静态链接：FC 的 custom.debian12 不保证 glibc 版本。
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
  go build -trimpath -ldflags="-s -w" -o "$out_dir/bootstrap" ./cmd/server

chmod +x "$out_dir/bootstrap"
(cd "$out_dir" && zip -q -r code.zip bootstrap)

echo "代码包：$(pwd)/$out_dir/code.zip"
ls -lh "$out_dir/code.zip" | awk '{print "大小：" $5}'
