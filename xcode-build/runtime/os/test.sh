#!/bin/sh
# Builds the modules and checks them.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$here/build.sh" "$out"
${SWIFTC:-swiftc} -swift-version 5 -I "$out" -L "$out" -Xlinker -rpath -Xlinker "$out" "$here/Tests/main.swift" -o "$out/check"
"$out/check"
if "$out/check" --misuse > "$out/misuse" 2>&1; then echo "locking twice was not caught"; exit 1; fi
grep -q "locked twice" "$out/misuse"
SIMULATOR_LOG=error "$out/check" > "$out/quiet" 2>&1 && { echo "SIMULATOR_LOG has no effect"; exit 1; }
echo "all checks passed"
