#!/bin/sh
# build.sh - run BusyBox defconfig with selectable CROSS_COMPILE prefix
set -e

# Predefined prefixes
PREFIX_GNU="/home/mx3g/GNU/gcc-arm-9.2-2019.12-aarch64-arm-none-linux-gnueabihf/bin/arm-none-linux-gnueabihf-"
PREFIX_GCC="/home/mx3g/GCC/gcc-arm-9.2-2019.12-x86_64-arm-none-linux-gnueabihf/bin/arm-none-linux-gnueabihf-"

usage() {
	echo "Usage: $0 [gnu|gcc|<cross-prefix>]"
	echo "  gnu   - use ${PREFIX_GNU}"
	echo "  gcc   - use ${PREFIX_GCC}"
	echo "  <cross-prefix> - full CROSS_COMPILE prefix (must end with '-')"
	exit 1
}

# Choose prefix
if [ "$#" -eq 0 ]; then
	CROSS_PREFIX="${PREFIX_GNU}"
elif [ "$1" = "gnu" ]; then
	CROSS_PREFIX="${PREFIX_GNU}"
elif [ "$1" = "gcc" ]; then
	CROSS_PREFIX="${PREFIX_GCC}"
elif [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
	usage
else
	CROSS_PREFIX="$1"
fi

echo "[INFO] Using CROSS_COMPILE=${CROSS_PREFIX}"
export CROSS_COMPILE="${CROSS_PREFIX}"

# Ensure we run in BusyBox source dir
cd "$(dirname "$0")"

make stm32mp1_atk_defconfig

make
echo "[INFO] Defconfig applied"
