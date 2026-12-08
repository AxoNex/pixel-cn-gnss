#!/bin/sh
# ============================================================
# Pixel 国内 GNSS 修复 — 构建脚本
#
# 用法:
#   sh build.sh            # 本地构建, 输出 pixel-cn-gnss-<version>.zip
#   sh build.sh --canary   # CI canary 构建, 输出 pixel-cn-gnss-canary.zip
#
# 模块本体只有 shell 脚本与 vendor 配置, 无需编译, 仅做打包。
# ============================================================
set -eu

MODULE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$MODULE_DIR"

CANARY=0
while [ $# -gt 0 ]; do
    case "$1" in
        --canary) CANARY=1 ;;
        --help) echo "用法: sh build.sh [--canary]"; exit 0 ;;
        *) echo "未知参数: $1" >&2; exit 1 ;;
    esac
    shift
done

# 版本: 从 module.prop 读取 (单一事实源)
RAW_VERSION=$(grep '^version=' module.prop | cut -d= -f2)
[ -n "$RAW_VERSION" ] || { echo "!! 无法从 module.prop 读取 version" >&2; exit 1; }
# module.prop 的 version 可能带 v 前缀 (如 v1.1), 产物名统一去掉
VERSION=${RAW_VERSION#v}

# 只打包运行时需要的文件; LICENSE 随附以满足 Apache-2.0 分发要求
FILES="module.prop customize.sh service.sh vendor LICENSE"
for f in $FILES; do
    [ -e "$f" ] || { echo "!! 缺少打包文件: $f" >&2; exit 1; }
done

if [ "$CANARY" = 1 ]; then
    OUT="pixel-cn-gnss-canary.zip"
else
    OUT="pixel-cn-gnss-${VERSION}.zip"
fi
rm -f "$OUT"

echo "==> 打包 ${OUT} (版本 ${RAW_VERSION})"
# -X 去掉文件系统额外属性, 让 zip 内容更稳定
zip -r -X "$OUT" $FILES

echo "==> 完成: ${MODULE_DIR}/${OUT}"
