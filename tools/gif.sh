#!/bin/sh
# Animated GIFs of the stage: tools/gif.sh <out.gif> story | clips <mood,mood,...> [secs] [width]
set -e
cd "$(dirname "$0")/.."
mkdir -p build
srcs=$(ls Sources/*.swift | grep -v '/main.swift$')
swiftc -O -o build/gif $srcs tools/gif/main.swift -framework Cocoa 2>&1 | grep -E 'error' && exit 1
build/gif "$@"
