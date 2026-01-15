#!/bin/bash

# STM32MP157 Device Check and Flash Script
# 支持多个flash layout文件

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"

# 默认使用基本的flash layout
FLASH_LAYOUT_FILE="tf-a.tsv"

# 解析命令行参数
while [[ $# -gt 0 ]]; do
    case $1 in
        --with-fs|--filesystem)
            FLASH_LAYOUT_FILE="tf-a-with-FileSystem.tsv"
            shift
            ;;
        --basic)
            FLASH_LAYOUT_FILE="tf-a.tsv"
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --basic          Use basic flash layout (TF-A + U-Boot only) [default]"
            echo "  --with-fs        Use complete flash layout (includes filesystem)"
            echo "  --filesystem     Same as --with-fs"
            echo "  -h, --help       Show this help"
            echo ""
            echo "Available flash layouts:"
            echo "  tf-a.tsv                    - Basic: TF-A + U-Boot (6 partitions)"
            echo "  tf-a-with-FileSystem.tsv    - Complete: + bootfs + rootfs (8 partitions)"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use -h or --help for usage information"
            exit 1
            ;;
    esac
done

echo "=== STM32MP157 设备检测和烧录脚本 ==="
echo "使用的 Flash Layout: $FLASH_LAYOUT_FILE"
echo

# 检查flash layout文件是否存在
FLASH_LAYOUT_PATH="${BUILD_DIR}/${FLASH_LAYOUT_FILE}"
if [ ! -f "$FLASH_LAYOUT_PATH" ]; then
    echo "❌ 错误: Flash layout文件不存在: $FLASH_LAYOUT_PATH"
    echo "请先运行 ./build.sh -a 进行构建"
    exit 1
fi

echo "📄 Flash Layout 内容 ($FLASH_LAYOUT_FILE):"
cat "$FLASH_LAYOUT_PATH"
echo

# 显示文件信息
if [ "$FLASH_LAYOUT_FILE" = "tf-a.tsv" ]; then
    echo "📋 此配置包含 (6个分区):"
    echo "  ✅ 0x01: TF-A (serialboot) - USB DFU"
    echo "  ✅ 0x03: U-Boot - USB DFU"
    echo "  ✅ 0x04: TF-A (trusted) - eMMC boot1"
    echo "  ✅ 0x05: TF-A (trusted) - eMMC boot2"
    echo "  ✅ 0x06: U-Boot - eMMC 主分区"
elif [ "$FLASH_LAYOUT_FILE" = "tf-a-with-FileSystem.tsv" ]; then
    echo "📋 此配置包含 (8个分区):"
    echo "  ✅ 0x01: TF-A (serialboot) - USB DFU"
    echo "  ✅ 0x03: U-Boot - USB DFU"
    echo "  ✅ 0x04: TF-A (trusted) - eMMC boot1"
    echo "  ✅ 0x05: TF-A (trusted) - eMMC boot2"
    echo "  ✅ 0x06: U-Boot - eMMC 主分区"
    echo "  ✅ 0x21: Boot FS - eMMC"
    echo "  ✅ 0x22: Root FS - eMMC"
fi
echo

# 命令1: 列出USB设备
echo "🔍 步骤1: 检查USB设备连接"
echo "STM32_Programmer_CLI -l usb"
echo

STM32_Programmer_CLI -l usb

echo
echo "========================================"
echo

# 命令2: 写入flash layout文件
echo "🔥 步骤2: 执行Flash Layout烧录"
echo "STM32_Programmer_CLI -c port=usb1 -w ${FLASH_LAYOUT_PATH}"
echo

read -p "确认开始烧录？(按Enter继续，Ctrl+C取消) "

STM32_Programmer_CLI -c port=usb1 -w "$FLASH_LAYOUT_PATH"

echo
echo "========================================"
echo "🎉 Flash Layout 自动烧录完成！"
echo

if [ "$FLASH_LAYOUT_FILE" = "tf-a.tsv" ]; then
    echo "📋 已烧录的分区 (基础配置):"
    echo "✅ 0x01: TF-A (serialboot) - USB DFU引导"
    echo "✅ 0x03: U-Boot - USB DFU引导"
    echo "✅ 0x04: TF-A (trusted) - eMMC boot1"
    echo "✅ 0x05: TF-A (trusted) - eMMC boot2"
    echo "✅ 0x06: U-Boot - eMMC 主分区"
    echo
    echo "💡 此配置只包含引导文件，不包含Linux文件系统"
elif [ "$FLASH_LAYOUT_FILE" = "tf-a-with-FileSystem.tsv" ]; then
    echo "📋 已烧录的分区 (完整配置):"
    echo "✅ 0x01: TF-A (serialboot) - USB DFU引导"
    echo "✅ 0x03: U-Boot - USB DFU引导"
    echo "✅ 0x04: TF-A (trusted) - eMMC boot1"
    echo "✅ 0x05: TF-A (trusted) - eMMC boot2"
    echo "✅ 0x06: U-Boot - eMMC 主分区"
    echo "✅ 0x21: Boot FS - Linux引导文件系统"
    echo "✅ 0x22: Root FS - Linux根文件系统"
    echo
    echo "💡 此配置包含完整的Linux系统"
fi

echo "🔄 下一步操作:"
echo "1. 设置 BOOT0=0, BOOT1=0 (切换到正常启动模式)"
echo "2. 重新上电开发板"
if [ "$FLASH_LAYOUT_FILE" = "tf-a.tsv" ]; then
    echo "3. 系统将从TF-A + U-Boot启动 (需要额外安装Linux文件系统)"
else
    echo "3. 系统将完整启动Linux"
fi