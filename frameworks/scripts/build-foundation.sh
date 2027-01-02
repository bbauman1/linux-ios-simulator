#!/bin/bash
# Builds Swift's own libFoundationEssentials.so again with two changes. Locale.current follows the device's settings and is US English
# without any, where Linux Foundation always has en_001. And comparing texts without regard to case, accents or width works for letters outside
# ASCII, where Linux Foundation stops the program. An app must find this copy before the one of the toolchain (LD_LIBRARY_PATH).
# And the #Predicate macro, which since Swift 6.4 accepts localizedStandardContains and two others only in Apple's Foundation. The compiler must
# find this copy, in plugins/, before its own (-plugin-path). FoundationAdditions has the functions themselves.
# usage: scripts/build-foundation.sh <output folder> [folder to build in]
# It has to match the compiler exactly, because Foundation has no stable binary interface. So the tag is the compiler's version.
set -euo pipefail
version=6.4.4; commit=3b2296d9ed86ccc4e653fe8190de568d75c94b47
mkdir -p "$1"; out=$(realpath "$1"); here=$(cd "$(dirname "$0")/.." && pwd)
work=${2:-$(mktemp -d)}; [ -n "${2:-}" ] || trap 'rm -rf "$work"' EXIT
mkdir -p "$work"; work=$(realpath "$work")
usr=$(dirname "$(dirname "$(realpath "$(command -v swiftc)")")")
"$usr/bin/swiftc" --version 2>&1 | grep -q "Swift version $version " || { echo "This needs Swift $version" >&2; exit 1; }

rm -rf "$work/src"
git -c advice.detachedHead=false clone -q --depth 1 -b "swift-$version-RELEASE" https://github.com/swiftlang/swift-foundation "$work/src"
[ "$(git -C "$work/src" rev-parse HEAD)" = $commit ] || { echo "The swift-foundation tag has moved" >&2; exit 1; }
git -C "$work/src" apply "$here"/patches/swift-foundation-*.patch
# CMake asks for ICU, a large download that only FoundationInternationalization needs.
mkdir -p "$work/icu"; printf 'add_library(_FoundationICU INTERFACE)\nset_property(GLOBAL APPEND PROPERTY SWIFT_FOUNDATION_EXPORTS _FoundationICU)\n' > "$work/icu/CMakeLists.txt"
cmake --fresh -G Ninja -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=YES -D_SwiftFoundationICU_SourceDIR="$work/icu" \
  -DSwiftFoundation_MACRO="$usr/lib/swift/host/plugins" -DCMAKE_Swift_COMPILER="$usr/bin/swiftc" -DCMAKE_C_COMPILER="$usr/bin/clang" -DCMAKE_CXX_COMPILER="$usr/bin/clang++"
ninja -C "$work/build" FoundationEssentials

new=$work/build/lib/libFoundationEssentials.so old=$usr/lib/swift/linux/libFoundationEssentials.so
symbols() { nm -D --defined-only "$1" | awk '{print $3}' | sort; }
cmp <(symbols "$new") <(symbols "$old") || { echo "The new library does not export the same symbols as the toolchain's" >&2; exit 1; }
strip --strip-unneeded -o "$out/libFoundationEssentials.so" "$new"

# The compiler has swift-syntax loaded already, so the macros name no folder.
host=$usr/lib/swift/host; mkdir -p "$out/plugins"
swiftc -O -swift-version 5 -suppress-warnings -parse-as-library -module-name FoundationMacros -D FOUNDATION_MACROS_LIBRARY -emit-library -o "$out/plugins/libFoundationMacros.so" \
  -enable-experimental-feature AccessLevelOnImport -enable-upcoming-feature InferSendableFromCaptures -enable-upcoming-feature MemberImportVisibility \
  -I "$host" -L "$host" -lSwiftSyntax -lSwiftSyntaxMacros -lSwiftSyntaxBuilder -lSwiftDiagnostics -lSwiftIfConfig -no-toolchain-stdlib-rpath -Xlinker --as-needed \
  -disable-implicit-concurrency-module-import -Xfrontend -disable-implicit-string-processing-module-import "$work/src/Sources/FoundationMacros"/*.swift
