#!/bin/bash

# STM32MP157 工具链安装脚本
# 功能：下载、解压工具链并配置环境变量

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 工具链信息
TOOLCHAIN_URL="https://developer.arm.com/-/media/files/downloads/gnu-a/9.2-2019.12/binrel/gcc-arm-9.2-2019.12-x86_64-arm-none-linux-gnueabihf.tar.xz"
TOOLCHAIN_NAME="gcc-arm-9.2-2019.12-x86_64-arm-none-linux-gnueabihf"
INSTALL_DIR="$HOME/GCC"
TAR_FILE="${TOOLCHAIN_NAME}.tar.xz"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}STM32MP157 工具链安装脚本${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# 检查工具链是否已存在于环境中
echo -e "${YELLOW}检查工具链是否已在环境中存在...${NC}"
if command -v arm-none-linux-gnueabihf-gcc &> /dev/null; then
    echo -e "${GREEN}✓ 工具链已在环境中存在${NC}"
    arm-none-linux-gnueabihf-gcc --version
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}无需安装，工具链已存在！${NC}"
    echo -e "${GREEN}========================================${NC}"
    exit 0
fi

echo -e "${YELLOW}工具链不存在，开始安装流程...${NC}"
echo ""

# 检查依赖
echo -e "${YELLOW}[1/5] 检查依赖包...${NC}"
if ! dpkg -l | grep -q "^ii.*lsb-core"; then
    echo -e "${YELLOW}正在安装 lsb-core...${NC}"
    sudo apt-get install -y lsb-core
fi

if ! dpkg -l | grep -q "^ii.*lib32stdc++6"; then
    echo -e "${YELLOW}正在安装 lib32stdc++6...${NC}"
    sudo apt-get install -y lib32stdc++6
fi
echo -e "${GREEN}依赖检查完成${NC}"
echo ""

sudo apt-get install device-tree-compiler

# 创建安装目录
echo -e "${YELLOW}[2/5] 创建安装目录...${NC}"
mkdir -p "$INSTALL_DIR"
echo -e "${GREEN}安装目录: $INSTALL_DIR${NC}"
echo ""

# 下载工具链
echo -e "${YELLOW}[3/5] 下载工具链...${NC}"
if [ -f "$TAR_FILE" ]; then
    echo -e "${YELLOW}发现已存在的工具链文件: $TAR_FILE${NC}"
    read -p "是否重新下载？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -f "$TAR_FILE"
        echo "正在下载工具链..."
        wget -O "$TAR_FILE" "$TOOLCHAIN_URL" || {
            echo -e "${RED}下载失败！${NC}"
            exit 1
        }
    else
        echo "使用已存在的工具链文件"
    fi
else
    echo "正在下载工具链..."
    wget -O "$TAR_FILE" "$TOOLCHAIN_URL" || {
        echo -e "${RED}下载失败！${NC}"
        exit 1
    }
fi
echo -e "${GREEN}下载完成${NC}"
echo ""

# 解压工具链
echo -e "${YELLOW}[4/5] 解压工具链...${NC}"
if [ -d "$INSTALL_DIR/$TOOLCHAIN_NAME" ]; then
    echo -e "${YELLOW}目标目录已存在: $INSTALL_DIR/$TOOLCHAIN_NAME${NC}"
    read -p "是否删除并重新解压？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -rf "$INSTALL_DIR/$TOOLCHAIN_NAME"
        echo "正在解压..."
        tar -xf "$TAR_FILE" -C "$INSTALL_DIR" || {
            echo -e "${RED}解压失败！${NC}"
            exit 1
        }
    else
        echo "跳过解压，使用已存在的目录"
    fi
else
    echo "正在解压..."
    tar -xf "$TAR_FILE" -C "$INSTALL_DIR" || {
        echo -e "${RED}解压失败！${NC}"
        exit 1
    }
fi
echo -e "${GREEN}解压完成${NC}"
echo ""

# 配置环境变量
echo -e "${YELLOW}[5/5] 配置环境变量...${NC}"
TOOLCHAIN_BIN="$INSTALL_DIR/$TOOLCHAIN_NAME/bin"
ENV_LINE="export PATH=\$HOME/GCC/$TOOLCHAIN_NAME/bin:\$PATH"

