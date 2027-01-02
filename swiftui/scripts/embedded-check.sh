#!/bin/bash
# usage: scripts/embedded-check.sh <folder from build-module.sh> <picture.png>, with SIMRENDER_DIR set, and
# SIMFRAMEWORKS_DIR if the modules were built with it.
set -euo pipefail
lib=$(realpath "$1"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
folders=("$lib" "$SIMRENDER_DIR/lib"); [ -z "${SIMFRAMEWORKS_DIR:-}" ] || folders+=("$SIMFRAMEWORKS_DIR")
search=(); for folder in "${folders[@]}"; do search+=(-I "$folder" -L "$folder" -Xlinker -rpath -Xlinker "$folder"); done
swiftc -swift-version 5 -parse-as-library "${search[@]}" -I "$SIMRENDER_DIR/include" -lsimrender "$(dirname "$0")/embedded-check.swift" -o "$work/check"
"$work/check" "$2"
# In Swift 5, the compiler refuses the lines with a class of the main actor, whatever the macro does.
swiftc -swift-version 6 -parse-as-library "${search[@]}" -plugin-path "$lib/plugins" "$(dirname "$0")/macro-check.swift" -o "$work/macros"
"$work/macros"
swiftc -typecheck -swift-version 6 -default-isolation MainActor -warnings-as-errors -parse-as-library "${search[@]}" -plugin-path "$lib/plugins" "$(dirname "$0")/isolation-check.swift"
