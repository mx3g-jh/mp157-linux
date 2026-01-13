# SPDX-License-Identifier: GPL-2.0-or-later OR BSD-3-Clause
# Copyright (c) 2019-2020, STMicroelectronics - All Rights Reserved

# Default build system is CMake
BUILD_DIR ?= build

# Check if CMake is available
CMAKE := $(shell command -v cmake 2>/dev/null)
ifdef CMAKE
USE_CMAKE := 1
else
USE_CMAKE := 0
endif

.PHONY: all clean help cmake-configure cmake-build cmake-clean legacy-build legacy-clean

# Default target - use CMake if available, otherwise fall back to legacy build
all: $(if $(filter 1,$(USE_CMAKE)),cmake-build,legacy-build)

# CMake-based build
cmake-build: cmake-configure
	@echo "Building with CMake..."
	$(MAKE) -C $(BUILD_DIR)

cmake-configure:
	@echo "Configuring CMake..."
	mkdir -p $(BUILD_DIR)
	cd $(BUILD_DIR) && cmake ..

cmake-clean:
	@echo "Cleaning CMake build..."
	rm -rf $(BUILD_DIR)

# Clean target - clean both CMake and legacy files
clean: $(if $(filter 1,$(USE_CMAKE)),cmake-clean,)
	@echo "Cleaning legacy build files..."
	rm -f stm32wrapper4dbg wrapper_stm32mp15x.bin wrapper_stm32mp15x.elf wrapper_stm32mp15x.inc

# Legacy Makefile build (fallback)
CROSS_COMPILE = arm-none-eabi-

# Without cross compiler, don't remove or rebuild it
xtool_missing := $(shell type -t $(CROSS_COMPILE){gcc,objdump} > /dev/null; echo $$?)
# Without cross compiler, don't remove or rebuild it
ifeq ($(xtool_missing),0)
extra_dep := wrapper_stm32mp15x.inc
else
extra_dep :=
endif

legacy-build: stm32wrapper4dbg

stm32wrapper4dbg: stm32wrapper4dbg.c $(extra_dep)
	$(CC) $(CFLAGS) $(LDFLAGS) -Wall $< -o $@

%.inc: %.bin
	echo '/* Generated automatically by Makefile */' > $@
	od -v -A n -t x1 $< | sed 's/ *\(..\) */0x\1,/g' >> $@

%.bin: %.elf
	$(CROSS_COMPILE)objcopy -O binary $< $@

%.elf: %.S
	$(CROSS_COMPILE)gcc -Wall -static -nostartfiles -mlittle-endian -Wa,-EL -Wl,-Ttext,0x2ffc2500 $< -o $@

.PRECIOUS: %.bin %.elf

help:
	@echo "Available targets:"
	@echo "  all (default)    - Build using CMake (if available) or legacy Makefile"
	@echo "  clean            - Clean all build artifacts"
	@echo "  cmake-build      - Force build with CMake"
	@echo "  cmake-configure  - Configure CMake build system"
	@echo "  cmake-clean      - Clean CMake build files"
	@echo "  legacy-build     - Build with legacy Makefile"
	@echo "  help             - Show this help"
