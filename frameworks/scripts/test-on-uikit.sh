#!/bin/bash
# Runs the tests of the modules that need UIKit. usage: scripts/test-on-uikit.sh <build folder of uikit-bridge/scripts/build.sh> [name ...]
set -uo pipefail
build=$(realpath "$1"); shift; cd "$(dirname "$0")/.."; work=$(mktemp -d); trap 'rm -r "$work"' EXIT
export build work lib=$build/lib gnustep=${GNUSTEP:-/opt/openswift/gnustep}
sim=$(realpath "$build/../..")  # in tapsim setup's folder, everything that a program needs is next to it
if [ -d "$sim/render/lib" ]; then
  gnustep=${GNUSTEP:-$sim/gnustep}; export SIMSYMBOLS_DIR=$sim/symbols SWIFTUI_HOST=$sim/modules/swiftui/libSimRenderHost.so SIMRENDER_FONT_PATH=/usr/share/fonts:$sim/build/rendering/fonts
  export LD_LIBRARY_PATH=$sim/foundation:$sim/render/lib:$sim/symbols/lib:$gnustep/lib
fi
export TAPSIM_METALC=$PWD/../objc-frameworks/metal/metalc TAPSIM_CLANG=${TAPSIM_CLANG:-$(dirname "$(command -v swiftc)")/clang}   # for shaders that are built while a program runs
one() {
  local file=$PWD/Tests/OnUIKit/$1.swift dir=$work/$1; mkdir -p "$dir/home"
  "$build/simrewrite" --selectors "$build/selectors.json" --module Tests --output "$dir" "$file" || return 1
  [ ! -f "$dir$file" ] || file=$dir$file
  swiftc -swift-version 5 -parse-as-library -suppress-warnings -enable-experimental-feature SymbolLinkageMarkers -Xfrontend -enable-cross-import-overlays -module-name Tests -I "$lib" -L "$lib" -plugin-path "$lib/plugins" -Xlinker -rpath -Xlinker "$lib" \
    -Xlinker -rpath-link -Xlinker "$gnustep/lib" -Xlinker -rpath -Xlinker "$gnustep/lib" Tests/Support/{Check,Ear}.swift "$file" -o "$dir/test" || return 1
  [[ " SpriteKitTests GameSceneTests " != *" $1 "* ]] || python3 Tests/OnUIKit/make-scene.py "$dir/Small.sks" || return 1
  [ "$1" != SceneKitTests ] || python3 Tests/OnUIKit/make-3d-scene.py "$dir/Small.scn" || return 1
  [ "$1" != SceneKitParticleTests ] || python3 Tests/OnUIKit/make-particles.py "$dir/Fire.scnp" || return 1
  export HOME=$dir/home CFFIXED_USER_HOME=$dir/home; "$dir/test" || return 1
  [ "$1" != SignInAndMediaTests ] || SIM_APPLE_ID=001.test SIM_MUSIC=authorized "$dir/test" || return 1
  [ "$1" != NFCTests ] || SIM_NFC=https://example.com/tag "$dir/test" || return 1
  [ "$1" != VPNTests ] || SIM_VPN=connect "$dir/test" || return 1
}
export -f one
names=("$@"); [ $# -gt 0 ] || names=($(cd Tests/OnUIKit && ls *.swift | sed 's/\.swift$//'))
printf '%s\n' "${names[@]}" | xargs -P "$(nproc)" -I{} bash -c 'one {} 2>&1 || { echo "FAILED {}"; exit 1; }'
