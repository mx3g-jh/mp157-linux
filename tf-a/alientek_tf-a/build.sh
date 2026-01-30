#!/bin/bash

# TF-A Build Script for alientek_tf-a
# Usage: ./build.sh [-c] [-b] [-h]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_A_DIR="${SCRIPT_DIR}/tf-a-stm32mp-2.2.r1"
TOOLS_DIR="${SCRIPT_DIR}/../../tools"
WRAPPER_TOOL="${TOOLS_DIR}/stm32wrapper4dbg-master/build/stm32wrapper4dbg"

# Build options
JOBS=${JOBS:-20}  # Default to 20 parallel jobs
export MAKEFLAGS="-j${JOBS}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

# Function to check if tool exists
check_tools() {
    print_info "Checking required tools..."

    # Check if wrapper tool exists
    if [ ! -x "$WRAPPER_TOOL" ]; then
        print_error "stm32wrapper4dbg tool not found at: $WRAPPER_TOOL"
        print_error "Please build it first by running:"
        print_error "  cd ${TOOLS_DIR}/stm32wrapper4dbg-master && make"
        exit 1
    fi

    # Check if TF-A directory exists
    if [ ! -d "$TF_A_DIR" ]; then
        print_error "TF-A source directory not found at: $TF_A_DIR"
        exit 1
    fi

    print_info "All required tools found."
}

# Function to build TF-A
build() {
    print_info "Starting TF-A build..."

    check_tools

    # Change to TF-A directory and run make
    cd "$TF_A_DIR"
    make -f ../Makefile.sdk all

    print_info "TF-A build completed successfully!"
}

# Function to clean build
clean() {
    print_info "Cleaning TF-A build directories..."

    # Change to TF-A directory and run clean
    cd "$TF_A_DIR"
    make -f ../Makefile.sdk clean

    print_info "Clean completed!"
}

# Function to show usage
usage() {
    echo "TF-A Build Script for alientek_tf-a"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -b, --build    Build TF-A binaries"
    echo "  -c, --clean    Clean build directories"
    echo "  -j, --jobs N   Number of parallel jobs (default: 20)"
    echo "  -h, --help     Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 -b          # Build TF-A"
    echo "  $0 -b -j20     # Build with 20 parallel jobs"
    echo "  $0 -c          # Clean build"
    echo "  $0 -c -b -j8   # Clean and build with 8 jobs"
    echo ""
}

# Parse command line arguments
BUILD=false
CLEAN=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -b|--build)
            BUILD=true
            shift
            ;;
        -c|--clean)
            CLEAN=true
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

# If no arguments provided, show usage
if [[ "$BUILD" == "false" && "$CLEAN" == "false" ]]; then
    usage
    exit 0
fi

# Execute requested operations
if [[ "$CLEAN" == "true" ]]; then
    clean
fi

if [[ "$BUILD" == "true" ]]; then
    build
fi

print_info "Done!"