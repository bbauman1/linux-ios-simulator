#!/bin/bash
# Builds and runs the programs in Tests/. usage: scripts/test.sh <build folder of scripts/build.sh>
set -euo pipefail
build=$(realpath "$1"); lib=$build/lib; here=$(cd "$(dirname "$0")/.." && pwd)
gnustep=${GNUSTEP:-/opt/openswift/gnustep}; rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}
export PATH=${SWIFT_USR:-/opt/swift/usr}/bin:$PATH LD_LIBRARY_PATH=$lib:$gnustep/lib:$rendering/lib:$symbols/lib
work=$(mktemp -d); trap 'rm -r "$work"' EXIT
for t in "$here"/Tests/*.swift; do
  "$build/simrewrite" --selectors "$build/selectors.json" --module Test --output "$work" "$t"
  swiftc -parse-as-library -swift-version 5 -suppress-warnings -enable-experimental-feature SymbolLinkageMarkers -Xfrontend -enable-cross-import-overlays \
    -I "$lib" -L "$lib" -Xlinker -rpath-link -Xlinker "$LD_LIBRARY_PATH" "$work$t" -o "$work/test"
  HOME=$work CFFIXED_USER_HOME=$work timeout 60 "$work/test" || { code=$?; echo "FAILED $(basename "$t"), exit $code"; exit 1; }
done
