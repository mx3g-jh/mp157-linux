# STM32MP157 开发环境配置

## 1. 安装依赖

在安装工具链之前，需要先安装必要的依赖包：

```bash
sudo apt-get install lsb-core lib32stdc++6
```

## 2. 工具链安装

### 方法一：使用安装脚本（推荐）

运行安装脚本自动完成工具链的下载、解压和环境变量配置：

```bash
chmod +x install_toolchain.sh
./install_toolchain.sh
```

**注意：** 脚本会首先检查工具链是否已在环境中存在，如果存在则跳过安装流程。

### 方法二：手动安装

1. **下载工具链**

   工具链下载地址：
   ```
   https://developer.arm.com/-/media/files/downloads/gnu-a/9.2-2019.12/binrel/gcc-arm-9.2-2019.12-x86_64-arm-none-linux-gnueabihf.tar.xz
   ```

2. **解压到指定目录**

   ```bash
   mkdir -p ~/GCC
   tar -xf gcc-arm-9.2-2019.12-x86_64-arm-none-linux-gnueabihf.tar.xz -C ~/GCC
   ```

3. **配置环境变量**

   将以下内容添加到 `~/.bashrc` 或 `~/.profile`：
   ```bash
   export PATH=$HOME/GCC/gcc-arm-9.2-2019.12-x86_64-arm-none-linux-gnueabihf/bin:$PATH
   ```
   
   然后执行：
   ```bash
   source ~/.bashrc
   ```

## 3. 验证安装

安装完成后，验证工具链是否可用：

```bash
arm-none-linux-gnueabihf-gcc --version
```
