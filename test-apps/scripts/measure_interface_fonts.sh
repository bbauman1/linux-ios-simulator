#!/bin/bash
# Writes reference-data/system-font-widths-interface.json using the iOS 18.0 reference simulator, which must be booted.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios18.0-simulator scripts/measure_interface_fonts.swift -o build/measure_interface_fonts
xcrun simctl spawn "SimRef iPhone 16 iOS 18.0" "$PWD/build/measure_interface_fonts" 18.0 "$PWD/reference-data/interface-strings.txt" \
  > reference-data/system-font-widths-interface.json
