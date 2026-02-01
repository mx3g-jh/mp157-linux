#!/bin/bash

# BuildRoot 编译脚本
# 默认配置: stm32mp1_atk_defconfig
# 默认并行任务数: 16

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== BuildRoot 编译脚本 ==="
echo "工作目录: $SCRIPT_DIR"

cd "$SCRIPT_DIR"

# 默认配置
CONFIG="stm32mp1_atk_defconfig"
JOBS=16

# 解析参数
while getopts "c:j:h" opt; do
    case $opt in
        c) CONFIG="$OPTARG" ;;
        j) JOBS="$OPTARG" ;;
        h)
            echo "用法: $0 [-c <config>] [-j <jobs>]"
            echo "  -c  配置文件名 (默认: stm32mp1_atk_defconfig)"
            echo "  -j  并行任务数 (默认: 16)"
            echo "  -h  显示帮助"
            exit 0
            ;;
        \?) exit 1 ;;
    esac
done

echo "配置: $CONFIG"
echo "并行任务数: $JOBS"
echo

# 1. 加载配置
echo "[1/3] 加载配置: $CONFIG"
make $CONFIG

# 2. 构建
echo "[2/3] 开始构建 (make -j$JOBS)..."
make -j$JOBS

# 3. 完成
echo "[3/3] 构建完成!"
echo
echo "输出文件位置: $SCRIPT_DIR/output/images/"
ls -lh "$SCRIPT_DIR/output/images/"

echo
echo "=== 完成 ==="
