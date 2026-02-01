# STM32MP157 Linux 开发环境

## 📖 项目概述

这是一个专为 **STM32MP157** 微处理器设计的完整 Linux 开发环境，包含了从底层固件到用户空间应用的完整开发工具链和配置。

## 🏗️ 项目结构

```
mp157-linux/
├── tf-a/                          # TF-A (Trusted Firmware-A) 构建环境
│   ├── alientek_tf-a/             # 正点原子定制 TF-A 构建环境
│   │   ├── build.sh               # 便捷构建脚本
│   │   ├── Makefile.sdk           # TF-A SDK 构建配置
│   │   ├── .gitignore             # 构建产物忽略规则
│   │   └── tf-a-stm32mp-2.2.r1/   # TF-A 源码 (STM32MP 2.2.1)
│   └── stm32_tf-a/                # STM32 官方 TF-A 源码
│       ├── Makefile               # TF-A 主 Makefile
│       ├── bl1/                   # Boot Loader Stage 1
│       ├── bl2/                   # Boot Loader Stage 2
│       ├── bl31/                  # ARM Trusted Firmware A31
│       ├── bl32/                  # Trusted OS (OP-TEE)
│       ├── fdts/                  # 设备树源文件
│       ├── plat/                  # 平台相关代码
│       └── ...                    # TF-A 完整源码
├── linux/
│   ├── alientek_linux/            # 正点原子定制 Linux 内核
│   │   ├── stm32mp157d_atk.sh     # STM32MP157 ATK 构建脚本
│   │   ├── Makefile               # Linux 内核构建配置
│   │   ├── arch/                  # 架构相关代码
│   │   ├── drivers/              # 设备驱动
│   │   ├── fs/                   # 文件系统
│   │   └── ...                   # Linux 内核完整源码
│   └── stm32_linux-5.4.31/       # STM32 官方 Linux 内核 5.4.31
│       ├── stm32mp157d_atk.sh     # STM32MP157 ATK 构建脚本
│       ├── Makefile               # Linux 内核主 Makefile
│       ├── .config                # 内核配置文件 (6312行)
│       ├── arch/                  # 架构相关代码
│       │   └── arm/
│       │       ├── boot/          # 引导相关
│       │       │   ├── dts/       # 设备树源文件 (*.dts, *.dtsi)
│       │       │   │   ├── stm32mp157d-atk.dts     # 正点原子开发板设备树
│       │       │   │   ├── stm32mp157d-atk.dtsi    # 正点原子板级配置
│       │       │   │   └── stm32mp157*.dtsi        # STM32 官方设备树
│       │       │   ├── Makefile
│       │       │   └── uImage    # 内核镜像 (构建后生成)
│       │       └── configs/       # ARM 配置
│       │           ├── stm32mp1_atk_defconfig  # ATK 板默认配置
│       │           └── stm32_defconfig
│       ├── drivers/              # 设备驱动
│       ├── fs/                   # 文件系统
│       ├── net/                  # 网络驱动 (含 motorcomm PHY 支持)
│       └── ...                   # Linux 内核完整源码
├── tools/
│   ├── stm32wrapper4dbg-master/   # STM32 调试包装工具
│   │   ├── CMakeLists.txt         # CMake 构建配置
│   │   ├── build/                 # 构建目录
│   │   ├── .gitignore            # 忽略构建文件
│   │   └── ...                    # 工具源码和文档
│   ├── flashlayout/               # 闪存布局配置
│   │   ├── README.md             # 布局格式详解
│   │   ├── atk_emmc-*.tsv        # EMMC 布局配置
│   │   ├── atk_sdcard-*.tsv      # SD 卡布局配置
│   │   └── tf-a.tsv              # TF-A 专用布局
│   └── scripts/                  # 工具脚本
│       ├── create_emmc_from_flashlayout.sh
│       └── create_sdcard_from_flashlayout.sh
├── uboot/
│   └── alientek_uboot/           # U-Boot 源码和构建脚本
│       ├── build.sh              # 便捷构建脚本
│       ├── .config               # 默认配置
│       └── ...                   # U-Boot 源码
├── rootfs/                        # 根文件系统
│   ├── buildroot/                 # BuildRoot 构建系统
│   │   ├── board/                 # 板级配置
│   │   ├── package/               # 自定义包
│   │   └── .gitignore            # 构建产物忽略规则
│   └── busybox/                   # BusyBox 工具集
│       ├── busybox-1.32.0/       # BusyBox 源码
│       ├── configs/              # 配置文件
│       │   └── stm32mp1_atk_deconfig
│       └── .config               # BusyBox 配置
├── create_bootfs.sh              # SD 卡 boot 分区镜像创建脚本
├── build.sh                      # 统一构建脚本
├── GIT_ADD_README.md             # Git 提交规范指南
└── README.md                     # 本文件
```

