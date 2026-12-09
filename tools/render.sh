#!/bin/sh
# Offline contact sheet of every mood: tools/render.sh <out.png> <t1,t2,...> [width]
set -e
cd "$(dirname "$0")/.."
mkdir -p build
srcs=$(ls Sources/*.swift | grep -v '/main.swift$')
swiftc -O -o build/render $srcs tools/render/main.swift -framework Cocoa 2>&1 | grep -E 'error' && exit 1
build/render "$@"
