#!/bin/bash
# Checks that the shared Swift code still builds with the compiler for Objective-C apps. Setup and the test apps use stock Swift, so
# they don't show it. Compiles Foundation, Core Graphics, UIKit, Core Data, SwiftUI, Charts, AVFoundation, WidgetKit, Photos, Security, CryptoKit and what goes into them, without optimizing,
# in a folder of its own. CHECK_FRAMEWORKS="Network ModelIO" adds these frameworks and all that import them.
#   scripts/check-objc-compiler.sh [.sim folder]
# Passes with a note while there is no compiler to check with. TAPSIM_OBJC_COMPILER=<sim-swift-x86_64.tar.xz> uses a file.
# Status: 0 fine or nothing to check with, 1 something doesn't compile, 2 the compiler couldn't be fetched.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); sim=$(realpath -m "${1:-$root/.sim}"); S=$sim/objc/sim-swift; out=$sim/objc/check
mkdir -p "$out"; exec 8> "$out/lock"; flock 8

if ! grep -q "^version='[^']" "$root/scripts/get-objc-compiler.sh" && [ -z "${TAPSIM_OBJC_COMPILER:-}" ] && [ ! -e "$S/.archive" ]; then
  echo "Not checked with the compiler for Objective-C: none is published yet"; exit 0
fi
[ "$(uname -s) $(uname -m)" = 'Linux x86_64' ] || { echo "Not checked with the compiler for Objective-C: it doesn't run on this machine"; exit 0; }
ICU_INCLUDE=${ICU_INCLUDE:-$sim/swift/usr/lib/swift}  # its headers come with stock Swift
[ -d "$ICU_INCLUDE/_foundation_unicode" ] || { echo "Not checked: run ./tapsim setup first, which brings Swift"; exit 2; }
"$root/scripts/get-objc-compiler.sh" --only-compiler "$sim" || {
  [ $? = 3 ] && { echo "Not checked: the compiler for Objective-C couldn't be downloaded"; exit 2; }
  echo "scripts/get-objc-compiler.sh fails, which every app with Objective-C code needs"; exit 1; }

# The files that these builds read
inputs=(compiler/overlay objc-frameworks/include xcode-build/runtime/os frameworks/modules frameworks/Sources/{CLocalized,CoreFoundation,Darwin,MachO,UniformTypeIdentifiers,FoundationAdditions}
  uikit/include symbols/include uikit-bridge/{include,scripts,Sources/UIKit,Sources/SimObjC,Sources/SwiftUIHosting} swiftui/Sources rendering/include
  frameworks/Sources/{CPDF,CoreGraphics,CoreImage,CoreLocation,CoreText,CoreVideo,Compression,IOSurface,ImageIO,Metal,Symbols,UserNotifications,_MapData,simd,CoreData,SQLiteFile,CoreTransferable,Charts,Spatial,_CoreData_Combine,_CoreData_SwiftUI}
  frameworks/Sources/{AVFoundation,AVKit,ActivityKit,AppIntents,AudioToolbox,Contacts,CoreSpotlight,Intents,Photos,WidgetKit,_PhotosCore,notify,CoreAudioTypes,CoreMIDI,CoreMedia,SimSound,Security,CryptoKit,CSecurity,CommonCrypto} frameworks/scripts/crypto.sh)
now=$( (cd "$root" && find "${inputs[@]}" -type f -print0 | sort -z | xargs -0 sha256sum; cat "$S/.archive") | sha256sum)
[ -z "${CHECK_FRAMEWORKS:-}" ] || now+=$( (echo "$CHECK_FRAMEWORKS"; cd "$root"; find frameworks/Sources -type f -print0 | sort -z | xargs -0 sha256sum) | sha256sum)
if [ "$(cat "$out/passed" 2> /dev/null)" = "$now" ]; then echo "Builds with the compiler for Objective-C (unchanged since the last check)"; exit 0; fi

