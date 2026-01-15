#!/bin/bash

# STM32MP157 Firmware Flashing Script
# Usage: ./flash.sh [-t <trusted|serialboot>] [-d] [-h]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"

# STM32CubeProgrammer CLI path
PROGRAMMER_CLI="/home/mx3g/STMicroelectronics/STM32Cube/STM32CubeProgrammer/bin/STM32_Programmer_CLI"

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

print_flash() {
    echo -e "${PURPLE}[FLASH]${NC} $1"
}

# Function to check if file exists
check_file() {
    local file="$1"
    if [ ! -f "$file" ]; then
        print_error "Required file not found: $file"
        return 1
    fi
    return 0
}

# Function to check STM32CubeProgrammer
check_programmer() {
    if [ ! -x "$PROGRAMMER_CLI" ]; then
        print_error "STM32CubeProgrammer CLI not found at: $PROGRAMMER_CLI"
        print_error "Please install STM32CubeProgrammer or update the path in this script"
        exit 1
    fi

    print_info "STM32CubeProgrammer CLI found: $PROGRAMMER_CLI"
}

# Function to flash TF-A and U-Boot
flash_firmware() {
    local tfa_file="$1"
    local uboot_file="$2"

    print_step "Starting firmware flashing process..."

    # Check required files
    check_file "$tfa_file" || return 1
    check_file "$uboot_file" || return 1

    print_info "TF-A file: $(basename "$tfa_file")"
    print_info "U-Boot file: $(basename "$uboot_file")"

    # Flash TF-A to boot partitions
    print_flash "Flashing TF-A to boot partitions..."
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY RUN] Would execute: $PROGRAMMER_CLI -c port=usb1 -w \"$tfa_file\" 0x0 -v"
    else
        "$PROGRAMMER_CLI" -c port=usb1 -w "$tfa_file" 0x0 -v || {
            print_error "Failed to flash TF-A"
            return 1
        }
    fi

    # Flash U-Boot to main memory
    print_flash "Flashing U-Boot to main memory..."
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY RUN] Would execute: $PROGRAMMER_CLI -c port=usb1 -w \"$uboot_file\" 0x00080000 -v"
    else
        "$PROGRAMMER_CLI" -c port=usb1 -w "$uboot_file" 0x00080000 -v || {
            print_error "Failed to flash U-Boot"
            return 1
        }
    fi

    if [ "$DRY_RUN" = true ]; then
        print_info "Dry run completed successfully! No actual flashing performed."
    else
        print_info "Firmware flashing completed successfully!"
        print_warning "Please power cycle the board to boot with new firmware"
    fi
}

# Function to flash using flash layout
flash_with_layout() {
    local layout_file="$1"

    print_step "Flashing using flash layout..."

    check_file "$layout_file" || return 1

    print_info "Flash layout file: $(basename "$layout_file")"

    # Use STM32CubeProgrammer with flash layout
    print_flash "Flashing firmware using flash layout..."
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY RUN] Would execute: $PROGRAMMER_CLI -c port=usb1 -flashlayout \"$layout_file\" -v"
    else
        "$PROGRAMMER_CLI" -c port=usb1 -flashlayout "$layout_file" -v || {
            print_error "Failed to flash using flash layout"
            return 1
        }
    fi

    if [ "$DRY_RUN" = true ]; then
        print_info "Flash layout dry run completed successfully! No actual flashing performed."
    else
        print_info "Flash layout flashing completed successfully!"
    fi
}

# Function to show usage
usage() {
    echo "STM32MP157 Firmware Flashing Script"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -t, --trusted     Flash trusted TF-A + U-Boot (default)"
    echo "  -s, --serialboot  Flash serialboot TF-A + U-Boot"
    echo "  -l, --layout      Use flash layout file for complete flashing"
    echo "  -d, --debug       Flash debug version of TF-A"
    echo "  --dry-run         Show commands without executing (test mode)"
    echo "  -h, --help        Show this help message"
    echo ""
    echo "Prerequisites:"
    echo "  - STM32MP157 board connected via USB"
    echo "  - Board in USB boot mode (BOOT pins set to 1 1)"
    echo "  - STM32CubeProgrammer installed"
    echo ""
    echo "Examples:"
    echo "  $0 -t           # Flash trusted firmware (recommended)"
    echo "  $0 -s           # Flash serialboot firmware"
    echo "  $0 -l           # Use flash layout for complete flashing"
    echo "  $0 -t -d        # Flash trusted debug firmware"
    echo ""
    echo "Available firmware files in ./build/:"
    ls -1 "$BUILD_DIR"/*.stm32 2>/dev/null | sed 's/.*\///' | sed 's/^/  - /' || echo "  No .stm32 files found"
    echo ""
}

# Main script
main() {
    local flash_mode="trusted"
    local use_debug=false
    local use_layout=false
    DRY_RUN=false

    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -t|--trusted)
                flash_mode="trusted"
                shift
                ;;
            -s|--serialboot)
                flash_mode="serialboot"
                shift
                ;;
            -l|--layout)
                use_layout=true
                shift
                ;;
            -d|--debug)
                use_debug=true
                shift
                ;;
            --dry-run)
                DRY_RUN=true
                shift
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

    # Check prerequisites
    check_programmer

    if [ ! -d "$BUILD_DIR" ]; then
        print_error "Build directory not found: $BUILD_DIR"
        print_error "Please run './build.sh -a' first to build firmware"
        exit 1
    fi

    # Determine firmware files
    local tfa_file=""
    local uboot_file="${BUILD_DIR}/u-boot.stm32"

    if [ "$use_debug" = true ]; then
        tfa_file="${BUILD_DIR}/debug-tf-a-stm32mp157d-atk-trusted.stm32"
    elif [ "$flash_mode" = "serialboot" ]; then
        tfa_file="${BUILD_DIR}/tf-a-stm32mp157d-atk-serialboot.stm32"
    else
        tfa_file="${BUILD_DIR}/tf-a-stm32mp157d-atk-trusted.stm32"
    fi

    if [ "$use_layout" = true ]; then
        local layout_file="${BUILD_DIR}/tf-a.tsv"
        flash_with_layout "$layout_file"
    else
        flash_firmware "$tfa_file" "$uboot_file"
    fi
}

# Run main function
main "$@"