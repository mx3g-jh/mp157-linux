#!/bin/bash

# STM32MP157 Linux Development Environment Build Script
# Usage: ./build.sh [-a] [-c] [-b] [-m] [-j N] [-h]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Component directories
TOOLS_DIR="${SCRIPT_DIR}/tools/stm32wrapper4dbg-master"
TF_A_DIR="${SCRIPT_DIR}/tf-a/alientek_tf-a"
UBOOT_DIR="${SCRIPT_DIR}/uboot/alientek_uboot"
BUILDROOT_DIR="${SCRIPT_DIR}/rootfs/buildroot/buildroot-2025.11.1"
LINUX_DIRS=(
    "${SCRIPT_DIR}/linux/alientek_linux:Alientek Linux"
    "${SCRIPT_DIR}/linux/stm32_linux-5.4.31:STM32 Official Linux"
)
BUILD_OUTPUT_DIR="${SCRIPT_DIR}/build"

# Build options
JOBS=${JOBS:-20}  # Default to 20 parallel jobs
export MAKEFLAGS="-j${JOBS}"
NON_INTERACTIVE=false

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

print_component() {
    echo -e "${PURPLE}[COMPONENT]${NC} $1"
}

print_question() {
    echo -e "${CYAN}[QUESTION]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to prompt user for confirmation
prompt_user() {
    local component="$1"
    local action="$2"

    if [ "$NON_INTERACTIVE" = "true" ]; then
        return 0
    fi

    print_question "是否要${action} ${component}? [Y/n]"
    read -r response
    case $response in
        [Nn][Oo]|[Nn])
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

# Function to build STM32 wrapper tool
build_tools() {
    print_component "STM32 Wrapper Tool (tools/stm32wrapper4dbg-master)"

    if ! prompt_user "STM32 Wrapper Tool" "构建"; then
        print_info "跳过 STM32 Wrapper Tool 构建"
        return 0
    fi

    if [ ! -d "$TOOLS_DIR" ]; then
        print_error "Tools directory not found: $TOOLS_DIR"
        return 1
    fi

    print_step "Building STM32 wrapper debugging tool..."
    cd "$TOOLS_DIR"

    # Check if CMake is available, otherwise use make
    if command_exists cmake; then
        print_info "Using CMake to build tools..."
        mkdir -p build
        cd build
        cmake ..
        make
    else
        print_info "Using Make to build tools..."
        make
    fi

    print_info "STM32 wrapper tool built successfully!"
    return 0
}

# Function to build TF-A
build_tf_a() {
    print_component "TF-A Firmware (tf-a/stm32_tf-a)"

    if ! prompt_user "TF-A Firmware" "构建"; then
        print_info "跳过 TF-A Firmware 构建"
        return 0
    fi

    if [ ! -d "$TF_A_DIR" ]; then
        print_error "TF-A directory not found: $TF_A_DIR"
        return 1
    fi

    print_step "Building TF-A firmware..."
    cd "$TF_A_DIR"

    # Use the build.sh script in tf-a directory
    if [ -f "./build.sh" ]; then
        print_info "Using TF-A build script..."
        ./build.sh -b
    else
        print_info "Using Makefile.sdk directly..."
        make -f ../Makefile.sdk all
    fi

    print_info "TF-A built successfully!"
    return 0
}

# Function to build U-Boot
build_uboot() {
    print_component "U-Boot (uboot/alientek_uboot)"

    if ! prompt_user "U-Boot" "构建"; then
        print_info "跳过 U-Boot 构建"
        return 0
    fi

    if [ ! -d "$UBOOT_DIR" ]; then
        print_error "U-Boot directory not found: $UBOOT_DIR"
        return 1
    fi

    print_step "Building U-Boot..."
    cd "$UBOOT_DIR"

    # Use the build.sh script in uboot directory
    if [ -f "./build.sh" ]; then
        print_info "Using U-Boot build script..."
        ./build.sh -b
    else
        print_info "Using Makefile directly..."
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- DEVICE_TREE=stm32mp157d-atk all
    fi

    print_info "U-Boot built successfully!"
    return 0
}

# Function to select Linux directory
select_linux_dir() {
    print_step "选择要处理的 Linux 版本..."

    local count=1
    local options=()
    local dirs=()

    for item in "${LINUX_DIRS[@]}"; do
        local dir="${item%%:*}"
        local name="${item##*:}"
        if [ -d "$dir" ]; then
            echo "  $count) $name ($dir)"
            options+=("$name")
            dirs+=("$dir")
            ((count++))
        fi
    done

    # If running in non-interactive mode (full build confirmed), auto-select option 2 when available
    if [ "$NON_INTERACTIVE" = "true" ]; then
        if [ "${#dirs[@]}" -ge 2 ]; then
            LINUX_DIR="${dirs[1]}"
            print_info "非交互模式：默认选择: ${options[1]}"
            return 0
        elif [ "${#dirs[@]}" -ge 1 ]; then
            LINUX_DIR="${dirs[0]}"
            print_info "非交互模式：默认选择: ${options[0]}"
            return 0
        else
            print_warning "没有找到可用的 Linux 目录"
            return 1
        fi
    fi

    if [ $count -eq 1 ]; then
        print_warning "没有找到可用的 Linux 目录"
        return 1
    fi

    echo
    print_question "请选择 Linux 版本 [1-$((count-1))] (默认 2): "
    read -r choice
    # If user just presses Enter, default to option 2 when available
    if [ -z "$choice" ]; then
        if [ $((count-1)) -ge 2 ]; then
            choice=2
        else
            choice=1
        fi
    fi

    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -lt "$count" ]; then
        LINUX_DIR="${dirs[$((choice-1))]}"
        print_info "选择了: ${options[$((choice-1))]}"
        return 0
    else
        print_error "无效选择: $choice"
        return 1
    fi
}

