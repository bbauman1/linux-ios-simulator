#!/bin/bash
# Builds the modules that need UIKit, and the ones that join them to SwiftUI.
# usage: scripts/build-on-uikit.sh <build folder of uikit-bridge/scripts/build.sh>. They go into its lib folder.
set -euo pipefail
build=$(realpath "$1"); lib=$build/lib; cd "$(dirname "$0")/.."
work=$(mktemp -d); trap 'rm -r "$work"' EXIT
module() {  # name, extra flags
  local name=$1; shift
  # Classes that inherit from UIKit's need simrewrite, as in an app.
  local copy=$work/$name; mkdir -p "$copy"
  "$build/simrewrite" --selectors "$build/selectors.json" --module "$name" --output "$copy" "$PWD"/Sources/"$name"/*.swift
  local files=(); for f in "$PWD"/Sources/"$name"/*.swift; do if [ -f "$copy$f" ]; then files+=("$copy$f"); else files+=("$f"); fi; done
  swiftc -O -whole-module-optimization -parse-as-library -swift-version 5 -suppress-warnings -emit-library -emit-module -module-name "$name" -module-link-name "$name" \
    -emit-module-path "$lib/$name.swiftmodule" -o "$lib/lib$name.so" -I "$lib" -L "$lib" -plugin-path "$lib/plugins" -Xlinker -rpath -Xlinker '$ORIGIN' \
    -enable-experimental-feature SymbolLinkageMarkers -Xfrontend -disable-cross-import-overlays "$@" "${files[@]}"
}
module MediaPlayer & a=$!
module AuthenticationServices; [ ! -f "$lib/libSwiftUI.so" ] || module _AuthenticationServices_SwiftUI
wait $a
