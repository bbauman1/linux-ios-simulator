#!/usr/bin/env bash
# Builds and runs the tests of frameworks/ with our compiler, four at a time.
# usage: SWIFTC=path SWIFT_LIB=dir-with-libswiftCore UIKIT_LIB=dir RENDERING=dir SYMBOLS=dir [MACROS=dir] tests/frameworks.sh OVERLAY_DIR OUT [name...]
# OVERLAY_DIR comes from build-frameworks.py. Logs land in OUT. A test's own output says what failed.
set -uo pipefail
export OV=$(realpath "$1"); mkdir -p "$2"; export OUT=$(realpath "$2") SWIFTC UIKIT_LIB MACROS=${MACROS:-}; shift 2; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
export LIBS=$SWIFT_LIB:$OV/lib:$UIKIT_LIB:$RENDERING/lib:$SYMBOLS/lib:$G/lib; cd "$(dirname "$0")/../../frameworks/Tests"
export TAPSIM_METALC=$(realpath ../../objc-frameworks/metal/metalc) TAPSIM_CLANG=$(command -v clang)   # some compile shaders
one() {
  local n=$1 f d=$OUT/$1 at=.; f=$n.swift; [ -e "$f" ] || { f=OnUIKit/$n.swift; at=..; }; rm -rf "$d"; mkdir -p "$d/home"; mapfile -t F < "$OV/flags"
  local more=(); [ "$n" != FilterTests ] || more=(Shared/FilterExamples.swift)
  # Its own types have Foundation's names, also in the helpers that would be compiled into the same module.
  local help=(Support/*.swift); [ "$n" != OwnNamesTests ] || help=(Support/Check.swift)
  [ "$n" != DarwinTests ] || more=(-I "$OV/darwin/include")
  # As for the modules: our Foundation has what stock Swift takes from these.
  sed -E 's/^(@testable )?(@_spi\(\w+\) )?import (FoundationAdditions|FoundationNetworking|Glibc)$/\2import Foundation/; s/\b(FoundationAdditions|FoundationNetworking|Glibc)\.([A-Za-z_])/Foundation.\2/g' "$f" > "$d/$n.swift"
  # Objective-C finds a class by the name that it was given.
  [ "$n" != CoreMLOwnLayersTests ] || sed -i -E 's/^(final )?class (\w+): NSObject, MLCustom/@objc(\2) &/' "$d/$n.swift"
  # What the source rewriter does with stock Swift.
  [ "$n" != WebPageTests ] || sed -i 's/return self\.init(frame:/return WKWebView._made(self, frame:/' "$d/$n.swift"
  [ "$n" != MapKitAppsTests ] || sed -i -E 's/\btype\.init\(annotation: /_simMake(type, annotation: /' "$d/$n.swift"
  "$SWIFTC" "${F[@]}" "${more[@]}" -D SIM_OBJC_RUNTIME -swift-version 5 -enable-bare-slash-regex -suppress-warnings -parse-as-library -module-name Tests ${MACROS:+-plugin-path "$MACROS"} -L "$UIKIT_LIB" -lUIKit \
    -Xlinker -rpath-link -Xlinker "$LIBS" "${help[@]}" "$d/$n.swift" -o "$d/test" > "$d/build.log" 2>&1 || { echo "FAIL $n doesn't build: $(grep -c 'error:' "$d/build.log") errors, see $d/build.log"; return 1; }
  [[ " SpriteKitTests GameSceneTests " != *" $n "* ]] || python3 -I OnUIKit/make-scene.py "$d/Small.sks"
  [ "$n" != SceneKitTests ] || python3 -I OnUIKit/make-3d-scene.py "$d/Small.scn"
  [ "$n" != SceneKitParticleTests ] || python3 -I OnUIKit/make-particles.py "$d/Fire.scnp"
  LD_LIBRARY_PATH=$LIBS HOME=$d/home CFFIXED_USER_HOME=$d/home timeout 90 env -C "$at" "$d/test" > "$d/log" 2>&1; local status=$?
  [ $status = 0 ] && echo "ok $n" || { echo "FAIL $n: exit $status, see $d/log"; return 1; }
}
export -f one
export SIM_MUSIC=${SIM_MUSIC:-deny}  # as in frameworks/scripts/test.sh: MusicTests has nobody to ask
# swift.sh runs CoreDataTests, which needs a few changes for this compiler
[ $# -gt 0 ] || set -- $(ls *.swift OnUIKit/*.swift | xargs -n1 basename | sed 's/\.swift$//; /^CoreDataTests$/d')
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'one {}'
