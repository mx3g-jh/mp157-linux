#!/bin/bash

# STM32MP157 Linux Development Environment Build Script
# Usage: ./build.sh [-a] [-c] [-b] [-m] [-j N] [-h]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Component directories
TOOLS_DIR="${SCRIPT_DIR}/tools/stm32wrapper4dbg-master"
TF_A_DIR="${SCRIPT_DIR}/alientek_tf-a"
UBOOT_DIR="${SCRIPT_DIR}/uboot/alientek_uboot"
LINUX_DIR="${SCRIPT_DIR}/linux/alientek_linux"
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
    print_component "TF-A Firmware (alientek_tf-a)"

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

# Function to build Linux kernel
build_linux() {
    print_component "Linux Kernel (linux/alientek_linux)"

    if ! prompt_user "Linux Kernel" "构建"; then
        print_info "跳过 Linux Kernel 构建"
        return 0
    fi

    if [ ! -d "$LINUX_DIR" ]; then
        print_error "Linux directory not found: $LINUX_DIR"
        return 1
    fi

    print_step "Building Linux kernel..."
    cd "$LINUX_DIR"

    # Use the build script if available
    if [ -f "./stm32mp157d_atk.sh" ]; then
        print_info "Using Linux build script..."
        chmod +x ./stm32mp157d_atk.sh
        ./stm32mp157d_atk.sh
    else
        print_info "Using manual Linux build..."
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- distclean
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- stm32mp1_atk_defconfig
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- uImage dtbs LOADADDR=0XC2000040 -j${JOBS}
    fi

    print_info "Linux kernel built successfully!"
    return 0
}

# Function to clean all builds
clean_all() {
    print_step "Cleaning all build artifacts..."

    # Clean tools
    if [ -d "$TOOLS_DIR" ]; then
        print_component "STM32 Wrapper Tool (tools/stm32wrapper4dbg-master)"
        if prompt_user "STM32 Wrapper Tool" "清理"; then
            cd "$TOOLS_DIR"
            if [ -d "build" ]; then
                rm -rf build
            fi
            # Also clean legacy make artifacts
            make clean 2>/dev/null || true
            print_info "Tools directory cleaned."
        fi
    fi

    # Clean TF-A
    if [ -d "$TF_A_DIR" ]; then
        print_component "TF-A Firmware (alientek_tf-a)"
        if prompt_user "TF-A Firmware" "清理"; then
            cd "$TF_A_DIR"
            if [ -f "./build.sh" ]; then
                ./build.sh -c
            else
                make -f ../Makefile.sdk clean
            fi
            print_info "TF-A directory cleaned."
        fi
    fi

    # Clean U-Boot
    if [ -d "$UBOOT_DIR" ]; then
        print_component "U-Boot (uboot/alientek_uboot)"
        if prompt_user "U-Boot" "清理"; then
            cd "$UBOOT_DIR"
            if [ -f "./build.sh" ]; then
                ./build.sh -c
            else
                make distclean
            fi
            print_info "U-Boot directory cleaned."
        fi
    fi

    # Clean Linux
    if [ -d "$LINUX_DIR" ]; then
        print_component "Linux Kernel (linux/alientek_linux)"
        if prompt_user "Linux Kernel" "清理"; then
            cd "$LINUX_DIR"
            make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- distclean
            print_info "Linux directory cleaned."
        fi
    fi

    # Clean output directory
    if [ -d "$BUILD_OUTPUT_DIR" ]; then
        print_component "Build Output Directory (./build)"
        if prompt_user "Build Output Directory" "清理"; then
            rm -rf "$BUILD_OUTPUT_DIR"
            print_info "Output build directory cleaned."
        fi
    fi

    print_info "All cleaning completed!"
}

# Function to build all components
build_all() {
    print_info "Starting full build process..."

    # Build components in order
    build_tools
    build_tf_a
    build_uboot
    build_linux

    print_info "Full build process completed!"
}

