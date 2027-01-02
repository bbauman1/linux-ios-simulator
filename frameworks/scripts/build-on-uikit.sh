#!/bin/bash
# Builds the modules that need UIKit, and the ones that join them to SwiftUI. uikit-bridge/scripts/build.sh runs it at its end.
# usage: scripts/build-on-uikit.sh <build folder of uikit-bridge/scripts/build.sh>. They go into its lib folder.
# Runs after build-hosting.sh. ONLY="MediaPlayer" builds some of them again.
set -euo pipefail
build=$(realpath "$1"); lib=$build/lib; cd "$(dirname "$0")/.."
source scripts/side-by-side.sh
work=$(mktemp -d); trap 'rm -r "$work"' EXIT
module() { [ -n "${ONLY:-}" ] && [[ " $ONLY " != *" $1 "* ]] || start "$1" build "$@"; }
build() {  # name, extra flags
  local name=$1 dir=$PWD/Sources/$1 files=() f; shift
  # Classes that inherit from UIKit's need simrewrite, as an app's do. It writes only the files that it changes.
  mkdir -p "$work/$name"
  "$build/simrewrite" --selectors "$build/selectors.json" --module "$name" --output "$work/$name" "$dir"/*.swift
  for f in "$dir"/*.swift; do [ ! -f "$work/$name$f" ] || f=$work/$name$f; files+=("$f"); done
  swiftc ${UIKIT_OPT:-${SWIFT_OPT:--O}} -wmo -parse-as-library -swift-version 5 -suppress-warnings -emit-library -emit-module -module-name "$name" -module-link-name "$name" \
    -emit-module-path "$lib/$name.swiftmodule" -o "$lib/lib$name.so" -I "$lib" -L "$lib" -plugin-path "$lib/plugins" -Xlinker -rpath -Xlinker '$ORIGIN' \
    -Xlinker -rpath-link -Xlinker "${GNUSTEP:-/opt/openswift/gnustep}/lib" -enable-experimental-feature SymbolLinkageMarkers -enable-experimental-feature Lifetimes \
    -Xfrontend -disable-cross-import-overlays "$@" "${files[@]}"
}
# In order: a module comes after the ones that it imports, and waits for those only. A file that needs SwiftUI and UIKit together imports _SwiftUI_UIKit itself.
module XCTestAdditions
module WebKit
module SafariServices
module _StoreKit_UIKit
module _CloudKit_UIKit
module _Testing_UIKit
module QuickLookThumbnailing
module QuickLook
module MessageUI
module _Metal_UIKit
module MetalKit
module QuartzCore
module AVFoundation
module AVFAudio
module Speech
module AVKit
module Photos
module PhotosUI
module MediaPlayer
module GLKit  # SceneKit brings its math along
box2d=$(scripts/box2d.sh)
module SpriteKit -I "$box2d/CBox2D" -L "$box2d" -lCBox2D -Xlinker --exclude-libs=ALL
bullet=$(scripts/bullet.sh)
clang++ -std=c++17 -O2 -DNDEBUG -fPIC -fvisibility=hidden -w -I "$bullet/src/src" -c Sources/CBullet/bridge.cpp -o "$work/bridge.o"
clang++ -std=c++17 -O3 -ffast-math -fPIC -fvisibility=hidden -c Sources/CBullet/pictures.cpp -o "$work/pictures.o"
# Its shaders are built here too, by the clang beside swiftc, and become part of the library.
scene=$PWD/Sources/SceneKit/Shaders/Scene.metal; tools=$(dirname "$(command -v swiftc)")
CLANG=${CLANG:-$tools/clang} python3 ../objc-frameworks/metal/metalc "$scene" -o "$work/scene.metallib"
clang -O2 -fPIC -fvisibility=hidden -DSCN_SOURCE="\"$scene\"" -DSCN_LIBRARY="\"$work/scene.metallib\"" -c Sources/CBullet/shaders.c -o "$work/shaders.o"
module SceneKit -enforce-exclusivity=unchecked -I Sources/CBullet "$work/bridge.o" "$work/shaders.o" "$work/pictures.o" -L "$bullet" -lBullet -lstdc++ -Xlinker --exclude-libs=ALL
module GameplayKit
module AuthenticationServices
module LinkPresentation
module MultipeerConnectivity
module CallKit
module ContactsUI
module IntentsUI
module VisionKit
module PDFKit -Xcc -fmodule-map-file="$PWD/Sources/CPDF/module.modulemap"
if [ -f "$lib/libSwiftUI.so" ]; then
  module _AuthenticationServices_SwiftUI
  module _QuickLook_SwiftUI
  module _ContactsUI_SwiftUI
  module _AVKit_SwiftUI
  module TipKit
  module _SpriteKit_SwiftUI
  module _SceneKit_SwiftUI
  module _WebKit_SwiftUI
fi
finish_all
"$PWD/scripts/build-services.sh" "$build"
