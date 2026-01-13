# SPDX-License-Identifier: GPL-2.0-or-later OR BSD-3-Clause
# Copyright (c) 2019-2020, STMicroelectronics - All Rights Reserved

cmake_minimum_required(VERSION 3.10)
project(stm32wrapper4dbg C)

# 设置 C 标准
set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

# 交叉编译器设置
set(CROSS_COMPILE "arm-none-eabi-" CACHE STRING "Cross compiler prefix")

# 检查交叉编译器是否存在
find_program(CROSS_GCC NAMES ${CROSS_COMPILE}gcc)
find_program(CROSS_OBJCOPY NAMES ${CROSS_COMPILE}objcopy)

# 检查是否有交叉编译器
if(CROSS_GCC AND CROSS_OBJCOPY)
    message(STATUS "Found cross compiler: ${CROSS_GCC}")
    set(HAVE_CROSS_COMPILER TRUE)
else()
    message(STATUS "Cross compiler not found, using existing wrapper_stm32mp15x.inc")
    set(HAVE_CROSS_COMPILER FALSE)
endif()

# 生成 wrapper_stm32mp15x.inc 的规则
if(HAVE_CROSS_COMPILER)
    # 从 .S 文件生成 .elf
    add_custom_command(
        OUTPUT wrapper_stm32mp15x.elf
        COMMAND ${CROSS_GCC} -Wall -static -nostartfiles -mlittle-endian 
                -Wa,-EL -Wl,-Ttext,0x2ffc2500 
                ${CMAKE_CURRENT_SOURCE_DIR}/wrapper_stm32mp15x.S 
                -o ${CMAKE_CURRENT_BINARY_DIR}/wrapper_stm32mp15x.elf
        DEPENDS wrapper_stm32mp15x.S
        COMMENT "Compiling wrapper_stm32mp15x.S to wrapper_stm32mp15x.elf"
    )

    # 从 .elf 文件生成 .bin
    add_custom_command(
        OUTPUT wrapper_stm32mp15x.bin
        COMMAND ${CROSS_OBJCOPY} -O binary 
                ${CMAKE_CURRENT_BINARY_DIR}/wrapper_stm32mp15x.elf 
                ${CMAKE_CURRENT_BINARY_DIR}/wrapper_stm32mp15x.bin
        DEPENDS wrapper_stm32mp15x.elf
        COMMENT "Converting wrapper_stm32mp15x.elf to wrapper_stm32mp15x.bin"
    )

    # 从 .bin 文件生成 .inc
    add_custom_command(
        OUTPUT wrapper_stm32mp15x.inc
        COMMAND ${CMAKE_COMMAND}
                -DBIN_FILE=wrapper_stm32mp15x.bin
                -DINC_FILE=wrapper_stm32mp15x.inc
                -P ${CMAKE_CURRENT_SOURCE_DIR}/generate_wrapper_inc.cmake
        DEPENDS wrapper_stm32mp15x.bin
        WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}
        COMMENT "Generating wrapper_stm32mp15x.inc from wrapper_stm32mp15x.bin"
    )
else()
    # 如果没有交叉编译器，检查源目录中是否有 .inc 文件
    if(EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/wrapper_stm32mp15x.inc)
        # 复制现有的 .inc 文件到构建目录
        add_custom_command(
            OUTPUT wrapper_stm32mp15x.inc
            COMMAND ${CMAKE_COMMAND} -E copy 
                    ${CMAKE_CURRENT_SOURCE_DIR}/wrapper_stm32mp15x.inc 
                    ${CMAKE_CURRENT_BINARY_DIR}/wrapper_stm32mp15x.inc
            DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/wrapper_stm32mp15x.inc
            COMMENT "Copying existing wrapper_stm32mp15x.inc"
        )
    else()
        message(FATAL_ERROR "Cross compiler not found and wrapper_stm32mp15x.inc does not exist")
    endif()
endif()

# 添加包含目录，使能找到生成的 .inc 文件
include_directories(${CMAKE_CURRENT_BINARY_DIR})

# 创建一个自定义目标来生成 wrapper_stm32mp15x.inc
add_custom_target(generate_wrapper DEPENDS wrapper_stm32mp15x.inc)

# 编译主程序
add_executable(stm32wrapper4dbg stm32wrapper4dbg.c)
target_compile_options(stm32wrapper4dbg PRIVATE -Wall)
target_link_options(stm32wrapper4dbg PRIVATE -Wall)

# 确保在编译主程序之前生成 .inc 文件
add_dependencies(stm32wrapper4dbg generate_wrapper)

# 安装规则
install(TARGETS stm32wrapper4dbg DESTINATION bin)
install(FILES stm32wrapper4dbg.1 DESTINATION share/man/man1)
