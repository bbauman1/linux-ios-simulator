#!/bin/bash
# Runs the tests of the modules that need UIKit. usage: scripts/test-on-uikit.sh <build folder of uikit-bridge/scripts/build.sh>
set -euo pipefail
build=$(realpath "$1"); lib=$build/lib; cd "$(dirname "$0")/.."; work=$(mktemp -d); trap 'rm -r "$work"' EXIT
gnustep=${GNUSTEP:-/opt/openswift/gnustep}; file=$PWD/Tests/OnUIKit/SignInAndMediaTests.swift
"$build/simrewrite" --selectors "$build/selectors.json" --module Tests --output "$work" "$file"; [ ! -f "$work$file" ] || file=$work$file
swiftc -swift-version 5 -parse-as-library -suppress-warnings -enable-experimental-feature SymbolLinkageMarkers -module-name Tests -I "$lib" -L "$lib" -Xlinker -rpath -Xlinker "$lib" \
  -Xlinker -rpath-link -Xlinker "$gnustep/lib" -Xlinker -rpath -Xlinker "$gnustep/lib" Tests/Support/Check.swift "$file" -o "$work/test"
export HOME=$work; "$work/test"; SIM_APPLE_ID=001.test SIM_MUSIC=authorized "$work/test"
