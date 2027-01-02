#!/bin/bash
# Builds the modules listed in scripts/services.txt: frameworks for sensors, services and other devices, which report here that those
# are not available. build-on-uikit.sh runs it at its end.
# usage: scripts/build-services.sh <build folder of uikit-bridge/scripts/build.sh>. ONLY="CoreNFC HomeKit" builds some of them again.
# The modules in one line of the list don't need each other, so they build at the same time.
set -euo pipefail
export build=$(realpath "$1"); export lib=$build/lib; cd "$(dirname "$0")/.."
export work=$(mktemp -d); trap 'rm -r "$work"' EXIT
module() {
  local name=$1 dir=$PWD/Sources/$1 files=() f opt=-Onone
  # The ones that do real work are worth the longer build
  case $name in PencilKit|CoreMIDI|CreateML|TabularData|ModelIO|RealityKit) opt=-O;; esac
  # Classes that inherit from UIKit's need simrewrite, as an app's do. It writes only the files that it changes.
  if grep -qE ': (UI|SCN|SK)[A-Z]\w+( |,)|#selector|@objc' "$dir"/*.swift; then mkdir -p "$work/$name"; "$build/simrewrite" --selectors "$build/selectors.json" --module "$name" --output "$work/$name" "$dir"/*.swift; fi
  for f in "$dir"/*.swift; do [ ! -f "$work/$name$f" ] || f=$work/$name$f; files+=("$f"); done
  swiftc ${SERVICES_OPT:-$opt} -wmo -parse-as-library -swift-version 5 -suppress-warnings -emit-library -emit-module -module-name "$name" -module-link-name "$name" \
    -emit-module-path "$lib/$name.swiftmodule" -o "$lib/lib$name.so" -I "$lib" -L "$lib" -plugin-path "$lib/plugins" -Xlinker -rpath -Xlinker '$ORIGIN' \
    -Xlinker -rpath-link -Xlinker "${GNUSTEP:-/opt/openswift/gnustep}/lib" -enable-experimental-feature SymbolLinkageMarkers \
    -Xfrontend -disable-cross-import-overlays "${files[@]}" || { echo "build-services: $name failed" >&2; return 1; }
}
export -f module
while read -r line; do
  names=(); for name in $line; do [ -n "${ONLY:-}" ] && [[ " $ONLY " != *" $name "* ]] || names+=("$name"); done
  [ ${#names[@]} -eq 0 ] || printf '%s\n' "${names[@]}" | xargs -P "$(nproc)" -I{} bash -c 'module {}'
done < <(grep -v '^#' scripts/services.txt)
