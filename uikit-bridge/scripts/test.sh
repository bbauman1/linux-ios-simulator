#!/bin/bash
# Builds and runs the programs in Tests/. usage: scripts/test.sh <build folder of scripts/build.sh>
set -euo pipefail
build=$(realpath "$1"); lib=$build/lib; here=$(cd "$(dirname "$0")/.." && pwd)
gnustep=${GNUSTEP:-/opt/openswift/gnustep}; rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}
export PATH=${SWIFT_USR:-/opt/swift/usr}/bin:$PATH LD_LIBRARY_PATH=$lib:$gnustep/lib:$rendering/lib:$symbols/lib
export build lib here
one() {
  work=$(mktemp -d); t=$1
  trap 'rm -rf "$work" 2>/dev/null || { sleep 2; rm -rf "$work"; }' EXIT  # a browser can take a moment to stop writing
  "$build/simrewrite" --selectors "$build/selectors.json" --module Test --output "$work" "$t"
  mode=5; case $(basename "$t") in swift6.swift|any-thread.swift) mode=6;; esac
  swiftc -parse-as-library -swift-version $mode -suppress-warnings -enable-experimental-feature SymbolLinkageMarkers -Xfrontend -enable-cross-import-overlays \
    -I "$lib" -L "$lib" -Xlinker -rpath-link -Xlinker "$LD_LIBRARY_PATH" "$work$t" -o "$work/test"
  HOME=$work CFFIXED_USER_HOME=$work timeout 60 "$work/test" || { code=$?; echo "FAILED $(basename "$t"), exit $code"; exit 1; }
}
export -f one
# Three at a time; all of them run, also after a failure
printf '%s\n' "$here"/Tests/*.swift | xargs -P "${JOBS:-3}" -I{} bash -euo pipefail -c 'one "{}"'
