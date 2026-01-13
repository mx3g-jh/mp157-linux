# STM32MP157 Linux 开发环境

## 📖 项目概述

这是一个专为 **STM32MP157** 微处理器设计的完整 Linux 开发环境，包含了从底层固件到用户空间应用的完整开发工具链和配置。

## 🏗️ 项目结构

```
mp157-linux/
├── alientek_tf-a/                 # TF-A (Trusted Firmware-A) 构建环境
│   ├── build.sh                   # 便捷构建脚本
│   ├── Makefile.sdk              # TF-A SDK 构建配置
│   ├── .gitignore                # 构建产物忽略规则
│   └── tf-a-stm32mp-2.2.r1/       # TF-A 源码 (STM32MP 2.2.1)
├── tools/
│   └── stm32wrapper4dbg-master/   # STM32 调试包装工具
│       ├── CMakeLists.txt         # CMake 构建配置
│       ├── build/                 # 构建目录
│       ├── .gitignore            # 忽略构建文件
│       └── ...                    # 工具源码和文档
├── GIT_ADD_README.md             # Git 提交规范指南
└── README.md                     # 本文件
```

## 🚀 快速开始

### 环境要求

- **操作系统**: Linux (推荐 Ubuntu 20.04+)
- **交叉编译工具链**: ARM GCC (arm-none-eabi-gcc)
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
cd alientek_tf-a
```

#### 使用便捷脚本构建
```bash
# 构建 TF-A
./build.sh -b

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

- **位置**: `alientek_tf-a/`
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

- `stm32mp157a-dk1` - STM32MP157A-DK1 开发板
- `stm32mp157d-dk1` - STM32MP157D-DK1 开发板
- `stm32mp157c-dk2` - STM32MP157C-DK2 开发板
- `stm32mp157f-dk2` - STM32MP157F-DK2 开发板
- `stm32mp157d-atk` - 正点原子 STM32MP157 开发板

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

## 📁 输出文件

构建完成后会在 `alientek_tf-a/build/<config>/` 目录生成：

### 二进制文件
- `tf-a-<device>.stm32` - 标准 TF-A 镜像
- `debug-tf-a-<device>-<config>.stm32` - 带调试包装的镜像

### ELF 文件 (调试用)
- `tf-a-bl2-<config>.elf` - BL2 阶段 ELF 文件
- `tf-a-bl32-<config>.elf` - BL32 阶段 ELF 文件

## ⚙️ 配置选项

### TF-A 构建配置

在 `alientek_tf-a/Makefile.sdk` 中可以修改：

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

## 🔐 安全注意事项

⚠️ **重要**: 带调试包装的镜像仅用于开发环境！

- 调试包装器会启用调试端口
- 生产环境必须使用未包装的原始镜像
- 包装镜像不可用于安全启动验证

## 📚 文档和规范

- **[Git 提交规范](GIT_ADD_README.md)** - 项目代码提交规范
- **构建脚本帮助**: `./alientek_tf-a/build.sh -h`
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

*最后更新: 2025年1月14日*