# Function to build BuildRoot rootfs
build_rootfs() {
    print_component "BuildRoot RootFS (rootfs/buildroot/buildroot-2025.11.1)"

    if ! prompt_user "BuildRoot RootFS" "构建"; then
        print_info "跳过 BuildRoot 构建"
        return 0
    fi

    if [ ! -d "$BUILDROOT_DIR" ]; then
        print_error "BuildRoot directory not found: $BUILDROOT_DIR"
        return 1
    fi

    # Check for build script
    if [ -f "${BUILDROOT_DIR}/build.sh" ]; then
        print_step "使用 build.sh 构建..."
        cd "$BUILDROOT_DIR"
        ./build.sh -c stm32mp1_atk_defconfig -j${JOBS}
    else
        print_step "直接使用 make 构建..."
        cd "$BUILDROOT_DIR"
        make stm32mp1_atk_defconfig
        make -j${JOBS}
    fi

    print_info "BuildRoot 构建完成!"
    return 0
}

# Function to build Linux kernel
build_linux() {
    print_component "Linux Kernel"

    if ! prompt_user "Linux Kernel" "构建"; then
        print_info "跳过 Linux Kernel 构建"
        return 0
    fi

    # Select Linux directory
    if ! select_linux_dir; then
        return 1
    fi

    if [ ! -d "$LINUX_DIR" ]; then
        print_error "Linux directory not found: $LINUX_DIR"
        return 1
    fi

    print_step "Building Linux kernel..."
    cd "$LINUX_DIR"

    # Use the build script if available. In non-interactive (full build) mode,
    # avoid any interactive kernel configuration by using defconfig + olddefconfig
    if [ -f "./stm32mp157d_atk.sh" ] && [ "$NON_INTERACTIVE" != "true" ]; then
        print_info "Using Linux build script..."
        chmod +x ./stm32mp157d_atk.sh
        ./stm32mp157d_atk.sh
    else
        print_info "Using manual non-interactive Linux build..."
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- distclean
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- stm32mp1_atk_defconfig
        # olddefconfig accepts the default answer for any new options (no prompts)
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- olddefconfig
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- uImage dtbs LOADADDR=0XC2000040 -j${JOBS}
    fi

    print_info "Linux kernel built successfully!"
    return 0
}