start=$SECONDS; rm -rf "$out/overlay" "$out/passed"; mkdir -p "$out/overlay/lib"
cp -r "$S/overlay/essentials" "$out/overlay/"
cp "$S"/overlay/lib/{libswiftFoundationEssentials,libswiftFoundationInternationalization,lib_FoundationICU}.so "$out/overlay/lib/"
export SWIFTC=$S/bin/swiftc GNUSTEP_PREFIX=$S/gnustep ICU_INCLUDE EXTRA_FLAGS= OPTIMIZE=-Onone RENDERING=$sim/render SYMBOLS=$sim/symbols UIKIT_LIB=$out/uikit
part=Foundation
# UIKit's Objective-C half comes from setup. Its folder also holds stock Swift's libraries, so only that one is taken.
uikit() {
  local lib; lib=$(ls "$sim"/build/uikit/lib/libUIKit{Core,}.so 2> /dev/null | head -1) || true
  [ -n "$lib" ] || { echo "UIKit isn't checked: run ./tapsim setup first, which builds its Objective-C half"; return 0; }
  mkdir -p "$out/uikit"; ln -sfn "$lib" "$out/uikit/libUIKit.so"; ln -sfn "$lib" "$out/uikit/libUIKitCore.so"
  part=UIKit; "$root/compiler/overlay/build-uikit.sh" "$out/overlay" >> "$out/log" 2>&1
}
# Core Data needs only Foundation, so it's built beside UIKit.
both() {
  "$root/compiler/overlay/build-coredata.sh" "$out/overlay" > "$out/log-coredata" 2>&1 & local data=$!
  local ok=0; uikit || ok=1
  wait $data || { [ $ok = 1 ] && part="UIKit and Core Data" || part="Core Data"; cat "$out/log-coredata" >> "$out/log"; ok=1; }
  [ $ok = 1 ] || [ ! -e "$out/uikit/libUIKit.so" ] || { part="SwiftUI or Charts"; OPT=-Onone "$root/compiler/overlay/build-swiftui.sh" "$out/overlay" >> "$out/log" 2>&1 || ok=1; }
  # Of the other frameworks only those that many apps use, and what they need. All of them take several minutes.
  [ $ok = 1 ] || [ ! -e "$out/uikit/libUIKit.so" ] || { part="AVFoundation, WidgetKit, Photos, Security, CryptoKit, a changed framework or one that they need"; OPT=-Onone "$root/compiler/overlay/build-frameworks.py" "$out/overlay" +AVKit +Photos +WidgetKit +ActivityKit +Security +CryptoKit $(printf " ^%s" ${CHECK_FRAMEWORKS:-}) >> "$out/log" 2>&1 || ok=1; }
  [ $ok = 1 ] || [ ! -e "$out/uikit/libUIKit.so" ] || { part="A small app with an Objective-C header"; sample >> "$out/log" 2>&1 || ok=1; }
  return $ok
}
# Headers of an app see Swift's modules and the C ones together, where a name can be missing or there twice although each module compiles.
sample() {
  local flags d; mapfile -t flags < "$out/overlay/flags"; flags+=(-module-cache-path "$out/overlay/sample-cache" -I "$out/overlay/darwin/include")
  for d in "$out/overlay/include" "$out/overlay/darwin/include" "$root/objc-frameworks/include"; do flags+=(-Xcc "-I$d"); done
  "$SWIFTC" "${flags[@]}" -typecheck -import-objc-header "$root/compiler/overlay/tests/headers/Old.h" "$root/compiler/overlay/tests/headers/main.swift"
}
if "$root/compiler/overlay/build.sh" "$out/overlay" > "$out/log" 2>&1 && both; then
  rm -rf "$out/overlay"; echo "$now" > "$out/passed"
  echo "Builds with the compiler for Objective-C ($((SECONDS - start)) s)"; exit 0
fi
echo "$part no longer builds with the compiler for Objective-C, which apps with Objective-C code need."
# Some sources are copied before they are compiled. Name the file that somebody can edit.
errors=$({ cat "$out/log" $(sed -n 's/^FAILED .* see //p' "$out/log") | grep -aE '^[^ ]+:[0-9]+:[0-9]+: (fatal )?error:' | sort -u || true; } | while IFS= read -r line; do
  file=${line%%:*}; name=$(basename "$file")
  case $file in
    "$out"/overlay/tmp/types/CFOnlyTypes.swift) file="a part of frameworks/Sources/CoreFoundation/{Objects,Collections,Sources}.swift";;
    "$out"/overlay/tmp/types/Shared*) file=$(cd "$root" && find frameworks/Sources/{UniformTypeIdentifiers,FoundationAdditions} -name "${name#Shared}" | head -1);;
    "$out"/overlay/tmp/types/CF*) file=frameworks/Sources/CoreFoundation/${name#CF};;
    "$out"/overlay/tmp/SimDarwin.swift) file=frameworks/Sources/Darwin/Darwin.swift;;
    "$out"/overlay/tmp/frameworks/*) file=frameworks/Sources/${file#"$out"/overlay/tmp/frameworks/};;
    "$out"/overlay/maps/shared/*) file="a file of frameworks/Sources/CoreGraphics (${name#Shared})";;
    "$out"/overlay/maps/*) file=uikit-bridge/Sources/UIKit/$name;;
    /tmp/tmp.*/*.swift) file=$(cd "$root" && find frameworks/Sources/{CoreData,SQLiteFile,CoreTransferable,_CoreData_SwiftUI,_CoreData_Combine} swiftui/Sources uikit-bridge/Sources/SwiftUIHosting compiler/overlay/SwiftUI -name "$name" | head -1);;
    "$root"/*) file=$(realpath --relative-to="$root" "$file");;
  esac
  echo "  $file:${line#*:}"
done)
if [ -n "$errors" ]; then head -20 <<< "$errors"; else tail -20 "$out/log"; fi
echo "Code that only stock Swift needs goes between #if !SIM_OBJC_RUNTIME and #endif. The whole output is in $out/log"
exit 1
