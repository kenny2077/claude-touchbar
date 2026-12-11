#!/bin/sh
# Sprite sheets for the website: tools/sprites.sh <out-dir>  (needs cwebp)
set -e
cd "$(dirname "$0")/.."
mkdir -p build "$1"
srcs=$(ls Sources/*.swift | grep -v '/main.swift$')
swiftc -O -o build/sprites $srcs tools/sprites/main.swift -framework Cocoa 2>&1 | grep -E 'error' && exit 1
rm -f "$1"/*.webp "$1"/*.webp.json "$1"/hi/*.webp "$1"/hi/*.webp.json "$1"/worlds/*.webp "$1"/worlds/*.webp.json
build/sprites "$1"
for f in "$1"/*.png "$1"/hi/*.png "$1"/worlds/*.png; do cwebp -quiet -lossless -z 9 "$f" -o "${f%.png}.webp" && rm "$f"; done