# Function to collect build outputs
collect_outputs() {
    print_step "Collecting build outputs..."

    # Create output directory
    mkdir -p "$BUILD_OUTPUT_DIR"

    # Copy TF-A files
    TF_A_BUILD_DIR_TRUSTED="${TF_A_DIR}/build/trusted"
    TF_A_BUILD_DIR_SERIALBOOT="${TF_A_DIR}/build/serialboot"

    if [ -d "$TF_A_BUILD_DIR_TRUSTED" ]; then
        print_component "TF-A Trusted Files"
        # Copy specified files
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

        # Copy debug versions if they exist
        if [ -f "${TF_A_BUILD_DIR_TRUSTED}/debug-tf-a-stm32mp157d-atk-trusted.stm32" ]; then
            cp "${TF_A_BUILD_DIR_TRUSTED}/debug-tf-a-stm32mp157d-atk-trusted.stm32" "$BUILD_OUTPUT_DIR/"
            print_info "Copied debug-tf-a-stm32mp157d-atk-trusted.stm32"
        fi
    else
        print_warning "TF-A trusted build directory not found: $TF_A_BUILD_DIR_TRUSTED"
    fi

        # Copy pre-built TF-A serialboot from flashlayout (not from build output)
    print_component "Pre-built TF-A Serialboot Files"
    FLASHLAYOUT_DIR="${SCRIPT_DIR}/tools/flashlayout"
    if [ -f "${FLASHLAYOUT_DIR}/tf-a-stm32mp157d-atk-serialboot.stm32" ]; then
        cp "${FLASHLAYOUT_DIR}/tf-a-stm32mp157d-atk-serialboot.stm32" "$BUILD_OUTPUT_DIR/"
        print_info "Copied tf-a-stm32mp157d-atk-serialboot.stm32 (from flashlayout)"
    else
        print_warning "tf-a-stm32mp157d-atk-serialboot.stm32 not found in flashlayout directory"
    fi

        # Copy flash layout files
        if [ -f "${FLASHLAYOUT_DIR}/tf-a.tsv" ]; then
            cp "${FLASHLAYOUT_DIR}/tf-a.tsv" "$BUILD_OUTPUT_DIR/"
            print_info "Copied tf-a.tsv (basic flash layout)"
        fi

        if [ -f "${FLASHLAYOUT_DIR}/tf-a-with-FileSystem.tsv" ]; then
            cp "${FLASHLAYOUT_DIR}/tf-a-with-FileSystem.tsv" "$BUILD_OUTPUT_DIR/"
            print_info "Copied tf-a-with-FileSystem.tsv (complete flash layout)"
        fi

    # Copy U-Boot files
    if [ -f "${UBOOT_DIR}/u-boot.stm32" ]; then
        print_component "U-Boot Files"
        cp "${UBOOT_DIR}/u-boot.stm32" "$BUILD_OUTPUT_DIR/"
        print_info "Copied u-boot.stm32"
    fi

    # Copy Linux kernel files
    if [ -d "$LINUX_DIR" ]; then
        print_component "Linux Kernel Files"
        # Copy uImage if it exists
        if [ -f "${LINUX_DIR}/arch/arm/boot/uImage" ]; then
            cp "${LINUX_DIR}/arch/arm/boot/uImage" "$BUILD_OUTPUT_DIR/"
            print_info "Copied uImage (Linux kernel)"
        else
            print_warning "uImage not found in Linux build directory"
        fi

        # Copy device tree if it exists
        if [ -f "${LINUX_DIR}/arch/arm/boot/dts/stm32mp157d-atk.dtb" ]; then
            cp "${LINUX_DIR}/arch/arm/boot/dts/stm32mp157d-atk.dtb" "$BUILD_OUTPUT_DIR/"
            print_info "Copied stm32mp157d-atk.dtb (device tree)"
        elif ls "${LINUX_DIR}/arch/arm/boot/dts/"stm32mp157*.dtb >/dev/null 2>&1; then
            # Copy any stm32mp157 dtb files
            cp "${LINUX_DIR}/arch/arm/boot/dts/"stm32mp157*.dtb "$BUILD_OUTPUT_DIR/" 2>/dev/null
            print_info "Copied STM32MP157 device tree files"
        else
            print_warning "STM32MP157 device tree files not found"
        fi
    else
        print_warning "Linux directory not found: $LINUX_DIR"
    fi

    # Copy Flash Layout files
    FLASHLAYOUT_DIR="${SCRIPT_DIR}/tools/flashlayout"
    if [ -d "$FLASHLAYOUT_DIR" ]; then
        print_component "Flash Layout Files"
        if [ -f "${FLASHLAYOUT_DIR}/tf-a.tsv" ]; then
            cp "${FLASHLAYOUT_DIR}/tf-a.tsv" "$BUILD_OUTPUT_DIR/"
            print_info "Copied tf-a.tsv flash layout"
        else
            print_warning "tf-a.tsv flash layout not found"
        fi

    else
        print_warning "Flash layout directory not found: $FLASHLAYOUT_DIR"
    fi

    # Copy tools if built
    if [ -f "${TOOLS_DIR}/build/stm32wrapper4dbg" ]; then
        print_component "Tool Files"
        mkdir -p "${BUILD_OUTPUT_DIR}/tools"
        cp "${TOOLS_DIR}/build/stm32wrapper4dbg" "${BUILD_OUTPUT_DIR}/tools/"
        print_info "Copied stm32wrapper4dbg tool"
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
    echo "  -a, --all       Build all components (tools + TF-A + U-Boot + Linux)"
    echo "  -c, --clean     Clean all build artifacts (interactive)"
    echo "  -b, --build     Build all components (same as -a)"
    echo "  -l, --linux     Build only Linux kernel"
    echo "  -m, --menu      Interactive menu mode (default)"
    echo "  -j, --jobs N    Number of parallel jobs (default: 20)"
    echo "  -h, --help      Show this help message"
    echo ""
    echo "Build Order:"
    echo "  1. STM32 Wrapper Tool (tools/stm32wrapper4dbg-master)"
    echo "  2. TF-A Firmware (alientek_tf-a)"
    echo "  3. U-Boot (uboot/alientek_uboot)"
    echo "  4. Linux Kernel (linux/alientek_linux)"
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
CLEAN=false
COLLECT=false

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
            shift
            ;;
        -l|--linux)
            BUILD_LINUX=true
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

if [[ "$BUILD_TOOLS" == "true" && "$BUILD_TF_A" == "true" && "$BUILD_UBOOT" == "true" && "$BUILD_LINUX" == "true" ]]; then
    # Full build mode - build all components in order
    print_info "Starting full build process (tools + TF-A + U-Boot + Linux)..."
    build_tools
    build_tf_a
    build_uboot
    build_linux
    collect_outputs

    # BootFS packing
    if ! prompt_user "BootFS" "打包"; then
        print_info "跳过 BootFS 打包"
    else
        UIMAGE="$BUILD_OUTPUT_DIR/uImage"
        DTB="$BUILD_OUTPUT_DIR/stm32mp157d-atk.dtb"
        if [ -f "$UIMAGE" ] && [ -f "$DTB" ]; then
            SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
            "$SCRIPT_DIR/create_bootfs.sh" -u "$UIMAGE" -d "$DTB"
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
else
    # Default interactive mode
    print_info "Starting interactive build mode..."
    build_all
    collect_outputs
fi

print_info "Build script completed successfully!"
print_info "Use '$0 -h' to see all available options."