## 🚀 快速开始

### 环境要求

- **操作系统**: Linux (推荐 Ubuntu 20.04+)
- **交叉编译工具链**: ARM GCC (arm-none-eabi-gcc, arm-none-linux-gnueabihf-gcc)
- **构建工具**: CMake 3.10+, GNU Make
- **Git**: 2.0+

### 工具准备

1. **构建 STM32 调试工具**:
   ```bash
   cd tools/stm32wrapper4dbg-master
   make          # 或者使用 CMake: mkdir build && cd build && cmake .. && make
   ```

2. **验证工具**:
   ```bash
   ./build/stm32wrapper4dbg --help
   ```

### TF-A 构建

进入 TF-A 构建目录：
```bash
cd tf-a/alientek_tf-a
```

#### 使用便捷脚本构建
```bash
# 构建 TF-A (使用默认并行任务数)
./build.sh -b

# 使用默认并行任务数 (20)
./build.sh -b

# 指定其他并行任务数
./build.sh -b -j8

# 使用所有 CPU 核心
./build.sh -b -j$(nproc)

# 清理后重新构建
./build.sh -c -b

# 查看帮助
./build.sh -h
```

#### 手动构建
```bash
# 构建 TF-A
make -f ../Makefile.sdk all

# 清理构建文件
make -f ../Makefile.sdk clean
```

### U-Boot 构建

进入 U-Boot 构建目录：
```bash
cd uboot/alientek_uboot
```

#### 使用便捷脚本构建
```bash
# 完整重建（推荐）
./build.sh -f

# 使用 20 个并行任务重建
./build.sh -f -j20

# 分别执行
./build.sh -c    # 清理
./build.sh -m    # 配置
./build.sh -b    # 构建

# 查看构建状态
./build.sh -s

# 查看帮助
./build.sh -h
```

#### 手动构建
```bash
# 配置 U-Boot
make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- stm32mp157d_atk_defconfig

# 构建 U-Boot
make V=1 ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- DEVICE_TREE=stm32mp157d-atk all

# 清理构建
make distclean
```

**注意**: U-Boot 构建脚本会自动处理 dtc 编译问题，无需手动干预。

### Linux 内核构建

支持两个 Linux 内核版本，可以根据需求选择：

1. **alientek_linux** - 正点原子定制的 Linux 内核
2. **stm32_linux-5.4.31** - STM32 官方 Linux 内核 5.4.31

进入 Linux 构建目录：
```bash
# 正点原子定制版
cd linux/alientek_linux

# 官方标准版
cd linux/stm32_linux-5.4.31
```

#### 使用便捷脚本构建
```bash
# 完整构建流程 (推荐)
./stm32mp157d_atk.sh

# 或者手动执行各步骤:
make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- distclean
make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- stm32mp1_atk_defconfig
make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- menuconfig  # 可选: 自定义配置
make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- uImage dtbs LOADADDR=0XC2000040 -j16
```

#### 输出文件
构建完成后会在以下位置生成：
- `arch/arm/boot/uImage` - Linux 内核镜像
- `arch/arm/boot/dts/stm32mp157d-atk.dtb` - 设备树二进制文件

### RootFS 构建

根文件系统提供 Linux 系统运行所需的基本工具和库。

#### 进入 RootFS 构建目录
```bash
cd rootfs/busybox
```

#### 构建 BusyBox
```bash
# 配置 BusyBox
make defconfig  # 使用默认配置
# 或使用 ATK 定制配置
cp configs/stm32mp1_atk_deconfig .config
make menuconfig  # 可选: 自定义配置

# 构建 BusyBox
make CROSS_COMPILE=arm-none-linux-gnueabihf-
make install CROSS_COMPILE=arm-none-linux-gnueabihf-

# 输出到 _install 目录
ls _install/
```

#### 构建 BuildRoot
```bash
cd rootfs/buildroot

# 配置 BuildRoot
make stm32mp1_atk_defconfig
make menuconfig  # 可选: 自定义配置

# 构建根文件系统
make CROSS_COMPILE=arm-none-linux-gnueabihf-
```

**输出**: `output/images/rootfs.ext4` - 根文件系统 ext4 镜像

