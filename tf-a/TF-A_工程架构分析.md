# TF-A (Trusted Firmware-A) 工程架构分析

## 📋 目录
1. [工程概述](#工程概述)
2. [整体架构](#整体架构)
3. [目录结构](#目录结构)
4. [启动流程](#启动流程)
5. [核心组件](#核心组件)
6. [平台适配层](#平台适配层)
7. [构建系统](#构建系统)

---

## 工程概述

**TF-A (Trusted Firmware-A)** 是 ARM 官方提供的安全启动固件参考实现，用于 ARMv7-A 和 ARMv8-A 架构。

### 关键特性
- ✅ 支持 **AArch32** 和 **AArch64** 两种执行状态
- ✅ 实现 **EL3 安全监控器** (Secure Monitor)
- ✅ 符合 ARM 接口标准（PSCI、TBBR、SMC 等）
- ✅ 支持 **TrustZone** 安全扩展
- ✅ 跨平台可移植设计

---

## 整体架构

### 启动阶段划分

TF-A 采用**分阶段启动**架构，每个阶段负责不同的功能：

```
┌─────────────────────────────────────────────────────────┐
│                    ROM Code (芯片内置)                    │
└──────────────────────┬──────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────┐
│  BL1 (Boot Loader Stage 1)                              │
│  - 硬件初始化                                            │
│  - 加载并验证 BL2                                        │
│  - 异常处理                                              │
└──────────────────────┬──────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────┐
│  BL2 (Boot Loader Stage 2)                              │
│  - 加载 BL31/BL32                                        │
│  - 加载 U-Boot                                           │
│  - 设备树处理                                            │
│  - 存储设备驱动 (MMC/NAND/NOR)                          │
└──────────────────────┬──────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────┐
│  BL31 (ARM Trusted Firmware A31)                        │
│  - 安全监控器 (Secure Monitor)                          │
│  - PSCI 电源管理                                         │
│  - SMC 调用处理                                          │
│  - 运行时服务                                            │
└──────────────────────┬──────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────┐
│  BL32 (可选 - 可信执行环境)                              │
│  - OP-TEE (Open Portable TEE)                           │
│  - sp_min (最小安全分区)                                 │
│  - TSP (测试安全分区)                                    │
└──────────────────────┬──────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────┐
│  U-Boot / Linux Kernel                                  │
└─────────────────────────────────────────────────────────┘
```

### 执行级别 (Exception Levels)

| 阶段 | EL 级别 | 说明 |
|------|---------|------|
| **BL1** | EL3 | 最高特权级别，安全监控 |
| **BL2** | EL3 (STM32MP1) | 在 EL3 运行（BL2_AT_EL3=1） |
| **BL31** | EL3 | 安全监控器，运行时服务 |
| **BL32** | S-EL1 | 可信执行环境 |
| **U-Boot** | NS-EL2/EL1 | 非安全世界 |
| **Linux** | NS-EL1 | 非安全世界 |

---

## 目录结构

### 核心启动阶段目录

```
tf-a-stm32mp-2.2.r1/
├── bl1/                    # 第一阶段引导加载器
│   ├── aarch32/           # 32位架构相关代码
│   ├── aarch64/           # 64位架构相关代码
│   ├── bl1_main.c         # BL1 主入口
│   ├── bl1_fwu.c          # 固件更新功能
│   └── tbbr/              # 可信板级启动
│
├── bl2/                    # 第二阶段引导加载器
│   ├── aarch32/           # 32位架构相关代码
│   ├── aarch64/           # 64位架构相关代码
│   ├── bl2_main.c         # BL2 主入口
│   ├── bl2_image_load_v2.c # 镜像加载
│   └── bl2_el3.ld.S       # EL3 链接脚本
│
├── bl31/                   # 安全监控器 (仅 AArch64)
│   ├── aarch64/           # 64位架构相关代码
│   ├── bl31_main.c        # BL31 主入口
│   ├── bl31_context_mgmt.c # 上下文管理
│   └── interrupt_mgmt.c   # 中断管理
│
└── bl32/                   # 可信执行环境
    ├── optee/             # OP-TEE 支持
    ├── sp_min/            # 最小安全分区
    └── tsp/               # 测试安全分区
```

### 平台适配层

```
plat/
├── st/                     # ST 微电子平台
│   ├── common/            # ST 平台通用代码
│   └── stm32mp1/          # STM32MP1 特定代码 ⭐
│       ├── platform.mk    # 平台构建配置
│       ├── bl2_plat_setup.c # BL2 平台设置
│       ├── stm32mp1_boot_device.c # 启动设备
│       ├── stm32mp1_pm.c  # 电源管理
│       ├── stm32mp1_security.c # 安全配置
│       └── services/      # 平台服务
│           ├── bsec_svc.c      # BSEC 服务
│           ├── low_power_svc.c # 低功耗服务
│           └── rcc_svc.c       # 时钟服务
│
├── arm/                    # ARM 通用平台
├── qemu/                   # QEMU 模拟器
└── ...                     # 其他平台
```

### 驱动层

```
drivers/
├── st/                     # ST 微电子驱动 ⭐
│   ├── uart/              # UART 驱动
│   ├── mmc/               # MMC/SD 驱动
│   ├── ddr/               # DDR 内存驱动
│   ├── clk/               # 时钟驱动
│   ├── pmic/              # 电源管理 IC
│   ├── crypto/            # 加密驱动
│   └── ...
│
├── arm/                    # ARM 通用驱动
│   ├── gic/               # 中断控制器
│   ├── tzc/               # TrustZone 控制器
│   └── pl011/             # UART 驱动
│
├── auth/                   # 认证驱动
│   ├── auth_mod.c         # 认证模块
│   └── tbbr/              # TBBR 认证
│
└── io/                     # IO 抽象层
    ├── io_storage.c       # 存储抽象
    ├── io_block.c         # 块设备
    └── io_mtd.c           # MTD 设备
```

### 服务层

```
services/
├── std_svc/                # 标准服务
│   ├── std_svc_setup.c    # 标准服务设置
│   ├── spm/               # 安全分区管理器
│   └── sdei/              # 软件委托异常接口
│
├── spd/                    # 安全分区调度器
│   ├── opteed/            # OP-TEE 调度器
│   ├── tspd/              # TSP 调度器
│   └── trusty/            # Trusty 调度器
│
└── arm_arch_svc/          # ARM 架构服务
```

### 通用库

```
common/                     # 通用代码
├── bl_common.c            # 引导加载器通用
├── desc_image_load.c      # 镜像描述符加载
├── fdt_fixup.c            # 设备树修复
└── runtime_svc.c          # 运行时服务

lib/                        # 库文件
├── xlat_tables_v2/        # 页表管理
├── fconf/                 # 配置框架
└── libfdt/                # 设备树库
```

---

## 启动流程

### STM32MP1 启动序列

```
1. ROM Code (芯片内置)
   └─> 从启动设备读取 TF-A BL2

2. BL2 (在 EL3 运行)
   ├─> 硬件初始化
   │   ├─> 时钟配置
   │   ├─> DDR 初始化
   │   └─> 外设初始化
   │
   ├─> 加载镜像
   │   ├─> 加载 BL32 (sp_min/OP-TEE)
   │   └─> 加载 U-Boot
   │
   └─> 跳转到 BL32 或 U-Boot

3. BL32 (sp_min - STM32MP1 默认)
   ├─> 安全分区初始化
   └─> 跳转到 U-Boot

4. U-Boot
   └─> 加载 Linux 内核

5. Linux Kernel
   └─> 启动用户空间
```

### 关键代码入口

| 阶段 | 入口文件 | 入口函数 |
|------|----------|----------|
| **BL1** | `bl1/aarch32/bl1_entrypoint.S` | `bl1_entrypoint` |
| **BL2** | `bl2/aarch32/bl2_entrypoint.S` | `bl2_entrypoint` |
| **BL31** | `bl31/aarch64/bl31_entrypoint.S` | `bl31_entrypoint` |
| **BL32** | `bl32/sp_min/aarch32/sp_min_entrypoint.S` | `sp_min_entrypoint` |

---

## 核心组件

### 1. BL1 (Boot Loader Stage 1)

**功能：**
- 硬件早期初始化
- 加载并验证 BL2
- 异常处理设置
- 安全启动验证

**关键文件：**
- `bl1/bl1_main.c` - 主逻辑
- `bl1/bl1_fwu.c` - 固件更新
- `bl1/aarch32/bl1_entrypoint.S` - 入口点

**注意：** STM32MP1 通常不使用 BL1，直接从 ROM Code 跳转到 BL2。

### 2. BL2 (Boot Loader Stage 2)

**功能：**
- 硬件完整初始化
- 存储设备驱动（MMC/NAND/NOR）
- 加载 BL31/BL32
- 加载 U-Boot
- 设备树处理
- 安全启动验证（可选）

**关键文件：**
- `bl2/bl2_main.c` - 主逻辑
- `bl2/bl2_image_load_v2.c` - 镜像加载
- `plat/st/stm32mp1/bl2_plat_setup.c` - 平台设置

**STM32MP1 特性：**
- `BL2_AT_EL3=1` - BL2 在 EL3 运行
- 支持多种启动设备（eMMC/SD/NAND/NOR）
- 支持串口/USB 编程器模式

### 3. BL31 (仅 AArch64)

**功能：**
- 安全监控器 (Secure Monitor)
- PSCI 电源管理接口
- SMC 调用处理
- 运行时服务

**注意：** STM32MP1 是 AArch32，不使用 BL31。

### 4. BL32 (可信执行环境)

**STM32MP1 支持两种：**

#### sp_min (最小安全分区)
- 轻量级安全分区
- 提供基本的安全服务
- STM32MP1 默认选择

#### OP-TEE (可选)
- 完整的可信执行环境
- 支持 TEE 应用
- 需要额外的 OP-TEE 固件

### 5. 平台服务 (Platform Services)

STM32MP1 提供的 SMC 服务：

| 服务 | 文件 | 功能 |
|------|------|------|
| **BSEC** | `bsec_svc.c` | 安全存储访问 |
| **RCC** | `rcc_svc.c` | 时钟配置 |
| **PWR** | `pwr_svc.c` | 电源管理 |
| **Low Power** | `low_power_svc.c` | 低功耗模式 |

---

## 平台适配层

### STM32MP1 平台配置

**关键配置文件：**
- `plat/st/stm32mp1/platform.mk` - 平台构建配置

**主要配置项：**

```makefile
ARM_CORTEX_A7          := yes      # Cortex-A7 内核
BL2_AT_EL3             := 1         # BL2 在 EL3 运行
TRUSTED_BOARD_BOOT     := 1         # 启用可信启动
STM32MP_EMMC           ?= 0         # eMMC 支持
STM32MP_SDMMC          ?= 0         # SD 卡支持
STM32MP_SPI_NOR        ?= 0         # SPI NOR 支持
```

### 平台初始化流程

```
1. bl2_plat_setup()
   ├─> 时钟初始化
   ├─> DDR 初始化
   ├─> GPIO 初始化
   ├─> 存储设备初始化
   └─> 安全配置

2. 镜像加载
   ├─> 从存储设备读取
   ├─> 验证签名（如果启用 TBB）
   └─> 加载到内存

3. 跳转到下一阶段
   └─> BL32 或 U-Boot
```

---

## 构建系统

### 构建流程

```
Makefile (顶层)
    │
    ├─> make_helpers/        # 构建辅助脚本
    │   ├─> build_macros.mk
    │   ├─> build_env.mk
    │   └─> defaults.mk
    │
    ├─> plat/st/stm32mp1/platform.mk  # 平台配置
    │
    └─> 各阶段的 .mk 文件
        ├─> bl1.mk
        ├─> bl2.mk
        └─> bl31.mk
```

### 构建命令示例

```bash
# 基本构建
make PLAT=stm32mp1 DTB_FILE_NAME=stm32mp157d-atk.dtb all

# 带调试信息
make PLAT=stm32mp1 DEBUG=1 all

# 指定启动设备
make PLAT=stm32mp1 STM32MP_SDMMC=1 all
```

### 输出文件

| 阶段 | 输出文件 | 说明 |
|------|----------|------|
| **BL2** | `build/stm32mp1/release/bl2.bin` | BL2 二进制 |
| **BL32** | `build/stm32mp1/release/bl32.bin` | BL32 二进制 |
| **FIP** | `build/stm32mp1/release/fip.bin` | 固件镜像包 |

### FIP (Firmware Image Package)

FIP 是 TF-A 的固件打包格式，包含：
- BL2 (可选)
- BL31 (AArch64)
- BL32 (sp_min/OP-TEE)
- U-Boot
- 设备树

---

## 关键设计模式

### 1. 分层架构
- **通用层** - 跨平台代码
- **平台层** - 平台特定代码
- **驱动层** - 硬件驱动

### 2. 配置驱动
- 通过 Makefile 宏控制功能
- 编译时配置，减少运行时开销

### 3. 服务抽象
- IO 抽象层（`io_storage`）
- 认证抽象层（`auth_mod`）
- 平台抽象层（`plat_*`）

### 4. 安全设计
- 可信启动链（TBBR）
- 镜像签名验证
- TrustZone 隔离

---

## 总结

### TF-A 工程特点

1. **模块化设计** - 清晰的阶段划分和职责分离
2. **跨平台支持** - 通用代码 + 平台适配层
3. **安全优先** - 完整的可信启动链
4. **可扩展性** - 易于添加新平台和功能

### STM32MP1 特定要点

- ✅ 使用 **AArch32** 架构
- ✅ **BL2_AT_EL3=1** - BL2 在 EL3 运行
- ✅ 支持多种启动设备
- ✅ 使用 **sp_min** 作为 BL32
- ✅ 丰富的平台服务（BSEC/RCC/PWR）

### 学习路径建议

1. **理解启动流程** - 从 ROM Code 到 Linux
2. **熟悉 BL2** - STM32MP1 的主要阶段
3. **掌握平台适配** - `plat/st/stm32mp1/`
4. **了解驱动层** - `drivers/st/`
5. **研究服务接口** - SMC 调用机制

---

*文档生成时间：2024*
*TF-A 版本：2.2.r1*
*平台：STM32MP157*
