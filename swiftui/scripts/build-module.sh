#!/bin/bash
# Builds SwiftUI, Combine and DeveloperToolsSupport as shared libraries with modules, for tools that call swiftc directly.
# usage: scripts/build-module.sh <output folder>
# `import SwiftUI` then links by itself, given -I <output> -L <output>. `@Entry` and `#Preview` need -plugin-path <output>/plugins. With SIMRENDER_DIR and
# SIMSYMBOLS_DIR set it also builds libSimRenderHost.so: run an app with SWIFTUI_HOST=<that file> to
# draw. The settings are listed in Sources/SimRenderHost/FlowRunner.swift.
# With SIMFRAMEWORKS_DIR set to the output of frameworks/scripts/build.sh, SwiftUI uses the Core Graphics types from
# there. Whoever imports it then needs that folder in its search paths too.
set -euo pipefail
mkdir -p "$1"; out=$(realpath "$1"); cd "$(dirname "$0")/../Sources"
module() {  # name, extra flags
  local name=$1; shift
  swiftc ${SWIFT_OPT:--O} -whole-module-optimization -swift-version 5 -parse-as-library -emit-library -emit-module -module-name "$name" -module-link-name "$name" \
    -emit-module-path "$out/$name.swiftmodule" -o "$out/lib$name.so" -I "$out" -L "$out" -Xlinker -rpath -Xlinker '$ORIGIN' "$@" \
    $(find "$name" -name '*.swift') -suppress-warnings
}
# The macros run inside the compiler, which has swift-syntax loaded already.
host=$(dirname "$(command -v swiftc)")/../lib/swift/host; mkdir -p "$out/plugins"
swiftc -O -whole-module-optimization -parse-as-library -swift-version 5 -module-name SwiftUIMacros -emit-library -o "$out/plugins/libSwiftUIMacros.so" \
  -I "$host" -L "$host" -lSwiftSyntax -lSwiftSyntaxMacros -lSwiftSyntaxBuilder -lSwiftDiagnostics -no-toolchain-stdlib-rpath -Xlinker --as-needed \
  -disable-implicit-concurrency-module-import -Xfrontend -disable-implicit-string-processing-module-import SwiftUIMacros/*.swift
frameworks=(); [ -z "${SIMFRAMEWORKS_DIR:-}" ] || frameworks=(-I "$SIMFRAMEWORKS_DIR" -L "$SIMFRAMEWORKS_DIR" -Xlinker -rpath -Xlinker "$SIMFRAMEWORKS_DIR")
module Combine & a=$!
module DeveloperToolsSupport & b=$!
wait $a; wait $b
# Only names, so it has no library
swiftc -emit-module -module-name _CombineNames -emit-module-path "$out/_CombineNames.swiftmodule" -swift-version 5 -parse-as-library -I "$out" _CombineNames/*.swift
# Still optimized as a whole, but the machine code is made on all cores, which takes less than half the time. That needs an object file for each source.
objects=$(mktemp -d); trap 'rm -r "$objects"' EXIT
find SwiftUI -name '*.swift' | awk -v folder="$objects" 'BEGIN { printf "{\"\": {}" } { printf ", \"%s\": {\"object\": \"%s/%d.o\"}", $0, folder, NR } END { print "}" }' > "$objects/map.json"
# Apps ask canImport(SwiftUI, _version: 8.0.85) before they use what came after iOS 27.0. Without a version every such question has the answer yes.
module SwiftUI -user-module-version 8.0.0 -num-threads "$(nproc)" -output-file-map "$objects/map.json" "${frameworks[@]}"
if [ "${SIMRENDER_DIR:-}" ] && [ "${SIMSYMBOLS_DIR:-}" ]; then
  clang -c -fPIC HostAutostart/autostart.c -I HostAutostart/include -o "$out/autostart.o"
  clang -c -O2 -fPIC SimLink/simlink.c -o "$out/simlink.o"
  module SimRenderHost "$out/autostart.o" "$out/simlink.o" "${frameworks[@]}" -I SimLink -I SimStatusBar -I "$SIMRENDER_DIR/include" -I "$SIMSYMBOLS_DIR/include" -L "$SIMRENDER_DIR/lib" -L "$SIMSYMBOLS_DIR/lib" -lsimrender -lsimsymbols \
    -Xlinker -rpath -Xlinker "$SIMRENDER_DIR/lib" -Xlinker -rpath -Xlinker "$SIMSYMBOLS_DIR/lib"
  rm "$out/autostart.o" "$out/simlink.o"
fi
