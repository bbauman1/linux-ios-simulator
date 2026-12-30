#!/bin/bash
# Builds the modules that join one of these to SwiftUI, and those that need Combine, which comes with it.
# Swift imports the ones with an underscore by itself in files that import both sides.
# usage: scripts/build-overlays.sh <output of build.sh> <output of swiftui/scripts/build-module.sh>
# They go next to the modules of build.sh. Run it again when either side was built again.
set -euo pipefail
lib=$(realpath "$1"); ui=$(realpath "$2"); cd "$(dirname "$0")/.."
# MapKit's views are UIKit's, so it needs the UIKit module and its source rewriter, which uikit-bridge/scripts/build.sh puts beside the modules.
source scripts/side-by-side.sh
map=()
if [ -f "$lib/UIKit.swiftmodule" ]; then
  rewriter=$lib/simrewrite; [ -x "$rewriter" ] || rewriter=$lib/../simrewrite
  selectors=$lib/selectors.json; [ -f "$selectors" ] || selectors=$lib/../selectors.json
  new=$(mktemp -d); trap 'rm -rf "$new"' EXIT
  mapkit() {
    "$rewriter" --selectors "$selectors" --module MapKit --output "$new" Sources/MapKit/*.swift
    local files=() file; for file in Sources/MapKit/*.swift; do [ -f "$new/$file" ] && files+=("$new/$file") || files+=("$file"); done
    local flags=(${SWIFT_OPT:--O} -whole-module-optimization -parse-as-library -swift-version 5 -suppress-warnings -module-name MapKit -module-link-name MapKit -I "$lib" -L "$lib" -Xfrontend -disable-cross-import-overlays -enable-experimental-feature SymbolLinkageMarkers) seen pid
    mapfile -t seen < <(scripts/mapkit-interface.sh "$new/seen" "${files[@]}")
    swiftc "${flags[@]}" -emit-module -emit-module-path "$lib/MapKit.swiftmodule" "${seen[@]}" & pid=$!
    swiftc "${flags[@]}" -emit-library -o "$lib/libMapKit.so" \
      -Xlinker -rpath -Xlinker '$ORIGIN' -Xlinker -rpath-link -Xlinker "${GNUSTEP:-/opt/openswift/gnustep}/lib" "${files[@]}"
    wait $pid
  }
  start MapKit mapkit
  map=(_MapKit_SwiftUI)
fi
overlay() {
  local name=$1
  swiftc ${SWIFT_OPT:--O} -whole-module-optimization -parse-as-library -swift-version 5 -suppress-warnings -emit-library -emit-module -module-name $name -module-link-name $name \
    -emit-module-path "$lib/$name.swiftmodule" -o "$lib/lib$name.so" -I "$lib" -I "$ui" -L "$lib" -L "$ui" -plugin-path "$lib/plugins" \
    -Xfrontend -disable-cross-import-overlays -Xlinker -rpath -Xlinker '$ORIGIN' -Xlinker -rpath -Xlinker "$ui" Sources/$name/*.swift
}
for name in _CoreData_Combine _CoreData_SwiftUI _SwiftData_SwiftUI _AppIntents_SwiftUI MusicKit _MusicKit_SwiftUI _StoreKit_SwiftUI _PhotosUI_SwiftUI _WidgetKit_SwiftUI _Translation_SwiftUI Charts "${map[@]}"; do start $name overlay $name; done
finish_all
