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

    # Step 1: Flash TF-A using partition ID
    print_flash "Step 1: Flashing TF-A using partition 0x01..."
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY RUN] Would execute: $PROGRAMMER_CLI -c port=usb1 -d \"$tfa_file\" 0x01 -v"
    else
        "$PROGRAMMER_CLI" -c port=usb1 -d "$tfa_file" 0x01 -v || {
            print_error "Failed to flash TF-A"
            print_warning "Try manual flashing with: STM32_Programmer_CLI -c port=usb1 -d build/tf-a-stm32mp157d-atk-trusted.stm32 0x01 -v"
            return 1
        }
    fi

    # Step 2: Prompt user to power cycle the board
    if [ "$DRY_RUN" = false ]; then
        print_info "TF-A flashing completed successfully!"
        print_warning "================================================================="
        print_warning "IMPORTANT: Please power cycle the board now!"
        print_warning "1. Disconnect USB cable"
        print_warning "2. Ensure BOOT0=1, BOOT1=1 (USB boot mode)"
        print_warning "3. Reconnect power"
        print_warning "4. Wait for device to re-enter USB DFU mode"
        print_warning "================================================================="
        echo
        read -p "Press Enter when board is powered back on and in USB DFU mode..."
    fi

    # Step 3: Flash U-Boot using partition ID
    print_flash "Step 2: Flashing U-Boot using partition 0x03..."
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY RUN] Would execute: $PROGRAMMER_CLI -c port=usb1 -d \"$uboot_file\" 0x03 -v"
    else
        "$PROGRAMMER_CLI" -c port=usb1 -d "$uboot_file" 0x03 -v || {
            print_error "Failed to flash U-Boot"
            print_warning "Try manual flashing with: STM32_Programmer_CLI -c port=usb1 -d build/u-boot.stm32 0x03 -v"
            return 1
        }
    fi

    if [ "$DRY_RUN" = true ]; then
        print_info "Dry run completed successfully! No actual flashing performed."
    else
        print_info "Firmware flashing completed successfully!"
        print_warning "Please set BOOT0=0, BOOT1=0 and power cycle to boot from new firmware"
    fi
}

# Function to flash using flash layout
flash_with_layout() {
    local layout_file="$1"
    local tfa_only="$2"
    local uboot_only="$3"

    print_step "Flashing using flash layout..."

    check_file "$layout_file" || return 1

    print_info "Flash layout file: $(basename "$layout_file")"

    # Use STM32CubeProgrammer with download command for each partition
    print_flash "Flashing firmware using flash layout..."

    # Read the TSV file and flash each partition
    local line_num=0
    while IFS=$'\t' read -r opt id name type device offset binary; do
        line_num=$((line_num + 1))

        # Skip header line
        [ "$line_num" -eq 1 ] && continue

        # Skip lines that start with '#' (comments)
        [[ "$opt" =~ ^# ]] && continue

        # Skip lines where binary is empty
        [ -z "$binary" ] && continue

        # Filter based on tfa_only or uboot_only flags
        if [ "$tfa_only" = true ]; then
            # Only flash TF-A partitions (0x01 for fsbl1-boot)
            if [ "$id" != "0x01" ]; then
                print_info "Skipping partition $id ($name) - TFA only mode"
                continue
            fi
        elif [ "$uboot_only" = true ]; then
            # Only flash U-Boot partitions (0x03 for ssbl-boot)
            if [ "$id" != "0x03" ]; then
                print_info "Skipping partition $id ($name) - U-Boot only mode"
                continue
            fi
        fi

        # Check if binary file exists
        local binary_path="${SCRIPT_DIR}/build/${binary}"
        if [ ! -f "$binary_path" ]; then
            print_warning "Binary file not found: $binary_path, skipping partition $id"
            continue
        fi

        print_info "Flashing partition $id ($name): $binary"

        if [ "$DRY_RUN" = true ]; then
            echo "[DRY RUN] Would execute: $PROGRAMMER_CLI -c port=usb1 -d \"$binary_path\" $id -v"
        else
            "$PROGRAMMER_CLI" -c port=usb1 -d \"$binary_path\" $id -v || {
                print_error "Failed to flash partition $id ($name)"
                return 1
            }
        fi
    done < "$layout_file"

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
    echo "  -l, --layout      Use flash layout file for complete flashing (recommended)"
    echo "  -d, --debug       Flash debug version of TF-A"
    echo "  --tfa-only        Flash only TF-A (partition 0x01)"
    echo "  --uboot-only      Flash only U-Boot (partition 0x03)"
    echo "  --dry-run         Show commands without executing (test mode)"
    echo "  -h, --help        Show this help message"
    echo ""
    echo "Prerequisites:"
    echo "  - STM32MP157 board connected via USB"
    echo "  - Board in USB boot mode (BOOT pins set to 1 1)"
    echo "  - STM32CubeProgrammer installed"
    echo ""
    echo "Important Notes:"
    echo "  - Due to STM32MP157 DFU limitations, TF-A and U-Boot must be flashed separately"
    echo "  - Step 1: Flash TF-A with --tfa-only, then power cycle the board"
    echo "  - Step 2: Flash U-Boot with --uboot-only after board restarts"
    echo ""
    echo "Examples:"
    echo "  $0 -t           # Flash trusted firmware (recommended)"
    echo "  $0 -s           # Flash serialboot firmware"
    echo "  $0 -l           # Use flash layout for complete flashing"
    echo "  $0 -t -d        # Flash trusted debug firmware"
    echo "  $0 --tfa-only   # Flash only TF-A (step 1)"
    echo "  $0 --uboot-only # Flash only U-Boot (step 2)"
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
    local tfa_only=false
    local uboot_only=false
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
            --tfa-only)
                tfa_only=true
                shift
                ;;
            --uboot-only)
                uboot_only=true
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

    # If TFA-only or U-Boot-only mode is specified, force layout mode
    if [ "$tfa_only" = true ] || [ "$uboot_only" = true ]; then
        use_layout=true
        if [ "$tfa_only" = true ]; then
            print_info "TFA-only mode selected, using flash layout for partition 0x01"
        else
            print_info "U-Boot-only mode selected, using flash layout for partition 0x03"
        fi
    fi

    # If no layout mode specified, suggest using layout mode for better reliability
    if [ "$use_layout" = false ] && [ "$DRY_RUN" = false ]; then
        print_warning "Direct flashing may encounter partition conflicts."
        print_info "For more reliable flashing, consider using layout mode: ./flash.sh -l"
        print_info "Or use step-by-step flashing: --tfa-only then --uboot-only"
        print_info "Continuing with direct flash mode..."
        echo
    fi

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
        flash_with_layout "$layout_file" "$tfa_only" "$uboot_only"
    else
        flash_firmware "$tfa_file" "$uboot_file"
    fi
}

# Run main function
main "$@"