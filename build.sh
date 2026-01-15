#!/bin/bash

# STM32MP157 Linux Development Environment Build Script
# Usage: ./build.sh [-t] [-a] [-b] [-c] [-h]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Component directories
TOOLS_DIR="${SCRIPT_DIR}/tools/stm32wrapper4dbg-master"
TF_A_DIR="${SCRIPT_DIR}/alientek_tf-a"
BUILD_OUTPUT_DIR="${SCRIPT_DIR}/build"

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

# Function to build STM32 wrapper tool
build_tools() {
    print_step "Building STM32 wrapper debugging tool..."

    if [ ! -d "$TOOLS_DIR" ]; then
        print_error "Tools directory not found: $TOOLS_DIR"
        exit 1
    fi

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
}

# Function to build TF-A
build_tf_a() {
    print_step "Building TF-A firmware..."

    if [ ! -d "$TF_A_DIR" ]; then
        print_error "TF-A directory not found: $TF_A_DIR"
        exit 1
    fi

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
}

# Function to clean all builds
clean_all() {
    print_step "Cleaning all build artifacts..."

    # Clean tools
    if [ -d "$TOOLS_DIR" ]; then
        cd "$TOOLS_DIR"
        if [ -d "build" ]; then
            rm -rf build
        fi
        # Also clean legacy make artifacts
        make clean 2>/dev/null || true
        print_info "Tools directory cleaned."
    fi

    # Clean TF-A
    if [ -d "$TF_A_DIR" ]; then
        cd "$TF_A_DIR"
        if [ -f "./build.sh" ]; then
            ./build.sh -c
        else
            make -f ../Makefile.sdk clean
        fi
        print_info "TF-A directory cleaned."
    fi

    # Clean output directory
    if [ -d "$BUILD_OUTPUT_DIR" ]; then
        rm -rf "$BUILD_OUTPUT_DIR"
        print_info "Output build directory cleaned."
    fi

    print_info "All cleaning completed!"
}

# Function to collect build outputs
collect_outputs() {
    print_step "Collecting build outputs..."

    # Create output directory
    mkdir -p "$BUILD_OUTPUT_DIR"

    # Copy TF-A files
    TF_A_BUILD_DIR="${TF_A_DIR}/build/trusted"

    if [ -d "$TF_A_BUILD_DIR" ]; then
        # Copy specified files
        if [ -f "${TF_A_BUILD_DIR}/tf-a-stm32mp157d-atk-trusted.stm32" ]; then
            cp "${TF_A_BUILD_DIR}/tf-a-stm32mp157d-atk-trusted.stm32" "$BUILD_OUTPUT_DIR/"
            print_info "Copied tf-a-stm32mp157d-atk-trusted.stm32"
        else
            print_warning "tf-a-stm32mp157d-atk-trusted.stm32 not found"
        fi

        if [ -f "${TF_A_BUILD_DIR}/tf-a-stm32mp157d-atk.stm32" ]; then
            cp "${TF_A_BUILD_DIR}/tf-a-stm32mp157d-atk.stm32" "$BUILD_OUTPUT_DIR/"
            print_info "Copied tf-a-stm32mp157d-atk.stm32"
        else
            print_warning "tf-a-stm32mp157d-atk.stm32 not found"
        fi

        # Copy debug versions if they exist
        if [ -f "${TF_A_BUILD_DIR}/debug-tf-a-stm32mp157d-atk-trusted.stm32" ]; then
            cp "${TF_A_BUILD_DIR}/debug-tf-a-stm32mp157d-atk-trusted.stm32" "$BUILD_OUTPUT_DIR/"
            print_info "Copied debug-tf-a-stm32mp157d-atk-trusted.stm32"
        fi
    else
        print_error "TF-A build directory not found: $TF_A_BUILD_DIR"
        exit 1
    fi

    # Copy tools if built
    if [ -f "${TOOLS_DIR}/build/stm32wrapper4dbg" ]; then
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
    echo "  -t, --tools     Build STM32 wrapper debugging tool only"
    echo "  -a, --tf-a      Build TF-A firmware only"
    echo "  -b, --build     Build both tools and TF-A (default)"
    echo "  -c, --clean     Clean all build artifacts"
    echo "  -o, --collect   Collect build outputs to build/ directory"
    echo "  -j, --jobs N    Number of parallel jobs (default: 20)"
    echo "  -h, --help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 -b           # Build everything (tools + TF-A)"
    echo "  $0 -b -j20      # Build with 20 parallel jobs"
    echo "  $0 -t -j$(nproc) # Build tools using all CPU cores"
    echo "  $0 -a -j8       # Build TF-A with 8 parallel jobs"
    echo "  $0 -c           # Clean all"
    echo "  $0 -b -o        # Build everything and collect outputs"
    echo ""
    echo "Output files will be collected to ./build/ directory:"
    echo "  - tf-a-stm32mp157d-atk-trusted.stm32"
    echo "  - tf-a-stm32mp157d-atk.stm32"
    echo "  - debug-tf-a-stm32mp157d-atk-trusted.stm32 (if exists)"
    echo "  - tools/stm32wrapper4dbg"
    echo ""
}

# Parse command line arguments
BUILD_TOOLS=false
BUILD_TF_A=false
CLEAN=false
COLLECT=false

# If no arguments provided, show usage
if [ $# -eq 0 ]; then
    usage
    exit 0
fi

while [[ $# -gt 0 ]]; do
    case $1 in
        -t|--tools)
            BUILD_TOOLS=true
            shift
            ;;
        -a|--tf-a)
            BUILD_TF_A=true
            shift
            ;;
        -b|--build)
            BUILD_TOOLS=true
            BUILD_TF_A=true
            shift
            ;;
        -c|--clean)
            CLEAN=true
            shift
            ;;
        -o|--collect)
            COLLECT=true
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

if [[ "$BUILD_TOOLS" == "true" ]]; then
    build_tools
fi

if [[ "$BUILD_TF_A" == "true" ]]; then
    build_tf_a
fi

if [[ "$COLLECT" == "true" ]] || [[ "$BUILD_TOOLS" == "true" && "$BUILD_TF_A" == "true" ]]; then
    collect_outputs
fi

print_info "Build script completed successfully!"
print_info "Use '$0 -h' to see all available options."