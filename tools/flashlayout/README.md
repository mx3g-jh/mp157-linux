# STM32MP157 Flash Layout 配置

## 概述

本目录包含 STM32MP157 系列处理器的闪存布局配置文件。这些配置文件采用 TSV (Tab-Separated Values) 格式，用于定义如何将各种固件和文件系统镜像部署到不同的存储设备上。

## 文件说明

### 配置文件列表

| 文件名 | 描述 | 存储设备 | 用途 |
|--------|------|----------|------|
| `atk_emmc-stm32mp157d-atk-qt.tsv` | ATK EMMC 闪存布局 | EMMC (mmc1) | 完整系统部署 |
| `atk_sdcard-stm32mp157d-atk-qt.tsv` | ATK SD 卡闪存布局 | SD 卡 (mmc0) | 完整系统部署 |
| `tf-a.tsv` | TF-A 专用布局 | EMMC (mmc1) | TF-A 固件部署 |

### 目标平台

- **硬件平台**: 正点原子 STM32MP157D-ATK 开发板
- **操作系统**: Linux + Qt 5.12.9
- **文件系统**: EXT4

## TSV 文件格式详解

### 文件结构

TSV 文件使用制表符分隔的格式，每行定义一个分区或镜像：

```
#Opt	Id	Name	Type	Device	Offset	Binary
```

### 字段说明

| 字段 | 描述 | 数据类型 | 示例 |
|------|------|----------|------|
| **Opt** | 分区选项 | 字符串 | `P`, `PD`, `-` |
| **Id** | 分区ID | 十六进制 | `0x01`, `0x04` |
| **Name** | 分区名称 | 字符串 | `fsbl1`, `boot`, `rootfs` |
| **Type** | 分区类型 | 字符串 | `Binary`, `System`, `FileSystem` |
| **Device** | 目标设备 | 字符串 | `mmc0`, `mmc1`, `none` |
| **Offset** | 设备偏移量 | 十六进制/字符串 | `0x00004400`, `boot1` |
| **Binary** | 二进制文件路径 | 字符串 | `tf-a/tf-a-xxx.stm32` |

### 字段详细解释

#### Opt (分区选项)
- `-` : 可选分区，不参与实际烧录
- `P` : 主要分区，必须烧录
- `PD` : 主要分区，支持动态大小调整

#### Id (分区ID)
预定义的分区标识符：
- `0x01` : First Stage Boot Loader (FSBL) - 引导
- `0x03` : Second Stage Boot Loader (SSBL) - 引导
- `0x04` : FSBL1 - 主分区
- `0x05` : FSBL2 - 备份分区
- `0x06` : SSBL - U-Boot
- `0x21` : Boot 分区 - Linux 内核
- `0x22` : RootFS 分区 - 根文件系统

#### Type (分区类型)
- `Binary` : 二进制固件文件
- `System` : 系统镜像
- `FileSystem` : 文件系统镜像

#### Device (目标设备)
- `none` : 不写入实际设备（仅用于引导）
- `mmc0` : SD 卡
- `mmc1` : EMMC

#### Offset (偏移量)
- 十六进制数值：具体偏移地址
- `boot1` / `boot2` : EMMC 引导分区

## 配置示例分析

### EMMC 配置 (atk_emmc-stm32mp157d-atk-qt.tsv)

```tsv
#Opt	Id	Name	Type	Device	Offset	Binary
-	0x01	fsbl1-boot	Binary	none	0x0	tf-a/tf-a-stm32mp157d-atk-serialboot.stm32
-	0x03	ssbl-boot	Binary	none	0x0	uboot/u-boot.stm32
P	0x04	fsbl1	Binary	mmc1	boot1	tf-a/tf-a-stm32mp157d-atk-trusted.stm32
P	0x05	fsbl2	Binary	mmc1	boot2	tf-a/tf-a-stm32mp157d-atk-trusted.stm32
PD	0x06	ssbl	Binary	mmc1	0x00080000	uboot/u-boot.stm32
P	0x21	boot	System	mmc1	0x00280000	atk-image-bootfs.ext4
P	0x22	rootfs	FileSystem	mmc1	0x04280000	atk-image-qt5.12.9-rootfs.ext4
```

