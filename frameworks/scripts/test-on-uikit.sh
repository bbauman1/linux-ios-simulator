#!/bin/bash
# Runs the tests of the modules that need UIKit. usage: scripts/test-on-uikit.sh <build folder of uikit-bridge/scripts/build.sh>
set -euo pipefail
build=$(realpath "$1"); lib=$build/lib; cd "$(dirname "$0")/.."; work=$(mktemp -d); trap 'rm -r "$work"' EXIT
gnustep=${GNUSTEP:-/opt/openswift/gnustep}
compile() {  # test name
  local file=$PWD/Tests/OnUIKit/$1.swift
  mkdir "$work/$1"; "$build/simrewrite" --selectors "$build/selectors.json" --module Tests --output "$work/$1" "$file"; [ ! -f "$work/$1$file" ] || file=$work/$1$file
  swiftc -swift-version 5 -parse-as-library -suppress-warnings -enable-experimental-feature SymbolLinkageMarkers -module-name Tests -I "$lib" -L "$lib" -Xlinker -rpath -Xlinker "$lib" \
    -Xlinker -rpath-link -Xlinker "$gnustep/lib" -Xlinker -rpath -Xlinker "$gnustep/lib" Tests/Support/Check.swift "$file" -o "$work/$1/test"
}
compile SignInAndMediaTests & a=$!
compile SpriteKitTests & b=$!
wait $a; wait $b
export HOME=$work; "$work/SignInAndMediaTests/test"; SIM_APPLE_ID=001.test SIM_MUSIC=authorized "$work/SignInAndMediaTests/test"
python3 Tests/OnUIKit/make-scene.py "$work/SpriteKitTests/Small.sks"; "$work/SpriteKitTests/test"
