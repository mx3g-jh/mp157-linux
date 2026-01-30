# BootFS 与 RootFS 说明

## 概念区别

| 特性 | BootFS | RootFS |
|------|--------|--------|
| **全称** | Boot File System | Root File System |
| **用途** | 存放启动文件 | 存放系统文件和应用 |
| **挂载点** | `/boot` | `/` (根) |
| **大小** | 小 (16-64MB) | 大 (几百MB~几GB) |
| **内容** | uImage, dtb | /bin, /etc, /usr, /home... |

## 分区布局

```
SD 卡分区结构:
┌─────────────┬─────────────┬──────────────┐
│  bootfs     │   rootfs    │   (用户数据) │
│  FAT32      │   ext4      │              │
│  /boot      │   /         │              │
├─────────────┼─────────────┼──────────────┤
   内核镜像       系统文件        用户应用
   设备树
```

## 启动流程

1. **ROM Code** 加载 TF-A (BL1/BL2)
2. **TF-A** 加载并验证 U-Boot
3. **U-Boot** 从 bootfs 加载 `uImage` 和 `dtb`
4. **Linux** 启动，挂载 rootfs 作为根文件系统
5. bootfs 挂载到 `/boot` 目录（可选）

## 文件说明

### BootFS 内容
- `uImage` - Linux 内核镜像
- `stm32mp157d-atk.dtb` - 设备树二进制文件
- (可选) extlinux.conf - U-Boot 启动菜单配置

### RootFS 内容
- `/bin` - 基本命令 (ls, cp, mv...)
- `/etc` - 配置文件
- `/usr` - 用户程序和库
- `/home` - 用户目录
- `/lib` - 系统库
- `/dev` - 设备文件
- `/proc`, `/sys` - 虚拟文件系统

## 相关文档

- [Build 说明](../README.md) - 构建流程
- [Flash Layout](flashlayout.md) - 闪存布局配置
