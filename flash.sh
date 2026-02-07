#!/bin/bash

# 默认配置
FLASH_LAYOUT_FILE="tf-a.tsv"
FLASH_LAYOUT_DESC="基础配置 (TF-A + U-Boot)"
USB_PORT="usb1"

# 解析命令行参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -b)
            if [[ "$2" == "1" ]]; then
                FLASH_LAYOUT_FILE="tf-a.tsv"
                FLASH_LAYOUT_DESC="基础配置 (TF-A + U-Boot)"
                shift 2
            elif [[ "$2" == "2" ]]; then
                FLASH_LAYOUT_FILE="tf-a-with-FileSystem.tsv"
                FLASH_LAYOUT_DESC="完整配置 (TF-A + U-Boot + 文件系统)"
                shift 2
            else
                echo "错误: -b 参数必须是 1 或 2"
                echo "  -b 1: 基础配置 (tf-a.tsv)"
                echo "  -b 2: 完整配置 (tf-a-with-FileSystem.tsv)"
                exit 1
            fi
            ;;
        -p)
            USB_PORT="$2"
            shift 2
            ;;
        -l)
            echo "列出USB设备:"
            echo "执行命令: STM32_Programmer_CLI -l usb"
            echo
            STM32_Programmer_CLI -l usb
            exit 0
            ;;
        --with-fs|--filesystem)
            FLASH_LAYOUT_FILE="tf-a-with-FileSystem.tsv"
            FLASH_LAYOUT_DESC="完整配置 (TF-A + U-Boot + 文件系统)"
            shift
            ;;
        --basic)
            FLASH_LAYOUT_FILE="tf-a.tsv"
            FLASH_LAYOUT_DESC="基础配置 (TF-A + U-Boot)"
            shift
            ;;
        -h|--help)
            echo "STM32MP157 烧录脚本"
            echo "用法: $0 [选项]"
            echo ""
            echo "选项:"
            echo "  -l               列出USB设备"
            echo "  -b 1             基础配置 (默认)"
            echo "  -b 2             完整配置 (含文件系统)"
            echo "  -p <port>        USB端口 (默认: usb1)"
            echo ""
            echo "示例:"
            echo "  $0               # 默认烧录"
            echo "  $0 -b 2          # 完整配置"
            echo "  $0 -p usb2       # 指定端口"
            echo "  $0 -l            # 列出设备"
            exit 0
            ;;
        *)
            echo "未知选项: $1"
            echo "使用 -h 或 --help 查看帮助信息"
            exit 1
            ;;
    esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"

# Resolve STM32_Programmer_CLI tool:
# Priority: environment variable `STM32_CLI` (full path) -> available in PATH -> default bundled path under repo tools/
command_exists() { command -v "$1" >/dev/null 2>&1; }

DEFAULT_USER_CLI="/Users/mx3g/work_space/STM32CubeProgrammer/STM32CubeProgrammer.app/Contents/Resources/bin/STM32_Programmer_CLI"
DEFAULT_STM32_CLI="${SCRIPT_DIR}/tools/STM32_Programmer_CLI"
if [ -n "${STM32_CLI:-}" ] && [ -x "${STM32_CLI}" ]; then
    STM32_CLI_CMD="${STM32_CLI}"
elif command_exists STM32_Programmer_CLI; then
    STM32_CLI_CMD="STM32_Programmer_CLI"
elif [ -x "${DEFAULT_USER_CLI}" ]; then
    STM32_CLI_CMD="${DEFAULT_USER_CLI}"
elif [ -x "${DEFAULT_STM32_CLI}" ]; then
    STM32_CLI_CMD="${DEFAULT_STM32_CLI}"
else
    echo "错误: 未找到 STM32_Programmer_CLI 工具。"
    echo "请安装该工具或设置环境变量 STM32_CLI 指向可执行文件。"
    echo "尝试的默认位置: $DEFAULT_USER_CLI 或 $DEFAULT_STM32_CLI"
    exit 1
fi

echo "STM32MP157 烧录脚本"
echo "=================================="

# 步骤1: 列出USB设备
echo "步骤1: 检查USB设备连接"
echo "执行命令: STM32_Programmer_CLI -l usb"
echo

"$STM32_CLI_CMD" -l usb 2>/dev/null

echo
echo "=================================="

# 显示选择的配置
echo "选择的配置: $FLASH_LAYOUT_DESC"
echo "Flash Layout 文件: $FLASH_LAYOUT_FILE"
echo "USB端口: $USB_PORT"
echo

# 检查flash layout文件
FLASH_LAYOUT_PATH="${BUILD_DIR}/${FLASH_LAYOUT_FILE}"
if [ ! -f "$FLASH_LAYOUT_PATH" ]; then
    echo "错误: Flash layout 文件不存在: $FLASH_LAYOUT_PATH"
    echo "请先运行 ./build.sh -a 进行编译构建"
    exit 1
fi

echo "Flash Layout 文件内容:"
cat "$FLASH_LAYOUT_PATH"
echo

