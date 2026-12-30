#!/bin/bash
# Builds the module that joins SwiftUI and UIKit: UIHostingController, UIViewRepresentable and so on. Also adds SwiftUI and
# Combine to the build folder. A file that imports both SwiftUI and UIKit gets it by itself.
# usage: scripts/build-hosting.sh <build folder of scripts/build.sh>
# Needs what build.sh needs, and a SwiftUI build made with swiftui/scripts/build-module.sh (SWIFTUI). That one must have been built
# with SIMFRAMEWORKS_DIR set to the same frameworks: another CoreGraphics gives crashes, not errors.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd); root=$(dirname "$here"); build=$(realpath "$1"); lib=$build/lib
swift=${SWIFT_USR:-/opt/swift/usr}; gnustep=${GNUSTEP:-/opt/openswift/gnustep}
rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}; swiftui=${SWIFTUI:-/mnt/project-files/swiftui/lib}
export PATH=$swift/bin:$PATH

for f in {SwiftUI,Combine,_CombineNames,DeveloperToolsSupport}.swiftmodule lib{SwiftUI,Combine,DeveloperToolsSupport}.so; do cmp -s "$swiftui/$f" "$lib/$f" || cp "$swiftui/$f" "$lib/"; done
if [ -d "$swiftui/plugins" ]; then mkdir -p "$lib/plugins"; cp -u "$swiftui"/plugins/* "$lib/plugins/"; fi
host=$build/hosting; rm -rf "$host"; mkdir -p "$host" "$lib/SwiftUI.swiftcrossimport"
printf 'version: 1\nmodules:\n- name: _SwiftUI_UIKit\n' > "$lib/SwiftUI.swiftcrossimport/UIKit.swiftoverlay"
cp "$here"/Sources/SwiftUIHosting/*.swift "$host/"
# SwiftUI's own drawing code, which can also draw into a view
for f in Drawing TextEngine; do
  sed 's/^import Sim/@_implementationOnly import Sim/; s/private func draw(_ node: RenderNode, _ context: OpaquePointer) {/func draw(_ node: RenderNode, _ context: OpaquePointer) {/' "$root/swiftui/Sources/SimRenderHost/$f.swift" > "$host/$f.swift"
done
"$build/simrewrite" --selectors "$build/selectors.json" --module _SwiftUI_UIKit --output "$host/rewritten" "$host"/{Host,Representable}*.swift
mapfile -t sources < <(find "$host/rewritten" -name '*.swift'; for f in "$host"/*.swift; do [ -f "$host/rewritten$f" ] || echo "$f"; done)
swiftc ${UIKIT_OPT:-${SWIFT_OPT:--O}} -wmo -parse-as-library -swift-version 5 -suppress-warnings -emit-library -emit-module -module-name _SwiftUI_UIKit -module-link-name _SwiftUI_UIKit \
  -emit-module-path "$lib/_SwiftUI_UIKit.swiftmodule" -o "$lib/lib_SwiftUI_UIKit.so" -I "$lib" -L "$lib" -Xlinker -rpath -Xlinker '$ORIGIN' \
  -Xfrontend -disable-cross-import-overlays -enable-experimental-feature SymbolLinkageMarkers \
  -Xcc -fmodule-map-file="$rendering/include/module.modulemap" -Xcc -fmodule-map-file="$symbols/include/module.modulemap" \
  -L "$rendering/lib" -L "$symbols/lib" -lsimrender -lsimsymbols -Xlinker -rpath-link -Xlinker "$gnustep/lib" "${sources[@]}"
# The same for SwiftData and the others that frameworks/ joins to SwiftUI
PATH=$swift/bin:$PATH "$root/frameworks/scripts/build-overlays.sh" "$lib" "$lib"
