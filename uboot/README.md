# U-Boot 启动环境变量设置

## 设置启动命令

进入 U-Boot 后，执行以下命令设置启动参数：

```bash
setenv bootcmd 'ext4load mmc 1:2 c2000000 uImage;ext4load mmc 1:2 c4000000 stm32mp157d-atk.dtb;bootm c2000000 - c4000000'
```

## 设置内核启动参数

```bash
setenv bootargs 'console=ttySTM0,460800 root=/dev/mmcblk1p3 rootwait rw'
```

## 保存环境变量

```bash
saveenv
```

## 启动系统

```bash
boot
```

## 参数说明

| 参数 | 说明 |
|------|------|
| `bootcmd` | 自动启动命令，加载内核镜像和设备树并启动 |
| `bootargs` | 内核启动参数，指定控制台和根文件系统 |
| `console=ttySTM0,460800` | 控制台设备为 UART4，波特率 460800 |
| `root=/dev/mmcblk1p3` | 根文件系统在 MMC 第二分区第三分区 |
| `rootwait` | 等待 MMC 设备就绪 |
| `rw` | 根文件系统可读写 |

## 波特率说明

- 当前配置波特率为 **460800**
- 如果需要改为其他波特率（如 921600），修改命令中的数值：

```bash
setenv bootargs 'console=ttySTM0,921600 root=/dev/mmcblk1p3 rootwait rw'
```

## 常见问题

### 清除环境变量恢复默认

```bash
env default -a
saveenv
reset
```

### 查看当前环境变量

```bash
printenv
printenv bootcmd
printenv bootargs
```