# 检查是否已存在
if grep -q "GCC/$TOOLCHAIN_NAME/bin" ~/.bashrc 2>/dev/null; then
    echo -e "${YELLOW}环境变量已存在于 ~/.bashrc${NC}"
    read -p "是否更新？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        # 删除旧的环境变量行
        sed -i "/GCC\/$TOOLCHAIN_NAME\/bin/d" ~/.bashrc
        # 添加新的环境变量
        echo "" >> ~/.bashrc
        echo "# STM32MP157 工具链环境变量" >> ~/.bashrc
        echo "$ENV_LINE" >> ~/.bashrc
        echo -e "${GREEN}环境变量已更新${NC}"
    else
        echo "保持现有环境变量配置"
    fi
else
    # 添加环境变量
    echo "" >> ~/.bashrc
    echo "# STM32MP157 工具链环境变量" >> ~/.bashrc
    echo "$ENV_LINE" >> ~/.bashrc
    echo -e "${GREEN}环境变量已添加到 ~/.bashrc${NC}"
fi

# 临时设置当前会话的环境变量
export PATH="$TOOLCHAIN_BIN:$PATH"
echo ""

# 检查工具链是否已存在
echo -e "${YELLOW}检查工具链是否已在环境中存在...${NC}"
if command -v arm-none-linux-gnueabihf-gcc &> /dev/null; then
    echo -e "${GREEN}✓ 工具链已在环境中存在${NC}"
    arm-none-linux-gnueabihf-gcc --version
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}无需安装，工具链已存在！${NC}"
    echo -e "${GREEN}========================================${NC}"
    exit 0
fi

echo -e "${YELLOW}工具链不存在，开始安装流程...${NC}"
echo ""

# 检查依赖
echo -e "${YELLOW}[1/5] 检查依赖包...${NC}"
if ! dpkg -l | grep -q "^ii.*lsb-core"; then
    echo -e "${YELLOW}正在安装 lsb-core...${NC}"
    sudo apt-get install -y lsb-core
fi

if ! dpkg -l | grep -q "^ii.*lib32stdc++6"; then
    echo -e "${YELLOW}正在安装 lib32stdc++6...${NC}"
    sudo apt-get install -y lib32stdc++6
fi
echo -e "${GREEN}依赖检查完成${NC}"
echo ""

# 创建安装目录
echo -e "${YELLOW}[2/5] 创建安装目录...${NC}"
mkdir -p "$INSTALL_DIR"
echo -e "${GREEN}安装目录: $INSTALL_DIR${NC}"
echo ""

# 下载工具链
echo -e "${YELLOW}[3/5] 下载工具链...${NC}"
echo "正在下载工具链..."
wget -O "$TAR_FILE" "$TOOLCHAIN_URL" || {
    echo -e "${RED}下载失败！${NC}"
    exit 1
}
echo -e "${GREEN}下载完成${NC}"
echo ""

# 解压工具链
echo -e "${YELLOW}[4/5] 解压工具链...${NC}"
echo "正在解压..."
tar -xf "$TAR_FILE" -C "$INSTALL_DIR" || {
    echo -e "${RED}解压失败！${NC}"
    exit 1
}
echo -e "${GREEN}解压完成${NC}"
echo ""

# 配置环境变量
echo -e "${YELLOW}[5/5] 配置环境变量...${NC}"
TOOLCHAIN_BIN="$INSTALL_DIR/$TOOLCHAIN_NAME/bin"
ENV_LINE="export PATH=\$HOME/GCC/$TOOLCHAIN_NAME/bin:\$PATH"

# 检查是否已存在
if grep -q "GCC/$TOOLCHAIN_NAME/bin" ~/.bashrc 2>/dev/null; then
    echo -e "${YELLOW}环境变量已存在于 ~/.bashrc${NC}"
else
    # 添加环境变量
    echo "" >> ~/.bashrc
    echo "# STM32MP157 工具链环境变量" >> ~/.bashrc
    echo "$ENV_LINE" >> ~/.bashrc
    echo -e "${GREEN}环境变量已添加到 ~/.bashrc${NC}"
fi

# 临时设置当前会话的环境变量
export PATH="$TOOLCHAIN_BIN:$PATH"
echo ""

# 验证安装
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}安装完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}工具链路径: $TOOLCHAIN_BIN${NC}"
echo ""
echo -e "${YELLOW}验证安装:${NC}"
if command -v arm-none-linux-gnueabihf-gcc &> /dev/null; then
    arm-none-linux-gnueabihf-gcc --version
    echo ""
    echo -e "${GREEN}✓ 工具链安装成功！${NC}"
else
    echo -e "${RED}✗ 工具链未找到，请检查安装${NC}"
    exit 1
fi
echo ""
echo -e "${YELLOW}注意: 新开终端或执行 'source ~/.bashrc' 使环境变量生效${NC}"
