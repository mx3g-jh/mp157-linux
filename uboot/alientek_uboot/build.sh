#!/bin/bash

# U-Boot Build Script for alientek_uboot
# Usage: ./build.sh [-c] [-m] [-b] [-h]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UBOOT_DIR="${SCRIPT_DIR}"

# Build options
JOBS=${JOBS:-20}  # Default to 20 parallel jobs
export MAKEFLAGS="-j${JOBS}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to configure U-Boot
configure_uboot() {
    print_step "Configuring U-Boot..."

    # Check if .config exists, if not, use default config
    if [ ! -f ".config" ]; then
        print_info "No .config found, using stm32mp157d_atk_defconfig"
        make ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- stm32mp157d_atk_defconfig
    else
        print_info "Using existing .config"
    fi

    print_info "U-Boot configured successfully!"
}

# Function to build U-Boot
build_uboot() {
    print_step "Building U-Boot..."

    # Ensure configuration exists before building
    if [ ! -f ".config" ]; then
        print_info "No configuration found, configuring U-Boot first..."
        configure_uboot
    fi

    # Set DTC to use system dtc to avoid compilation issues
    export DTC=/usr/bin/dtc

    # Modify scripts/dtc/Makefile to skip dtc compilation if needed
    if ! grep -q "^#hostprogs-y" scripts/dtc/Makefile 2>/dev/null; then
        sed -i 's/hostprogs-y\t:= dtc/#hostprogs-y\t:= dtc/' scripts/dtc/Makefile
        print_info "Modified dtc Makefile to skip compilation"
    fi

    # Build U-Boot
    make V=1 ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf- DEVICE_TREE=stm32mp157d-atk all

    print_info "U-Boot built successfully!"
}

# Function to clean build
clean_uboot() {
    print_step "Cleaning U-Boot build..."

    make distclean

    # Restore scripts/dtc/Makefile if it was modified
    if grep -q "^#hostprogs-y" scripts/dtc/Makefile 2>/dev/null; then
        sed -i 's/#hostprogs-y/hostprogs-y/' scripts/dtc/Makefile
        print_info "Restored dtc Makefile"
    fi

    print_info "Clean completed!"
}

# Function to do full rebuild
fullrebuild_uboot() {
    print_step "Full rebuild of U-Boot..."

    clean_uboot
    configure_uboot
    build_uboot

    print_info "Full rebuild completed successfully!"
}

# Function to show build status
show_status() {
    print_step "U-Boot Build Status"

    if [ -f "u-boot" ]; then
        UBOOT_SIZE=$(stat -c%s u-boot 2>/dev/null || stat -f%z u-boot 2>/dev/null || echo "unknown")
        echo "U-Boot binary: u-boot (${UBOOT_SIZE} bytes)"
    else
        echo "U-Boot binary: NOT FOUND"
    fi

    if [ -f ".config" ]; then
        echo "Configuration: .config (exists)"
    else
        echo "Configuration: NOT FOUND"
    fi

    if [ -f "u-boot-nodtb.bin" ]; then
        NODTB_SIZE=$(stat -c%s u-boot-nodtb.bin 2>/dev/null || stat -f%z u-boot-nodtb.bin 2>/dev/null || echo "unknown")
        echo "U-Boot no-dtb: u-boot-nodtb.bin (${NODTB_SIZE} bytes)"
    fi
}

# Function to show usage
usage() {
    echo "U-Boot Build Script for alientek_uboot"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -c, --clean     Clean build artifacts (distclean)"
    echo "  -m, --config    Configure U-Boot (stm32mp157d_atk_defconfig)"
    echo "  -b, --build     Build U-Boot"
    echo "  -f, --full      Full rebuild (clean + config + build)"
    echo "  -s, --status    Show build status"
    echo "  -j, --jobs N    Number of parallel jobs (default: 20)"
    echo "  -h, --help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 -f           # Full rebuild"
    echo "  $0 -f -j20      # Full rebuild with 20 parallel jobs"
    echo "  $0 -c -m -b     # Clean, configure, then build"
    echo "  $0 -b -j$(nproc) # Build using all CPU cores"
    echo "  $0 -s           # Show current build status"
    echo ""
    echo "Default device tree: stm32mp157d-atk"
    echo "Cross compiler: arm-none-linux-gnueabihf-"
    echo ""
}

# Parse command line arguments
CLEAN=false
CONFIG=false
BUILD=false
FULL=false
STATUS=false

# If no arguments provided, show usage
if [ $# -eq 0 ]; then
    usage
    exit 0
fi

while [[ $# -gt 0 ]]; do
    case $1 in
        -c|--clean)
            CLEAN=true
            shift
            ;;
        -m|--config)
            CONFIG=true
            shift
            ;;
        -b|--build)
            BUILD=true
            shift
            ;;
        -f|--full)
            FULL=true
            shift
            ;;
        -s|--status)
            STATUS=true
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
if [[ "$STATUS" == "true" ]]; then
    show_status
    exit 0
fi

if [[ "$FULL" == "true" ]]; then
    fullrebuild_uboot
elif [[ "$CLEAN" == "true" ]]; then
    clean_uboot
fi

if [[ "$CONFIG" == "true" ]]; then
    configure_uboot
fi

if [[ "$BUILD" == "true" ]]; then
    build_uboot
fi

print_info "Build script completed successfully!"
print_info "Use '$0 -h' to see all available options."