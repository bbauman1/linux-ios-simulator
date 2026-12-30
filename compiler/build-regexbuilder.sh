#!/usr/bin/env bash
# Builds Swift's RegexBuilder with our compiler.
# usage: build-regexbuilder.sh <swift-experimental-string-processing> <swiftc> <folder of the compiler's Linux modules> <folder with libobjc2>
# Without that last one the linker takes GCC's libobjc when it is installed, and every app that uses RegexBuilder stops at the start.
set -euo pipefail
from=$1/Sources/RegexBuilder swiftc=$2 out=$3 objc=$4
versions=(); for v in '5.7:macOS 13.0' '5.8:macOS 13.3' '5.9:macOS 14.0' '5.10:macOS 14.4' '6.0:macOS 15.0' '6.1:macOS 15.4' '6.2:macOS 26.0'; do
  versions+=(-Xfrontend -define-availability -Xfrontend "SwiftStdlib $v"); done
mkdir -p "$out/RegexBuilder.swiftmodule"
"$swiftc" -Xfrontend -enable-objc-interop -O -wmo -parse-as-library -swift-version 5 -suppress-warnings -emit-library -L "$objc" -emit-module -enable-library-evolution "${versions[@]}" \
  -module-name RegexBuilder -module-link-name swiftRegexBuilder -emit-module-path "$out/RegexBuilder.swiftmodule/x86_64-unknown-linux-gnu.swiftmodule" -o "$out/libswiftRegexBuilder.so" "$from"/*.swift
