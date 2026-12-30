#!/bin/bash
# Builds the modules that join one of these to SwiftUI, and those that need Combine, which comes with it.
# Swift imports the ones with an underscore by itself in files that import both sides.
# usage: scripts/build-overlays.sh <output of build.sh> <output of swiftui/scripts/build-module.sh>
# They go next to the modules of build.sh. Run it again when either side was built again.
set -euo pipefail
lib=$(realpath "$1"); ui=$(realpath "$2"); cd "$(dirname "$0")/.."
for name in _CoreData_Combine _CoreData_SwiftUI _SwiftData_SwiftUI _AppIntents_SwiftUI MusicKit _MusicKit_SwiftUI _StoreKit_SwiftUI _PhotosUI_SwiftUI; do
swiftc -O -whole-module-optimization -parse-as-library -swift-version 5 -suppress-warnings -emit-library -emit-module -module-name $name -module-link-name $name \
  -emit-module-path "$lib/$name.swiftmodule" -o "$lib/lib$name.so" -I "$lib" -I "$ui" -L "$lib" -L "$ui" -plugin-path "$lib/plugins" \
  -Xfrontend -disable-cross-import-overlays -Xlinker -rpath -Xlinker '$ORIGIN' -Xlinker -rpath -Xlinker "$ui" Sources/$name/*.swift
done