#### RootFS 内容
构建完成后根文件系统包含：
- 基本命令: ls, cp, mv, rm, mkdir...
- 系统工具: init, sh, login
- 设备节点: /dev/* (udev/eudev)
- 配置文件: /etc/* (inittab, fstab...)

### 完整构建流程

使用根目录的统一构建脚本进行完整构建：

```bash
# 构建所有组件 (推荐)
./build.sh -b

# 交互式构建 (逐个确认)
./build.sh

# 清理所有构建文件
./build.sh -c

# 使用指定并行任务数
./build.sh -b -j16

# 只构建 Linux 内核
./build.sh -l
```

#### 构建特性

1. **多 Linux 版本选择**: 构建时会提示选择：
   - `1) Alientek Linux` - 正点原子定制版
   - `2) STM32 Official Linux` - STM32 官方 5.4.31

2. **选择性文件拷贝**: 收集输出时可选择拷贝类型：
   - `1) TF-A 固件`
   - `2) U-Boot`
   - `3) Linux 内核`
   - `4) Flash 布局 (*.tsv)`
   - `5) 调试工具`
   - `6) 全部选择`
   - `7) 全部跳过`

#### 创建 BootFS 镜像

构建完成后，可以创建 SD 卡 boot 分区镜像：

```bash
# 在 build.sh 末尾选择打包
./build.sh -b

# 或者直接使用脚本
./create_bootfs.sh

# 指定大小
./create_bootfs.sh -s 32

# 指定自定义文件
./create_bootfs.sh -u build/uImage -d build/stm32mp157d-atk.dtb -s 32
```

**输出**: `build/bootfs.ext4` - SD 卡 boot 分区 ext4 镜像

构建完成后，所有输出文件将自动收集到 `build/` 目录。

## 🔥 固件烧录

### 硬件准备

1. **设置 BOOT 引脚**: 将 BOOT0 和 BOOT1 都设置为 1 (USB 启动模式)
2. **连接 USB**: 使用 USB Type-C 线缆连接开发板到主机
3. **上电**: 确保开发板已上电

### 使用烧录脚本

项目提供了两种烧录方式：

#### 方式1: 自动交互式烧录 (推荐)

```bash
# 自动分步烧录 (会提示重新上电)
./flash.sh -t

# 或者手动分步
./flash.sh --tfa-only   # 只烧录 TF-A
./flash.sh --uboot-only # 只烧录 U-Boot
```

#### 方式2: 手动逐步烧录脚本 (最稳定)

```bash
# 使用专门的手动烧录脚本 (推荐新手)
./flash_manual.sh

# 该脚本会一步步指导您完成整个烧录过程
```

#### 其他选项

```bash
./flash.sh -t -d        # 烧录调试版本 TF-A
./flash.sh -s --dry-run # 预览串口启动固件烧录命令
./flash.sh -h           # 查看所有选项
```

**重要**: 由于 STM32MP157 DFU 模式的限制，TF-A 和 U-Boot 必须分两步烧录，中间需要重新上电开发板。

### 手动烧录命令

如果需要手动控制烧录过程：

```bash
# 步骤1: 烧录 TF-A (可信版本)
STM32_Programmer_CLI -c port=usb1 -w build/tf-a-stm32mp157d-atk-trusted.stm32 0x0 -v

# 步骤2: 断开USB连接，重新上电开发板 (BOOT0=1, BOOT1=1)
# 等待设备重新进入USB DFU模式

# 步骤3: 烧录 U-Boot
STM32_Programmer_CLI -c port=usb1 -w build/u-boot.stm32 0x00080000 -v

# 或者使用分步分区烧录
STM32_Programmer_CLI -c port=usb1 -d build/tf-a-stm32mp157d-atk-trusted.stm32 0x01 -v
# 重新上电后...
STM32_Programmer_CLI -c port=usb1 -d build/u-boot.stm32 0x03 -v
```

### 烧录模式说明

| 模式 | 命令 | 适用场景 | 特性 |
|------|------|----------|------|
| **可信模式** | `-t` | 生产环境 | 完整安全启动 |
| **串口启动** | `-s` | 开发调试 | 简化启动流程 |
| **调试版本** | `-t -d` | 调试开发 | 启用调试接口 |
| **布局烧录** | `-l` | 完整系统 | 使用 TSV 配置文件 |

### 烧录后操作

1. **断电重启**: 烧录完成后断开 USB 连接
2. **恢复 BOOT 引脚**: 将 BOOT0 和 BOOT1 设置回正常启动模式 (通常 0 0)
3. **重新上电**: 开发板将从新固件启动

### 故障排除

- **连接失败**: 检查 USB 连接和 BOOT 引脚设置
- **烧录失败**: 确保开发板处于 USB DFU 模式
- **启动失败**: 验证固件文件完整性 (`ls -la build/`)

## 🛠️ 主要组件

### 🔧 STM32 Wrapper 调试工具

- **位置**: `tools/stm32wrapper4dbg-master/`
- **功能**: 为 STM32 FSBL 镜像添加调试包装，支持调试器连接
- **构建**: 支持 CMake 和传统 Makefile 两种构建方式
- **特性**:
  - 自动生成调试包装代码
  - 支持多种 STM32 镜像格式
  - 安全的调试端口启用

### 🔒 TF-A (Trusted Firmware-A)

- **位置**: `tf-a/alientek_tf-a/` (构建环境)
- **版本**: STM32MP 2.2.1
- **功能**: ARM Trusted Firmware-A，用于 STM32MP157 的安全启动
- **配置**:
  - 支持多种安全配置 (trusted, optee, serialboot)
  - 支持调试包装器生成
  - 多设备树配置支持

## 📋 支持的配置

### TF-A 配置选项

| 配置 | 描述 | 安全级别 |
|------|------|----------|
| `trusted` | 可信执行环境 | 高 |
| `optee` | OP-TEE + 可信执行环境 | 高 |
| `serialboot` | 串口启动 (开发用) | 低 |

### 设备树支持

| 设备树文件 | 描述 | 位置 |
|-----------|------|------|
| `stm32mp157a-dk1` | STM32MP157A-DK1 开发板 | 官方 |
| `stm32mp157d-dk1` | STM32MP157D-DK1 开发板 | 官方 |
| `stm32mp157c-dk2` | STM32MP157C-DK2 开发板 | 官方 |
| `stm32mp157f-dk2` | STM32MP157F-DK2 开发板 | 官方 |
| `stm32mp157d-atk` | 正点原子 STM32MP157 开发板 | 定制 |

#### 正点原子设备树

`stm32mp157d-atk` 设备树文件：

- `arch/arm/boot/dts/stm32mp157d-atk.dts` - 设备树源文件 (主文件)
- `arch/arm/boot/dts/stm32mp157d-atk.dtsi` - 板级配置文件 (包含外设配置)
- `arch/arm/boot/dts/stm32mp157d-atk.dtb` - 编译后设备树二进制文件

**主要配置**：
- 串口: UART4 (115200n8)
- 以太网: RGMII PHY (支持 1000Mbps)
- SD 卡: SDMMC1 (4-bit, 负边沿)
- eMMC: SDMMC2 (8-bit)
- GPU: 启用 (保留 8MB 内存)
- OP-TEE: 启用 (保留 32MB 内存)

## 🔍 调试支持

### 调试包装器

项目包含专门的调试工具，可以为 TF-A 镜像添加调试包装：

```bash
# 生成带调试包装的 TF-A 镜像
stm32wrapper4dbg -s tf-a.bin -d debug-tf-a.bin
```

**调试特性**:
- 自动启用调试端口
- 2秒调试器连接等待时间
- 支持 JTAG 和 SWD 调试接口
- 安全的调试模式（仅开发环境使用）

## 💾 Flash Layout 工具

### 概述

项目提供了完整的闪存布局配置工具，用于将构建好的固件部署到 EMMC 或 SD 卡：

```bash
# 查看可用的配置
ls tools/flashlayout/

# 查看具体配置内容
cat tools/flashlayout/atk_emmc-stm32mp157d-atk-qt.tsv
```

### 支持的布局

| 配置类型 | 文件名 | 适用设备 | 特性 |
|----------|--------|----------|------|
| **EMMC** | `atk_emmc-stm32mp157d-atk-qt.tsv` | EMMC (mmc1) | 引导分区 + 系统分区 |
| **SD卡** | `atk_sdcard-stm32mp157d-atk-qt.tsv` | SD卡 (mmc0) | 完整分区布局 |
| **TF-A** | `tf-a.tsv` | EMMC (mmc1) | TF-A 专用部署 |

### 自动镜像创建

使用提供的脚本自动创建可引导的镜像：

```bash
# 创建 EMMC 镜像
./tools/scripts/create_emmc_from_flashlayout.sh

# 创建 SD 卡镜像
./tools/scripts/create_sdcard_from_flashlayout.sh
```

### 布局文件格式

Flash Layout 文件采用 TSV 格式，详细语法请参考：
- [`tools/flashlayout/README.md`](tools/flashlayout/README.md)

**典型布局包含**:
- TF-A 固件（主分区 + 备份分区）
- U-Boot 引导加载器
- Linux 内核分区
- 根文件系统分区

### 部署流程

1. **构建固件**: 使用 `./build.sh -b` 构建所有组件
2. **选择布局**: 根据目标设备选择合适的 `.tsv` 文件
3. **创建镜像**: 运行相应的创建脚本
4. **烧录设备**: 使用 STM32CubeProgrammer 等工具烧录

### 文件依赖

布局文件引用的二进制文件需要位于正确位置：
```
build/
├── tf-a-stm32mp157d-atk-trusted.stm32
├── tf-a-stm32mp157d-atk-serialboot.stm32
├── u-boot.stm32
├── uImage
├── stm32mp157d-atk.dtb
├── bootfs.ext4 (可选)
└── rootfs.ext4 (可选)
```

## 📁 输出文件

构建完成后会在 `build/` 目录生成：

### 二进制文件
- `tf-a-stm32mp157d-atk-trusted.stm32` - 可信 TF-A 镜像
- `tf-a-stm32mp157d-atk.stm32` - 标准 TF-A 镜像
- `tf-a-stm32mp157d-atk-serialboot.stm32` - 串口启动 TF-A 镜像
- `debug-tf-a-stm32mp157d-atk-trusted.stm32` - 带调试包装的镜像
- `u-boot.stm32` - U-Boot 引导加载器
- `uImage` - Linux 内核镜像
- `stm32mp157d-atk.dtb` - 设备树二进制文件
- `bootfs.ext4` - SD 卡 boot 分区镜像 (可选)
- `rootfs.ext4` - 根文件系统镜像 (来自 rootfs/buildroot)

### ELF 文件 (调试用)
- `tf-a-bl2-<config>.elf` - BL2 阶段 ELF 文件
- `tf-a-bl32-<config>.elf` - BL32 阶段 ELF 文件

### Linux 源码构建产物

| 文件 | 描述 | 位置 |
|-----|------|------|
| `uImage` | Linux 内核镜像 | `linux/*/arch/arm/boot/uImage` |
| `stm32mp157d-atk.dtb` | 设备树二进制 | `linux/*/arch/arm/boot/dts/` |
| `System.map` | 内核符号表 | `linux/*/System.map` |
| `vmlinux` | 未压缩内核 (ELF) | `linux/*/vmlinux` |

## ⚙️ 配置选项

### TF-A 构建配置

在 `tf-a/alientek_tf-a/Makefile.sdk` 中可以修改：

```makefile
# TF-A 配置选择
TF_A_CONFIG ?= trusted optee serialboot

# 调试包装器使能
TF_A_ENABLE_DEBUG_WRAPPER ?= 1

# ELF 文件导出
ELF_DEBUG_ENABLE ?= 1
```

### 环境变量

```bash
# 设置设备树
export TFA_DEVICETREE="stm32mp157d-atk"

# 设置配置
export TF_A_CONFIG="trusted"
```

### create_bootfs.sh 选项

```bash
# 默认创建 (20MB)
./create_bootfs.sh

# 指定大小
./create_bootfs.sh -s 32

# 指定自定义文件
./create_bootfs.sh -u /path/uImage -d /path/dtb -s 32
```

## 🔐 安全注意事项

⚠️ **重要**: 带调试包装的镜像仅用于开发环境！

- 调试包装器会启用调试端口
- 生产环境必须使用未包装的原始镜像
- 包装镜像不可用于安全启动验证

## 📚 文档和规范

- **[Git 提交规范](GIT_ADD_README.md)** - 项目代码提交规范
- **[Flash Layout 详解](tools/flashlayout/README.md)** - 闪存布局配置详解
- **构建脚本帮助**: `./tf-a/alientek_tf-a/build.sh -h`
- **工具手册**: `tools/stm32wrapper4dbg-master/README.md`

## 🤝 贡献指南

1. 遵循 [Git 提交规范](GIT_ADD_README.md)
2. 使用提供的构建脚本进行开发
3. 提交前进行充分测试
4. 更新相关文档

## 📄 许可证

本项目采用开源许可证，具体请参考各组件的 LICENSE 文件。

## 🆘 故障排除

### 常见问题

1. **构建失败**: 检查交叉编译工具链是否正确安装
2. **工具未找到**: 确保已构建 `stm32wrapper4dbg` 工具
3. **权限错误**: 为构建脚本添加执行权限 `chmod +x build.sh`

### 获取帮助

- 检查各组件的 README 文件
- 查看构建日志中的错误信息
- 参考 STM32MP157 官方文档

---

*最后更新: 2026年2月1日*