**分区布局**:
```
0x00000000 - 0x0007FFFF: U-Boot (512KB)
0x00280000 - 0x0427FFFF: Boot 分区 (64MB)
0x04280000 - END: RootFS 分区 (剩余空间)
```

### SD 卡配置 (atk_sdcard-stm32mp157d-atk-qt.tsv)

```tsv
#Opt	Id	Name	Type	Device	Offset	Binary
-	0x01	fsbl1-boot	Binary	none	0x0	tf-a/tf-a-stm32mp157d-atk-serialboot.stm32
-	0x03	ssbl-boot	Binary	none	0x0	uboot/u-boot.stm32
P	0x04	fsbl1	Binary	mmc0	0x00004400	tf-a/tf-a-stm32mp157d-atk-trusted.stm32
P	0x05	fsbl2	Binary	mmc0	0x00044400	tf-a/tf-a-stm32mp157d-atk-trusted.stm32
PD	0x06	ssbl	Binary	mmc0	0x00084400	uboot/u-boot.stm32
P	0x21	boot	System	mmc0	0x00284400	atk-image-bootfs.ext4
P	0x22	rootfs	FileSystem	mmc0	0x04284400	atk-image-qt5.12.9-rootfs.ext4
```

**分区布局**:
```
0x00004400 - 0x000443FF: TF-A 1 (16KB)
0x00044400 - 0x000843FF: TF-A 2 (16KB)
0x00084400 - 0x002843FF: U-Boot (2MB)
0x00284400 - 0x042843FF: Boot 分区 (64MB)
0x04284400 - END: RootFS 分区 (剩余空间)
```

## 使用方法

### 使用 Flash Layout 工具

本项目提供了自动化的脚本来使用这些配置文件：

```bash
# 创建 EMMC 镜像
./tools/scripts/create_emmc_from_flashlayout.sh

# 创建 SD 卡镜像
./tools/scripts/create_sdcard_from_flashlayout.sh
```

### 手动使用

也可以使用 STM32CubeProgrammer 等工具手动应用这些布局文件。

## 文件依赖关系

### 必需的二进制文件

flashlayout 配置引用的文件需要放置在相应目录中：

```
tools/
├── flashlayout/
│   ├── atk_emmc-stm32mp157d-atk-qt.tsv
│   ├── atk_sdcard-stm32mp157d-atk-qt.tsv
│   └── tf-a.tsv
├── tf-a/
│   ├── tf-a-stm32mp157d-atk-serialboot.stm32
│   └── tf-a-stm32mp157d-atk-trusted.stm32
└── uboot/
    └── u-boot.stm32
```

### 镜像文件

完整的系统部署还需要以下镜像文件：
- `atk-image-bootfs.ext4` : Boot 分区镜像（包含 Linux 内核）
- `atk-image-qt5.12.9-rootfs.ext4` : 根文件系统镜像（包含 Qt 应用）

## 自定义配置

### 修改分区布局

1. 复制现有配置文件
2. 根据需要修改偏移量和大小
3. 调整分区 ID（如需要）
4. 测试新的布局配置

### 添加新分区

1. 为新分区分配唯一 ID
2. 确定分区类型和位置
3. 计算合适的偏移量
4. 添加相应的 Opt 标志

## 注意事项

### 安全考虑
- TF-A 固件应放置在安全位置
- 引导分区需要特殊保护
- 生产环境应使用签名验证

### 容量规划
- EMMC/SD 卡容量影响分区大小
- 预留足够空间用于系统更新
- 考虑 wear leveling 特性

### 兼容性
- 不同 STM32MP157 变体可能需要调整
- 检查设备树与分区布局的匹配性
- 验证 U-Boot 配置与布局一致性

## 参考资料

- [STM32MP157 官方文档](https://wiki.st.com/stm32mpu/wiki/STM32MP15)
- [Flash Layout 工具说明](https://wiki.st.com/stm32mpu/wiki/How_to_flash_the_STM32MP1_boards)
- [STM32CubeProgrammer](https://www.st.com/en/development-tools/stm32cubeprog.html)

---

*最后更新: 2025年1月14日*