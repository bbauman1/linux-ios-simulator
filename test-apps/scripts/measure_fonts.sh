#!/bin/bash
# Writes reference-data/system-font-widths.json using both reference simulators, which must be booted.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios18.0-simulator scripts/measure_fonts.swift -o build/measure_fonts
{
  echo "["
  xcrun simctl spawn "SimRef iPhone 17 iOS 27.2" "$PWD/build/measure_fonts" 27.2
  echo ","
  xcrun simctl spawn "SimRef iPhone 16 iOS 18.0" "$PWD/build/measure_fonts" 18.0
  echo "]"
} > reference-data/system-font-widths.json
