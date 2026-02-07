#!/bin/bash
set -e

# 默认参数
SIZE=20
UIMAGE="build/uImage"
DTB="build/stm32mp157d-atk.dtb"

# 解析参数
while getopts "d:u:s:h" opt; do
    case $opt in
        d) DTB="$OPTARG" ;;
        u) UIMAGE="$OPTARG" ;;
        s) SIZE="$OPTARG" ;;
        h)
            echo "Usage: $0 [-u <uImage>] [-d <dtb>] [-s <size>]"
            echo "  -u  uImage file path (default: build/uImage)"
            echo "  -d  dtb file path (default: build/stm32mp157d-atk.dtb)"
            echo "  -s  filesystem size in MB (default: 20)"
            exit 0
            ;;
        \?) exit 1 ;;
    esac
done

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
WORK_DIR="$BUILD_DIR/bootfs"

# 如果传入的是相对路径，则把 UIMAGE 和 DTB 转换为基于脚本目录的绝对路径
if [[ "$UIMAGE" != /* ]]; then
    UIMAGE="$SCRIPT_DIR/$UIMAGE"
fi
if [[ "$DTB" != /* ]]; then
    DTB="$SCRIPT_DIR/$DTB"
fi

# 检查源文件
if [ ! -f "$UIMAGE" ]; then
    echo "Error: uImage not found: $UIMAGE"
    exit 1
fi

if [ ! -f "$DTB" ]; then
    echo "Error: dtb not found: $DTB"
    exit 1
fi

echo "=== Create BootFS ==="
echo "uImage: $UIMAGE ($(du -h "$UIMAGE" | cut -f1))"
echo "dtb: $DTB ($(du -h "$DTB" | cut -f1))"
echo "size: ${SIZE}MB"

# 创建工作目录
mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

# 如果已挂载，先卸载
if mountpoint -q bootfd/ 2>/dev/null; then
    echo "Unmounting existing mount..."
    sudo umount bootfd/
fi

# 清理旧的损坏文件
if [ -f bootfs.ext4 ]; then
    echo "Removing old bootfs.ext4..."
    rm -f bootfs.ext4
fi

# 创建文件系统
echo "Creating bootfs.ext4 (${SIZE}MB)..."
dd if=/dev/zero of=bootfs.ext4 bs=1M count=$SIZE status=progress
mkfs.ext4 -F -L bootfs bootfs.ext4

# 挂载并复制文件
echo "Mounting and copying files..."
sudo mkdir -p bootfd

# 检查是否已挂载，如果已挂载则先卸载
if mountpoint -q bootfd/ 2>/dev/null; then
    echo "bootfd/ is already mounted, unmounting first..."
    sudo umount bootfd/
fi

# 检查并修复文件系统（处理 "Structure needs cleaning" 错误）
echo "Checking filesystem..."
sudo e2fsck -p bootfs.ext4 2>/dev/null || true

sudo mount bootfs.ext4 bootfd/
sudo cp "$UIMAGE" bootfd/
sudo cp "$DTB" bootfd/

# 验证
echo "Files in bootfs:"
ls -lh bootfd/

# 卸载
echo "Unmounting..."
sudo umount bootfd/
sudo rm -rf bootfd

# 复制到 build 目录
cp bootfs.ext4 "$BUILD_DIR/"
echo "Copy bootfs.ext4 to $BUILD_DIR/"

# 完全清理工作目录
cd "$BUILD_DIR"
rm -rf bootfs

echo "=== Done ==="
echo "Output: $BUILD_DIR/bootfs.ext4"
