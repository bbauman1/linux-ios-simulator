#!/usr/bin/env bash
# Adds SwiftUI, Combine and CoreTransferable to an overlay that has UIKit (build-uikit.sh), and joins SwiftUI to UIKit.
# usage: SWIFTC=path UIKIT_LIB=dir-with-libUIKit RENDERING=dir SYMBOLS=dir overlay/build-swiftui.sh OVERLAY_DIR
#   RENDERING and SYMBOLS have the renderer's and the icon library's include/ and lib/
# `import SwiftUI` then also brings UIKit, as on iOS, and every SwiftUI app runs on UIKit's UIApplication.
# @Entry and #Preview need the plugin that package.sh builds, because plugins run inside the compiler, on stock Swift's libraries.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); root=$(realpath "$here/../.."); out=$(realpath "$1"); inc=$out/include; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mapfile -t F < "$out/flags"
build() { # module folder flags...
  local m=$1 dir=$2; shift 2
  "$SWIFTC" "${F[@]}" ${OPT:--O} -wmo -num-threads "${JOBS:-4}" -swift-version 5 -suppress-warnings -parse-as-library -emit-library -emit-module -module-name "$m" -module-link-name "swift$m" \
    -emit-module-path "$inc/$m.swiftmodule" -o "$out/lib/libswift$m.so" -L "$UIKIT_LIB" "$@" $(find "$dir" -name '*.swift' | sort)
}
# The sources for stock Swift take some of Foundation from other modules. Our Foundation has all of it.
copy() {
  cp -r "$1" "$tmp/$(basename "$1")"
  find "$tmp/$(basename "$1")" -name '*.swift' -exec sed -i -E 's/^import (FoundationAdditions|FoundationNetworking)$//; s/canImport\((FoundationAdditions|FoundationNetworking)\)/true/' {} +
}
copy "$root/frameworks/Sources/CoreTransferable"; copy "$root/swiftui/Sources/SwiftUI"
# UIKit's clock is the one that a played flow can stop.
sed -i -E 's/^(@_disfavoredOverload )?public func CACurrentMediaTime.*/@_exported import func QuartzCore.CACurrentMediaTime/' "$tmp/SwiftUI/Data/Curves.swift"
grep -q QuartzCore "$tmp/SwiftUI/Data/Curves.swift"
jobs=(); [ -e "$inc/Combine.swiftmodule" ] || { build Combine "$root/swiftui/Sources/Combine" & jobs+=($!); }
build DeveloperToolsSupport "$root/swiftui/Sources/DeveloperToolsSupport" & jobs+=($!)
build CoreTransferable "$tmp/CoreTransferable" & jobs+=($!)
for j in "${jobs[@]}"; do wait "$j"; done
rm -rf "$inc/SwiftUI.swiftcrossimport"
build SwiftUI "$tmp/SwiftUI" -lUIKit

host=$tmp/host; mkdir "$host"; cp "$root"/uikit-bridge/Sources/SwiftUIHosting/*.swift "$here"/SwiftUI/*.swift "$host/"
for f in Drawing TextEngine; do
  sed 's/^import Sim/@_implementationOnly import Sim/' "$root/swiftui/Sources/SimRenderHost/$f.swift" > "$host/$f.swift"
done
build _SwiftUI_UIKit "$host" -D SIM_OBJC_RUNTIME -Xfrontend -disable-cross-import-overlays -enable-experimental-feature SymbolLinkageMarkers \
  -Xcc -fmodule-map-file="$RENDERING/include/module.modulemap" -Xcc -fmodule-map-file="$SYMBOLS/include/module.modulemap" \
  -L "$RENDERING/lib" -L "$SYMBOLS/lib" -lsimrender -lsimsymbols -lUIKit
# SwiftUI brings Foundation, so a file that imports only SwiftUI gets the joined module as well.
mkdir "$inc/SwiftUI.swiftcrossimport"
for m in UIKit Foundation; do printf 'version: 1\nmodules:\n- name: _SwiftUI_UIKit\n' > "$inc/SwiftUI.swiftcrossimport/$m.swiftoverlay"; done

# Charts in space. What `import UIKit` brings along may have built simd already.
need=(Spatial); [ -e "$inc/simd.swiftmodule" ] || need+=(simd)
"$here/build-frameworks.py" "$out" "${need[@]}"
build Charts "$root/frameworks/Sources/Charts" -lUIKit
# @FetchRequest and the rest of what a file gets that imports both. Needs build-coredata.sh to have run.
if [ -e "$inc/CoreData.swiftmodule" ]; then
  for m in _CoreData_Combine _CoreData_SwiftUI; do copy "$root/frameworks/Sources/$m"; build $m "$tmp/$m" -Xfrontend -disable-cross-import-overlays -lUIKit; done
  rm -rf "$inc/CoreData.swiftcrossimport"; cp -r "$root/frameworks/modules/CoreData.swiftcrossimport" "$inc/"
fi
