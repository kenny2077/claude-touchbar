#!/bin/sh
# Compiles every source except the app entry point together with tests/*.swift and runs the checks.
set -e
cd "$(dirname "$0")/.."
mkdir -p build
srcs=$(ls Sources/*.swift | grep -v '/main.swift$')
swiftc -O -o build/tests $srcs tests/*.swift -framework Cocoa 2>&1 | grep -E 'error' && exit 1
build/tests
