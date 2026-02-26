#!/bin/bash
set -euo pipefail

# 默认参数
SRC_DIR="build"
TARGET="mx3g@192.168.31.150"
REMOTE_DIR="/Users/mx3g/work_space/share_space/stm_build"
PORT=""
ASSUME_YES=false

usage() {
    cat <<EOF
Usage: $0 -t user@host [-s src_dir] [-d remote_dir] [-p port] [-y]
  -t  target (user@host) e.g. mx3g@192.168.64.1
  -s  local source directory to copy (default: build)
  -d  remote destination path (default: /Users/mx3g/work_space/share_space/stm_build)
  -p  ssh port (optional)
  -y  assume yes (no interactive prompt)
EOF
    exit 1
}

while getopts ":t:s:d:p:yh" opt; do
    case "$opt" in
        t) TARGET="$OPTARG" ;;
        s) SRC_DIR="$OPTARG" ;;
        d) REMOTE_DIR="$OPTARG" ;;
        p) PORT="$OPTARG" ;;
        y) ASSUME_YES=true ;;
        h) usage ;;
        :) echo "Missing arg for -$OPTARG"; usage ;;
        *) usage ;;
    esac
done

if [ -z "$TARGET" ]; then
    echo "Error: target is required"
    usage
fi

if [ ! -d "$SRC_DIR" ]; then
    echo "Error: source directory not found: $SRC_DIR"
    exit 1
fi

# Ensure remote path starts with '/'
if [[ "$REMOTE_DIR" != /* ]]; then
    REMOTE_DIR="/$REMOTE_DIR"
fi

SSH_CMD=(ssh)
SCP_CMD=(scp -r)
if [ -n "$PORT" ]; then
    SSH_CMD+=( -p "$PORT" )
    SCP_CMD+=( -P "$PORT" )
fi

echo "Will push '$SRC_DIR' -> $TARGET:$REMOTE_DIR"

if [ "$ASSUME_YES" = false ]; then
    read -r -p "Delete remote '$REMOTE_DIR' on $TARGET and copy? [y/N] " resp
    case "$resp" in
        [Yy]|[Yy][Ee][Ss]) : ;; 
        *) echo "Aborted."; exit 0 ;;
    esac
fi

echo "Removing remote destination..."
"${SSH_CMD[@]}" "$TARGET" "rm -rf '$REMOTE_DIR' && mkdir -p '$(dirname "$REMOTE_DIR")'"

echo "Starting scp..."
"${SCP_CMD[@]}" "$SRC_DIR" "$TARGET:$REMOTE_DIR"

echo "Done."