# 检查需要的二进制文件
echo "检查所需的固件文件..."
echo "- TF-A 文件: build/tf-a-stm32mp157d-atk-serialboot.stm32"
if [ -f "${BUILD_DIR}/tf-a-stm32mp157d-atk-serialboot.stm32" ]; then
    TF_A_SIZE=$(stat -c%s "${BUILD_DIR}/tf-a-stm32mp157d-atk-serialboot.stm32" 2>/dev/null || echo "未知")
    echo "  状态: 存在 (大小: ${TF_A_SIZE} 字节)"
else
    echo "  状态: 不存在"
    exit 1
fi

echo "- U-Boot 文件: build/u-boot.stm32"
if [ -f "${BUILD_DIR}/u-boot.stm32" ]; then
    UBOOT_SIZE=$(stat -c%s "${BUILD_DIR}/u-boot.stm32" 2>/dev/null || echo "未知")
    echo "  状态: 存在 (大小: ${UBOOT_SIZE} 字节)"
else
    echo "  状态: 不存在"
    exit 1
fi
echo

# 根据选择的flash layout文件显示相应的分区信息
if [ "$FLASH_LAYOUT_FILE" = "tf-a.tsv" ]; then
    echo "将要执行的烧录操作 (基础配置):"
    echo "- 分区 0x01: TF-A (用于USB DFU引导)"
    echo "- 分区 0x03: U-Boot (用于USB DFU引导)"
    echo "- 分区 0x04: TF-A (用于eMMC boot1)"
    echo "- 分区 0x05: TF-A (用于eMMC boot2)"
    echo "- 分区 0x06: U-Boot (用于eMMC主分区)"
elif [ "$FLASH_LAYOUT_FILE" = "tf-a-with-FileSystem.tsv" ]; then
    echo "将要执行的烧录操作 (完整配置):"
    echo "- 分区 0x01: TF-A (用于USB DFU引导)"
    echo "- 分区 0x03: U-Boot (用于USB DFU引导)"
    echo "- 分区 0x04: TF-A (用于eMMC boot1)"
    echo "- 分区 0x05: TF-A (用于eMMC boot2)"
    echo "- 分区 0x06: U-Boot (用于eMMC主分区)"
    echo "- 分区 0x21: Boot 文件系统"
    echo "- 分区 0x22: Root 文件系统"
fi
echo

# 检查设备连接状态
if ! "$STM32_CLI_CMD" -l usb 2>/dev/null | grep -q "Total number of available STM32 device"; then
    echo
    echo "警告: 无法检测USB设备，请确认:"
    echo "- 开发板已连接到电脑"
    echo "- 开发板处于USB DFU模式 (BOOT0=1, BOOT1=1)"
    echo "- USB线缆连接正常"
    echo
    read -p "是否继续？(按Enter继续，或Ctrl+C取消): "
fi
echo

# 烧录
echo "=================================="
echo "步骤2: 开始烧录固件"
echo "执行命令: STM32_Programmer_CLI -c port=$USB_PORT -w $FLASH_LAYOUT_FILE"
echo
echo "注意: 这个过程可能需要几秒钟时间，请耐心等待..."
echo

read -p "确认开始烧录？(按Enter继续，或Ctrl+C取消): "

echo
echo "开始执行烧录命令..."
echo "=================================="

"$STM32_CLI_CMD" -c port="$USB_PORT" -w "$FLASH_LAYOUT_PATH"

BURN_RESULT=$?

echo
echo "=================================="

if [ $BURN_RESULT -eq 0 ]; then
    echo "烧录结果: 成功!"
    echo
    echo "已烧录的文件:"
    echo "- TF-A (Trusted Firmware-A): 用于安全引导"
    echo "- U-Boot: 引导加载器"
    echo
    echo "烧录到的分区:"
    echo "- USB DFU分区 (0x01, 0x03): 用于USB引导"
    echo "- eMMC分区 (0x04, 0x05, 0x06): 用于存储设备引导"
    echo
    echo "=================================="
    echo "下一步操作:"
    echo "1. 设置跳线帽:"
    echo "   - BOOT0 = 0 (从主闪存启动)"
    echo "   - BOOT1 = 0 (正常启动模式)"
    echo
    echo "2. 重新上电开发板:"
    echo "   - 断开USB连接"
    echo "   - 重新连接电源"
    echo
    echo "3. 观察启动过程:"
    echo "   - 系统将从TF-A开始启动"
    echo "   - 然后加载U-Boot"
    echo "   - U-Boot将尝试加载Linux内核"
    echo
    echo "4. 如果启动失败:"
    echo "   - 检查串口输出信息"
    echo "   - 确认BOOT跳线设置正确"
    echo "   - 验证固件文件完整性"
else
    echo "烧录结果: 失败!"
    echo "错误码: $BURN_RESULT"
    echo
    echo "可能的解决方案:"
    echo "1. 检查USB连接是否正常"
    echo "2. 确认开发板处于DFU模式"
    echo "3. 验证固件文件是否存在且完整"
    echo "4. 尝试重新运行脚本"
    exit 1
fi