# Function to clean all builds
clean_all() {
    print_step "选择要清理的组件..."

    echo "  1) STM32 Wrapper Tool (tools/stm32wrapper4dbg-master)"
    echo "  2) TF-A Firmware (tf-a/stm32_tf-a)"
    echo "  3) U-Boot (uboot/alientek_uboot)"
    echo "  4) Linux Kernel"
    echo "  5) BuildRoot RootFS"
    echo "  6) Build Output (build/)"
    echo "  7) 全部选择"
    echo "  8) 全部跳过"
    echo
    print_question "请选择要清理的类型 [如: 1 3 4 或 7 全部]: "
    read -r choice

    # Reset default values
    CLEAN_TOOLS=false
    CLEAN_TF_A=false
    CLEAN_UBOOT=false
    CLEAN_LINUX=false
    CLEAN_ROOTFS=false
    CLEAN_BUILD=false

    if [ "$choice" = "7" ]; then
        CLEAN_TOOLS=true
        CLEAN_TF_A=true
        CLEAN_UBOOT=true
        CLEAN_LINUX=true
        CLEAN_ROOTFS=true
        CLEAN_BUILD=true
        print_info "将清理所有组件"
    elif [ "$choice" = "8" ]; then
        print_info "跳过清理"
        return 0
    fi

    # Parse individual selections
    for item in $choice; do
        case "$item" in
            1) CLEAN_TOOLS=true ;;
            2) CLEAN_TF_A=true ;;
            3) CLEAN_UBOOT=true ;;
            4) CLEAN_LINUX=true ;;
            5) CLEAN_ROOTFS=true ;;
            6) CLEAN_BUILD=true ;;
        esac
    done

    print_info "选择完成: Tools=$CLEAN_TOOLS, TF-A=$CLEAN_TF_A, U-Boot=$CLEAN_UBOOT, Linux=$CLEAN_LINUX, RootFS=$CLEAN_ROOTFS, Build=$CLEAN_BUILD"
    echo

    # Clean tools
    if [ "$CLEAN_TOOLS" = "true" ] && [ -d "$TOOLS_DIR" ]; then
        print_component "STM32 Wrapper Tool"
        cd "$TOOLS_DIR"
        if [ -d "build" ]; then
            rm -rf build
        fi
        make clean 2>/dev/null || true
        print_info "Tools directory cleaned."
    fi

    # Clean TF-A
    if [ "$CLEAN_TF_A" = "true" ] && [ -d "$TF_A_DIR" ]; then
        print_component "TF-A Firmware"
        cd "$TF_A_DIR"
        if [ -f "./build.sh" ]; then
            ./build.sh -c
        else
            make -f ../Makefile.sdk clean
        fi
        print_info "TF-A directory cleaned."
    fi

    # Clean U-Boot
    if [ "$CLEAN_UBOOT" = "true" ] && [ -d "$UBOOT_DIR" ]; then
        print_component "U-Boot"
        cd "$UBOOT_DIR"
        if [ -f "./build.sh" ]; then
            ./build.sh -c
        else
            make distclean
        fi
        print_info "U-Boot directory cleaned."
    fi

    # Clean Linux
    if [ "$CLEAN_LINUX" = "true" ]; then
        print_component "Linux Kernel"
        if ! select_linux_dir 2>/dev/null; then
            print_warning "跳过 Linux 清理"
        elif [ -d "$LINUX_DIR" ]; then
            cd "$LINUX_DIR"
            make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- distclean
            print_info "Linux directory cleaned."
        fi
    fi

    # Clean BuildRoot
    if [ "$CLEAN_ROOTFS" = "true" ] && [ -d "$BUILDROOT_DIR" ]; then
        print_component "BuildRoot RootFS"
        cd "$BUILDROOT_DIR"
        make clean
        print_info "BuildRoot directory cleaned."
    fi

    # Clean output directory
    if [ "$CLEAN_BUILD" = "true" ] && [ -d "$BUILD_OUTPUT_DIR" ]; then
        print_component "Build Output Directory"
        rm -rf "$BUILD_OUTPUT_DIR"/*
        print_info "Output build directory cleaned."
    fi

    print_info "清理完成!"
}

# Function to build all components
build_all() {
    print_info "Starting full build process..."

    # Build components in order
    build_tools
    build_tf_a
    build_uboot
    build_linux
    build_rootfs

    print_info "Full build process completed!"
}

# Function to select which file types to copy
select_copy_types() {
    print_step "选择要拷贝的文件类型..."

    echo "  1) TF-A 固件 (tf-a-stm32mp157d-atk-*.stm32)"
    echo "  2) U-Boot (u-boot.stm32)"
    echo "  3) Linux 内核 (uImage, stm32mp157d-atk.dtb)"
    echo "  4) RootFS (rootfs.ext4)"
    echo "  5) Flash 布局 (*.tsv)"
    echo "  6) 调试工具 (stm32wrapper4dbg)"
    echo "  7) 全部选择"
    echo "  8) 全部跳过"
    echo
    print_question "请选择要拷贝的类型 [如: 1 3 4 或 7 全部]: "
    read -r choice

    # Reset default values
    COPY_TF_A=false
    COPY_UBOOT=false
    COPY_LINUX=false
    COPY_ROOTFS=false
    COPY_TSV=false
    COPY_TOOLS=false

    if [ "$choice" = "7" ]; then
        COPY_TF_A=true
        COPY_UBOOT=true
        COPY_LINUX=true
        COPY_ROOTFS=true
        COPY_TSV=true
        COPY_TOOLS=true
        print_info "将拷贝所有类型"
        return 0
    elif [ "$choice" = "8" ]; then
        print_info "跳过文件拷贝"
        return 0
    fi

    # Parse individual selections
    for item in $choice; do
        case "$item" in
            1) COPY_TF_A=true ;;
            2) COPY_UBOOT=true ;;
            3) COPY_LINUX=true ;;
            4) COPY_ROOTFS=true ;;
            5) COPY_TSV=true ;;
            6) COPY_TOOLS=true ;;
        esac
    done

    print_info "选择完成: TF-A=$COPY_TF_A, U-Boot=$COPY_UBOOT, Linux=$COPY_LINUX, RootFS=$COPY_ROOTFS, TSV=$COPY_TSV, Tools=$COPY_TOOLS"
    return 0
}

# Function to collect build outputs
collect_outputs() {
    print_step "Collecting build outputs..."

    # Select which types to copy
    if [ "$NON_INTERACTIVE" != "true" ]; then
        select_copy_types
    else
        # Default to copy all in non-interactive mode
        COPY_TF_A=true
        COPY_UBOOT=true
        COPY_LINUX=true
        COPY_ROOTFS=true
        COPY_TSV=true
        COPY_TOOLS=true
    fi

    # Create output directory
    mkdir -p "$BUILD_OUTPUT_DIR"

    # === TF-A Files ===
    if [ "$COPY_TF_A" = "true" ]; then
        print_component "TF-A Trusted Files"
        TF_A_BUILD_DIR_TRUSTED="${TF_A_DIR}/build/trusted"

        if [ -d "$TF_A_BUILD_DIR_TRUSTED" ]; then
            if [ -f "${TF_A_BUILD_DIR_TRUSTED}/tf-a-stm32mp157d-atk-trusted.stm32" ]; then
                cp "${TF_A_BUILD_DIR_TRUSTED}/tf-a-stm32mp157d-atk-trusted.stm32" "$BUILD_OUTPUT_DIR/"
                print_info "Copied tf-a-stm32mp157d-atk-trusted.stm32"
            else
                print_warning "tf-a-stm32mp157d-atk-trusted.stm32 not found"
            fi

            if [ -f "${TF_A_BUILD_DIR_TRUSTED}/tf-a-stm32mp157d-atk.stm32" ]; then
                cp "${TF_A_BUILD_DIR_TRUSTED}/tf-a-stm32mp157d-atk.stm32" "$BUILD_OUTPUT_DIR/"
                print_info "Copied tf-a-stm32mp157d-atk.stm32"
            else
                print_warning "tf-a-stm32mp157d-atk.stm32 not found"
            fi

            if [ -f "${TF_A_BUILD_DIR_TRUSTED}/debug-tf-a-stm32mp157d-atk-trusted.stm32" ]; then
                cp "${TF_A_BUILD_DIR_TRUSTED}/debug-tf-a-stm32mp157d-atk-trusted.stm32" "$BUILD_OUTPUT_DIR/"
                print_info "Copied debug-tf-a-stm32mp157d-atk-trusted.stm32"
            fi
        else
            print_warning "TF-A trusted build directory not found"
        fi

        # Copy serialboot from flashlayout
        FLASHLAYOUT_DIR="${SCRIPT_DIR}/tools/flashlayout"
        if [ -f "${FLASHLAYOUT_DIR}/tf-a-stm32mp157d-atk-serialboot.stm32" ]; then
            cp "${FLASHLAYOUT_DIR}/tf-a-stm32mp157d-atk-serialboot.stm32" "$BUILD_OUTPUT_DIR/"
            print_info "Copied tf-a-stm32mp157d-atk-serialboot.stm32"
        fi
    else
        print_info "跳过 TF-A 文件拷贝"
    fi

    # === U-Boot Files ===
    if [ "$COPY_UBOOT" = "true" ]; then
        if [ -f "${UBOOT_DIR}/u-boot.stm32" ]; then
            print_component "U-Boot Files"
            cp "${UBOOT_DIR}/u-boot.stm32" "$BUILD_OUTPUT_DIR/"
            print_info "Copied u-boot.stm32"
        fi
    else
        print_info "跳过 U-Boot 文件拷贝"
    fi

    # === Linux Kernel Files ===
    if [ "$COPY_LINUX" = "true" ]; then
        if [ -n "$LINUX_DIR" ] && [ -d "$LINUX_DIR" ]; then
            print_component "Linux Kernel Files (from $LINUX_DIR)"
            if [ -f "${LINUX_DIR}/arch/arm/boot/uImage" ]; then
                cp "${LINUX_DIR}/arch/arm/boot/uImage" "$BUILD_OUTPUT_DIR/"
                print_info "Copied uImage (Linux kernel)"
            else
                print_warning "uImage not found"
            fi

            if [ -f "${LINUX_DIR}/arch/arm/boot/dts/stm32mp157d-atk.dtb" ]; then
                cp "${LINUX_DIR}/arch/arm/boot/dts/stm32mp157d-atk.dtb" "$BUILD_OUTPUT_DIR/"
                print_info "Copied stm32mp157d-atk.dtb"
            elif ls "${LINUX_DIR}/arch/arm/boot/dts/"stm32mp157*.dtb >/dev/null 2>&1; then
                cp "${LINUX_DIR}/arch/arm/boot/dts/"stm32mp157*.dtb "$BUILD_OUTPUT_DIR/" 2>/dev/null
                print_info "Copied STM32MP157 dtb files"
            else
                print_warning "Device tree files not found"
            fi
        else
            print_warning "Linux directory not found: $LINUX_DIR"
        fi
    else
        print_info "跳过 Linux 文件拷贝"
    fi

    # === RootFS Files ===
    if [ "$COPY_ROOTFS" = "true" ]; then
        if [ -d "${BUILDROOT_DIR}/output/images" ]; then
            print_component "RootFS Files (from $BUILDROOT_DIR)"
            # Copy rootfs.ext2 and rename to rootfs.ext4
            if [ -f "${BUILDROOT_DIR}/output/images/rootfs.ext2" ]; then
                cp "${BUILDROOT_DIR}/output/images/rootfs.ext2" "$BUILD_OUTPUT_DIR/rootfs.ext4"
                print_info "Copied rootfs.ext2 -> rootfs.ext4"
            else
                print_warning "rootfs.ext2 not found"
            fi
            # Copy rootfs.tar
            if [ -f "${BUILDROOT_DIR}/output/images/rootfs.tar" ]; then
                cp "${BUILDROOT_DIR}/output/images/rootfs.tar" "$BUILD_OUTPUT_DIR/"
                print_info "Copied rootfs.tar"
            fi
        else
            print_warning "BuildRoot output directory not found: $BUILDROOT_DIR/output/images"
        fi
    else
        print_info "跳过 RootFS 文件拷贝"
    fi

    # === Flash Layout TSV Files ===
    if [ "$COPY_TSV" = "true" ]; then
        FLASHLAYOUT_DIR="${SCRIPT_DIR}/tools/flashlayout"
        if [ -d "$FLASHLAYOUT_DIR" ]; then
            print_component "Flash Layout Files"
            if [ -f "${FLASHLAYOUT_DIR}/tf-a.tsv" ]; then
                cp "${FLASHLAYOUT_DIR}/tf-a.tsv" "$BUILD_OUTPUT_DIR/"
                print_info "Copied tf-a.tsv"
            fi
            if [ -f "${FLASHLAYOUT_DIR}/tf-a-with-FileSystem.tsv" ]; then
                cp "${FLASHLAYOUT_DIR}/tf-a-with-FileSystem.tsv" "$BUILD_OUTPUT_DIR/"
                print_info "Copied tf-a-with-FileSystem.tsv"
            fi
        fi
    else
        print_info "跳过 Flash 布局文件拷贝"
    fi

    # === Tools Files ===
    if [ "$COPY_TOOLS" = "true" ]; then
        if [ -f "${TOOLS_DIR}/build/stm32wrapper4dbg" ]; then
            print_component "Tool Files"
            mkdir -p "${BUILD_OUTPUT_DIR}/tools"
            cp "${TOOLS_DIR}/build/stm32wrapper4dbg" "${BUILD_OUTPUT_DIR}/tools/"
            print_info "Copied stm32wrapper4dbg"
        fi
    else
        print_info "跳过工具文件拷贝"
    fi

    print_info "Build outputs collected to: $BUILD_OUTPUT_DIR"
    ls -la "$BUILD_OUTPUT_DIR"
}

# Function to show usage
usage() {
    echo "STM32MP157 Linux Development Environment Build Script"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -a, --all       Build all components (tools + TF-A + U-Boot + Linux + RootFS)"
    echo "  -c, --clean     Clean build artifacts (interactive with numbered selection)"
    echo "  -b, --build     Build all components (same as -a)"
    echo "  -l, --linux     Build only Linux kernel"
    echo "  -r, --rootfs    Build only BuildRoot rootfs"
    echo "  -m, --menu      Interactive menu mode (default)"
    echo "  -j, --jobs N    Number of parallel jobs (default: 20)"
    echo "  -h, --help      Show this help message"
    echo ""
    echo "Clean Options:"
    echo "  1) STM32 Wrapper Tool"
    echo "  2) TF-A Firmware"
    echo "  3) U-Boot"
    echo "  4) Linux Kernel"
    echo "  5) BuildRoot RootFS"
    echo "  6) Build Output (build/)"
    echo "  7) All"
    echo ""
    echo "Build Order:"
    echo "  1. STM32 Wrapper Tool (tools/stm32wrapper4dbg-master)"
    echo "  2. TF-A Firmware (tf-a/stm32_tf-a)"
    echo "  3. U-Boot (uboot/alientek_uboot)"
    echo "  4. Linux Kernel (interactive selection)"
    echo "      - linux/alientek_linux"
    echo "      - linux/stm32_linux-5.4.31"
    echo "  5. RootFS (rootfs/buildroot/buildroot-2025.11.1)"
    echo ""
    echo "Examples:"
    echo "  $0 -a           # Build all components with prompts"
    echo "  $0 -a -j16      # Build all with 16 parallel jobs"
    echo "  $0 -l           # Build only Linux kernel"
    echo "  $0 -c           # Clean all components (interactive)"
    echo "  $0 -m           # Start interactive menu mode"
    echo ""
    echo "Output files will be collected to ./build/ directory:"
    echo "  - tf-a-stm32mp157d-atk-trusted.stm32"
    echo "  - tf-a-stm32mp157d-atk.stm32"
    echo "  - tf-a-stm32mp157d-atk-serialboot.stm32"
    echo "  - debug-tf-a-stm32mp157d-atk-trusted.stm32 (if exists)"
    echo "  - u-boot.stm32"
    echo "  - uImage (Linux kernel)"
    echo "  - stm32mp157d-atk.dtb (device tree)"
    echo "  - tf-a.tsv (flash layout configuration)"
    echo "  - tools/stm32wrapper4dbg"
    echo ""
}

# Parse command line arguments
BUILD_TOOLS=false
BUILD_TF_A=false
BUILD_UBOOT=false
BUILD_LINUX=false
BUILD_ROOTFS=false
CLEAN=false
COLLECT=false
PROMPT_ALL_ON_BUILD=false

# If no arguments provided, show usage
if [ $# -eq 0 ]; then
    usage
    exit 0
fi

while [[ $# -gt 0 ]]; do
    case $1 in
        -a|--all)
            BUILD_TOOLS=true
            BUILD_TF_A=true
            BUILD_UBOOT=true
            BUILD_LINUX=true
            BUILD_ROOTFS=true
            shift
            ;;
        -c|--clean)
            CLEAN=true
            shift
            ;;
        -b|--build)
            BUILD_TOOLS=true
            BUILD_TF_A=true
            BUILD_UBOOT=true
            BUILD_LINUX=true
            BUILD_ROOTFS=true
            PROMPT_ALL_ON_BUILD=true
            shift
            ;;
        -l|--linux)
            BUILD_LINUX=true
            shift
            ;;
        -r|--rootfs)
            BUILD_ROOTFS=true
            shift
            ;;
        -m|--menu)
            # Interactive menu mode (default behavior)
            shift
            ;;
        -j|--jobs)
            if [[ -n "$2" && "$2" =~ ^[0-9]+$ ]]; then
                JOBS="$2"
                export MAKEFLAGS="-j${JOBS}"
                shift 2
            else
                print_error "Option -j requires a numeric argument"
                exit 1
            fi
            ;;
        -j*)
            # Handle -jN format
            JOBS="${1#-j}"
            if [[ "$JOBS" =~ ^[0-9]+$ ]]; then
                export MAKEFLAGS="-j${JOBS}"
                shift
            else
                print_error "Invalid -j option: $1"
                exit 1
            fi
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Execute requested operations
if [[ "$CLEAN" == "true" ]]; then
    clean_all
    exit 0
fi

# If -b was used, ask once whether to proceed with full build+collect;
# if confirmed set NON_INTERACTIVE so subsequent per-component prompts are skipped.
if [ "$PROMPT_ALL_ON_BUILD" = "true" ]; then
    print_question "是否要全部构建并拷贝打包? [Y/n]"
    read -r _response
    case $_response in
        [Nn][Oo]|[Nn])
            print_info "取消全部构建，切换为逐个组件询问"
            PROMPT_ALL_ON_BUILD=false
            ;;
        *)
            NON_INTERACTIVE=true
            # 请求一次 sudo 凭据并启动 keep-alive，确保后续 sudo 调用在超时前不再提示密码
            if command_exists sudo; then
                print_info "请求 sudo 凭据以便非交互式构建（只询问一次）..."
                if sudo -v; then
                    # 后台保持 sudo 会话有效，每 60 秒刷新一次时间戳
                    ( while true; do sudo -n true; sleep 60; done ) &
                    SUDO_KEEPALIVE_PID=$!
                    # 确保退出时清理后台进程
                    trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT
                else
                    print_warning "sudo 验证失败；后续受限操作仍可能提示密码或失败。"
                fi
            else
                print_warning "系统中未检测到 sudo，受限操作可能需要以 root 运行。"
            fi
            ;;
    esac
fi

if [[ "$BUILD_TOOLS" == "true" && "$BUILD_TF_A" == "true" && "$BUILD_UBOOT" == "true" && "$BUILD_LINUX" == "true" && "$BUILD_ROOTFS" == "true" ]]; then
    # Full build mode - build all components in order
    print_info "Starting full build process (tools + TF-A + U-Boot + Linux + RootFS)..."
    build_tools
    build_tf_a
    build_uboot
    build_linux
    build_rootfs
    collect_outputs

    # BootFS packing
    if ! prompt_user "BootFS" "打包"; then
        print_info "跳过 BootFS 打包"
    else
        UIMAGE="$BUILD_OUTPUT_DIR/uImage"
        DTB="$BUILD_OUTPUT_DIR/stm32mp157d-atk.dtb"
        if [ -f "$UIMAGE" ] && [ -f "$DTB" ]; then
            # Use the create_bootfs.sh located in this repository if available
            CREATE_BOOTFS="$SCRIPT_DIR/create_bootfs.sh"
            if [ -f "$CREATE_BOOTFS" ]; then
                bash "$CREATE_BOOTFS" -u "$UIMAGE" -d "$DTB"
            else
                print_warning "create_bootfs.sh not found at: $CREATE_BOOTFS, skipping bootfs creation"
            fi
        else
            print_warning "uImage or dtb not found, skipping bootfs creation"
        fi
    fi
elif [[ "$BUILD_TOOLS" == "true" && "$BUILD_TF_A" == "true" && "$BUILD_UBOOT" == "true" ]]; then
    # Build tools, TF-A, and U-Boot
    print_info "Starting build process (tools + TF-A + U-Boot)..."
    build_tools
    build_tf_a
    build_uboot
    collect_outputs
elif [[ "$BUILD_TOOLS" == "true" ]]; then
    # Individual component builds
    build_tools
    collect_outputs
elif [[ "$BUILD_TF_A" == "true" ]]; then
    build_tf_a
    collect_outputs
elif [[ "$BUILD_UBOOT" == "true" ]]; then
    build_uboot
    collect_outputs
elif [[ "$BUILD_LINUX" == "true" ]]; then
    build_linux
    collect_outputs
elif [[ "$BUILD_ROOTFS" == "true" ]]; then
    build_rootfs
    collect_outputs
else
    # Default interactive mode
    print_info "Starting interactive build mode..."
    build_all
    collect_outputs
fi

print_info "Build script completed successfully!"
print_info "Use '$0 -h' to see all available options."