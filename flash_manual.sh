#!/bin/bash

# STM32MP157 Manual Firmware Flashing Script
# This script provides step-by-step instructions for flashing firmware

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

print_command() {
    echo -e "${CYAN}[COMMAND]${NC} $1"
}

echo "================================================================="
echo "STM32MP157 Manual Firmware Flashing Guide"
echo "================================================================="
echo
print_warning "IMPORTANT: This is a step-by-step manual process."
print_warning "You must follow each step carefully and power cycle the board when instructed."
echo

# Check if files exist
if [ ! -f "${BUILD_DIR}/tf-a-stm32mp157d-atk-trusted.stm32" ]; then
    print_error "TF-A file not found: ${BUILD_DIR}/tf-a-stm32mp157d-atk-trusted.stm32"
    exit 1
fi

if [ ! -f "${BUILD_DIR}/u-boot.stm32" ]; then
    print_error "U-Boot file not found: ${BUILD_DIR}/u-boot.stm32"
    exit 1
fi

print_info "Required firmware files found ✓"
echo

echo "================================================================="
print_step "STEP 1: Flash TF-A (Trusted Firmware-A)"
echo "================================================================="
echo
print_warning "Ensure your board is in USB DFU mode:"
echo "  - Set BOOT0 = 1, BOOT1 = 1"
echo "  - Connect USB cable"
echo "  - Power on the board"
echo "  - Wait for USB device to be detected"
echo

read -p "Press Enter when board is ready in USB DFU mode..."

print_command "STM32_Programmer_CLI -c port=usb1 -d ${BUILD_DIR}/tf-a-stm32mp157d-atk-trusted.stm32 0x01 -v"

$PROGRAMMER_CLI -c port=usb1 -d "${BUILD_DIR}/tf-a-stm32mp157d-atk-trusted.stm32" 0x01 -v

if [ $? -eq 0 ]; then
    print_info "TF-A flashed successfully! ✓"
else
    print_error "TF-A flashing failed!"
    exit 1
fi

echo
echo "================================================================="
print_step "STEP 2: Power Cycle the Board"
echo "================================================================="
echo
print_warning "NOW YOU MUST POWER CYCLE THE BOARD:"
echo "  1. Disconnect the USB cable"
echo "  2. Keep BOOT0 = 1, BOOT1 = 1 (USB boot mode)"
echo "  3. Reconnect power/USB cable"
echo "  4. Wait for the board to re-enter USB DFU mode"
echo "  5. The board should now be running the new TF-A"
echo

read -p "Press Enter after you have power cycled the board..."

echo
echo "================================================================="
print_step "STEP 3: Flash U-Boot"
echo "================================================================="
echo
print_command "STM32_Programmer_CLI -c port=usb1 -d ${BUILD_DIR}/u-boot.stm32 0x03 -v"

$PROGRAMMER_CLI -c port=usb1 -d "${BUILD_DIR}/u-boot.stm32" 0x03 -v

if [ $? -eq 0 ]; then
    print_info "U-Boot flashed successfully! ✓"
else
    print_error "U-Boot flashing failed!"
    exit 1
fi

echo
echo "================================================================="
print_step "STEP 4: Final Setup"
echo "================================================================="
echo
print_info "Firmware flashing completed successfully!"
print_warning "To boot from the new firmware:"
echo "  1. Set BOOT0 = 0, BOOT1 = 0 (normal boot mode)"
echo "  2. Power cycle the board"
echo "  3. The board should now boot with TF-A + U-Boot"
echo
print_info "If you encounter issues:"
echo "  - Check serial console output for error messages"
echo "  - Verify BOOT pin settings"
echo "  - Ensure proper power supply"
echo
echo "================================================================="