#!/bin/bash
# Builds every module into one folder, for tools that call swiftc or clang directly.
# usage: scripts/build.sh <output folder>, or ONLY="Network Darwin" scripts/build.sh <output folder> to rebuild some Swift modules
# An app then needs only -I <output> -L <output> and an rpath: importing a module links its library.
# Needs Swift 6.3.3 and clang on PATH, plus zlib1g-dev and libsqlite3-dev.
set -euo pipefail
mkdir -p "$1"; out=$(realpath "$1"); cd "$(dirname "$0")/.."
crypto=$(scripts/crypto.sh)   # static BoringSSL and the patched swift-crypto sources
cp -r modules/* "$out/"
# libxml2 is the system's own. In a folder called libxml, its headers find each other, and C code finds them, with only -I out.
if [ -d /usr/include/libxml2/libxml ]; then
  cp /usr/include/libxml2/libxml/*.h "$out/libxml/"
  echo "INPUT($(ldconfig -p | awk '/libxml2\.so\.2 /{print $NF; exit}'))" > "$out/libxml2.so"
else
  rm -r "$out/libxml"; echo "libxml2-dev is not installed: leaving out libxml2" >&2
fi
pdfium=$(scripts/pdfium.sh); cp "$pdfium/lib/libpdfium.so" "$out/"
(sqlite=$(scripts/sqlite.sh); cp -P "$sqlite"/libsqlite3.so* "$out/") &
objects=$(mktemp -d); trap 'rm -r "$objects"' EXIT
# Any step that fails, also one in the background, leaves a line in failed. Otherwise those that wait for it would wait forever.
set -E; trap '[ -s "$objects/failed" ] || echo "(line $LINENO of build.sh)" 2> /dev/null >> "$objects/failed" || true' ERR

c_module() {  # name, extra flags
  local name=$1; shift
  clang -O2 -fPIC -shared -Wall -Wextra -Werror -fvisibility=default -I modules Sources/"$name"/*.c -o "$out/lib$name.so" "$@"
}
c_module SimSound -lm -lpthread  # what AudioToolbox, AVFoundation and the game frameworks play sound with
# Symbols of static archives stay hidden, so an app with its own copy of BoringSSL does not clash with ours.
hidden="-Wl,-Bsymbolic -Wl,--exclude-libs,ALL"
c_module CommonCrypto -I "$crypto/include" $hidden "$crypto/libCCryptoBoringSSL.a" -lstdc++ -lpthread &

c_module CPDF -I "$pdfium/include" -I Sources/CPDF -Wl,-rpath,'$ORIGIN' -ldl -lpthread -lm

swift_module() {  # name, source folders separated by colons, extra flags
  if [ "${ONLY:-}" ] && [[ " $ONLY " != *" $1 "* ]]; then touch "$objects/ended-$1"; return 0; fi
  local name=$1 dirs; IFS=: read -ra dirs <<< "$2"; shift 2
  local files=(); while IFS= read -r -d '' f; do files+=("$f"); done < <(find "${dirs[@]}" -name '*.swift' -print0 | sort -z)
  [ "$name" = FoundationAdditions ] || ! grep -qE '^(@[A-Za-z_]+ )?import FoundationAdditions' "${files[@]}" || after FoundationAdditions
  # Bash forgets the status of a job that ends before it is waited for, so a module that fails leaves its name behind.
  swiftc ${SWIFT_OPT:--O} -whole-module-optimization -parse-as-library -emit-library -emit-module -module-name "$name" -module-link-name "$name" \
    -emit-module-path "$out/$name.swiftmodule" -o "$out/lib$name.so" -I "$out" -L "$out" -Xlinker -rpath -Xlinker '$ORIGIN' "$@" "${files[@]}" || { echo "$name" >> "$objects/failed"; touch "$objects/ended-$name"; return 1; }
  touch "$objects/ended-$name"
}
after() { until [ -e "$objects/ended-$1" ]; do [ -d "$objects" ] && [ ! -e "$objects/failed" ] || exit 1; sleep 0.2; done; }  # waits for a module that another job builds
swift_module CryptoKit "$crypto/CryptoKit:Sources/CryptoKit" -swift-version 5 -suppress-warnings @"$crypto/swift-flags" \
  -Xlinker -Bsymbolic -Xlinker --exclude-libs -Xlinker ALL "$crypto/libCryptoSupport.a" "$crypto/libCCryptoBoringSSL.a" -lstdc++ &
clang -O2 -fPIC -Wall -Wextra -Werror -I modules -c Sources/Compression/compression.c -o "$objects/compression.o"
clang -O2 -fPIC -fvisibility=hidden -Wall -Wextra -Wno-sign-compare -Werror -I modules -c Sources/Compression/blocks.c -o "$objects/blocks.o"
for file in lzfse_decode_base lzfse_encode lzfse_encode_base lzfse_fse lzvn_decode_base lzvn_encode_base; do clang -O2 -fPIC -fvisibility=hidden -w -c "Sources/Compression/lzfse/$file.c" -o "$objects/$file.o"; done
swift_module Compression Sources/Compression -swift-version 6 -import-underlying-module "$objects"/{compression,blocks,lzfse_decode_base,lzfse_encode,lzfse_encode_base,lzfse_fse,lzvn_decode_base,lzvn_encode_base}.o -lz -ldl &
compression=$!
clang -O2 -fPIC -Wall -Wextra -Werror -fvisibility=hidden -I "$(dirname "$(command -v swiftc)")/../lib/swift" -c Sources/CoreFoundation/breaks.c -o "$objects/breaks.o"
swift_module CoreFoundation Sources/CoreFoundation -swift-version 5 "$objects/breaks.o" -l_FoundationICU
# This one needs the toolchain's own CoreFoundation instead, so it doesn't look for ours.
if [ -z "${ONLY:-}" ] || [[ " $ONLY " == *" _SubBundles "* ]]; then swiftc ${SWIFT_OPT:--O} -swift-version 6 -parse-as-library -enable-library-evolution -emit-library -emit-module -module-name _SubBundles -module-link-name _SubBundles -emit-module-path "$out/_SubBundles.swiftmodule" -o "$out/lib_SubBundles.so" Sources/_SubBundles/SubBundle.swift; fi
swift_module IOSurface Sources/IOSurface -swift-version 5
for name in notify dnssd; do swift_module "$name" Sources/"$name" -swift-version 5 & done
# Darwin has a folder of its own, because packages that also support Linux ask whether Darwin exists. It is two levels down,
# since clang also looks for modules one level below each search path.
# Darwin shows os_unfair_lock, which comes with the os module of xcode-build/. A copy goes to darwin/os, for those who have no other.
[ -n "${ONLY:-}" ] && [[ " $ONLY " != *" Darwin "* ]] && touch "$objects/ended-Darwin" || (../xcode-build/runtime/os/build.sh "$out/darwin/os"
 clang -O2 -fPIC -Wall -Wextra -Werror -I modules -c Sources/Darwin/darwin.c -o "$objects/darwin.o"
 swiftc ${SWIFT_OPT:--O} -whole-module-optimization -swift-version 6 -parse-as-library -import-underlying-module -module-name Darwin -module-link-name Darwin \
   -Xfrontend -disable-autolink-library -Xfrontend Darwin -emit-library -emit-module -emit-module-path "$out/darwin/include/Darwin.swiftmodule" \
   -o "$out/libDarwin.so" -Xlinker -soname=libDarwin.so -I "$out/darwin/include" -I "$out/darwin/os" -L "$out/darwin/os" -Xlinker -rpath -Xlinker '$ORIGIN' -Xlinker -rpath -Xlinker '$ORIGIN/darwin/os' \
   Sources/Darwin/*.swift "$objects/darwin.o"
 touch "$objects/ended-Darwin"
 swiftc ${SWIFT_OPT:--O} -whole-module-optimization -swift-version 6 -parse-as-library -module-name MachO -module-link-name MachO -emit-library -emit-module -emit-module-path "$out/darwin/include/MachO.swiftmodule" \
   -o "$out/libMachO.so" -Xlinker -soname=libMachO.so -I "$out/darwin/include" -I "$out/darwin/os" -L "$out" -L "$out/darwin/os" -Xlinker -rpath -Xlinker '$ORIGIN' Sources/MachO/MachO.swift) &
# The headers alone, for C code that includes <mach/mach.h> and the like. Copies without a module map, so that Darwin stays hidden.
if [ -z "${ONLY:-}" ] || [[ " $ONLY " == *" Darwin "* ]]; then rm -rf "$out/darwin/headers"; mkdir -p "$out/darwin/headers"; cp -r modules/darwin/include/{Darwin.h,mach,sys,libkern} "$out/darwin/headers/"; fi
swift_module UniformTypeIdentifiers Sources/UniformTypeIdentifiers -swift-version 6 -import-underlying-module
for part in network tls; do clang -O2 -fPIC -Wall -Wextra -Werror -fvisibility=hidden -c "Sources/CNetwork/$part.c" -o "$objects/$part.o"; done
clang -O2 -fPIC -Wall -Wextra -Werror -fvisibility=hidden -I "$(dirname "$(command -v swiftc)")/../lib/swift" -c Sources/CLocalized/localized.c -o "$objects/localized.o"
clang -O2 -fPIC -Wall -Wextra -Werror -fvisibility=hidden -c Sources/CLocalized/timers.c -o "$objects/timers.o"
(swift_module FoundationAdditions Sources/FoundationAdditions -swift-version 6 -Xcc -fmodule-map-file=Sources/CLocalized/module.modulemap "$objects/localized.o" "$objects/timers.o" -l_FoundationICU
 swift_module CoreTransferable Sources/CoreTransferable -swift-version 5
 # Like Darwin, ObjectiveC is what packages ask for to tell Apple's systems from Linux, so it has a folder of its own too.
 mkdir -p "$out/objectivec/include"
 swift_module Translation Sources/Translation -swift-version 6
 # Its module is written there at once: seen beside the others for a moment, it would change what those ask.
 swift_module ObjectiveC Sources/ObjectiveC -swift-version 5 -emit-module-path "$out/objectivec/include/ObjectiveC.swiftmodule"
 # Macros run inside the compiler, which has swift-syntax loaded already. So the plugins name no folder, and Swift can be anywhere.
 host=$(dirname "$(command -v swiftc)")/../lib/swift/host; mkdir -p "$out/plugins"
 for name in SwiftData CoreData TipKit FoundationModels AppIntents; do
   [ -z "${ONLY:-}" ] || [[ " $ONLY " == *" $name "* ]] || continue
   swiftc -O -whole-module-optimization -parse-as-library -swift-version 5 -module-name ${name}Macros -emit-library -o "$out/plugins/lib${name}Macros.so" \
     -I "$host" -L "$host" -lSwiftSyntax -lSwiftSyntaxMacros -lSwiftSyntaxBuilder -lSwiftDiagnostics -no-toolchain-stdlib-rpath -Xlinker --as-needed \
     -disable-implicit-concurrency-module-import -Xfrontend -disable-implicit-string-processing-module-import Sources/${name}Macros/*.swift
 done
 swift_module CoreData Sources/CoreData:Sources/SQLiteFile -swift-version 5 -suppress-warnings
 after CoreLocation; swift_module SwiftData Sources/SwiftData:Sources/SQLiteFile -swift-version 5 -suppress-warnings -plugin-path "$out/plugins") &
# simd's Float half is its Double half with another word.
mkdir -p "$objects/simd"; sed 's/Double/Float/g; s/double/float/g; s/simd_quatd/simd_quatf/g' Sources/simd/Double.swift > "$objects/simd/Float.swift"
python3 -I scripts/simd-make.py > "$objects/simd/Make.swift"
swift_module simd Sources/simd:"$objects/simd" -swift-version 6 -import-underlying-module & simd=$!
if [ -z "${ONLY:-}" ] || [[ " $ONLY " == *" System "* ]]; then scripts/system.sh "$out" & fi
(quickjs=$(scripts/quickjs.sh); clang -O2 -fPIC -Wall -fvisibility=hidden -I "$quickjs" -c Sources/CJavaScript/javascript.c -o "$objects/javascript.o"
 swift_module JavaScriptCore Sources/JavaScriptCore -swift-version 5 -Xcc -fmodule-map-file=Sources/CJavaScript/module.modulemap "$objects/javascript.o" "$quickjs/libquickjs.a" -Xlinker --exclude-libs=ALL -lm) &
swift_module DeviceCheck Sources/DeviceCheck -swift-version 6 &
swift_module Playgrounds Sources/Playgrounds -swift-version 6 &
(after FoundationAdditions; swift_module AppTrackingTransparency Sources/AppTrackingTransparency -swift-version 5) &
for name in AdSupport CoreTelephony WatchConnectivity CoreBluetooth AdServices PushKit Accounts CFNetwork; do swift_module "$name" Sources/"$name" -swift-version 5 & done
(after FoundationAdditions; swift_module CoreMotion Sources/CoreMotion -swift-version 6) &
(after Darwin; swift_module MetricKit Sources/MetricKit -swift-version 5 -I "$out/darwin/os" -L "$out/darwin/os" -Xlinker -rpath -Xlinker '$ORIGIN/darwin/os') &
swift_module CoreAudioTypes Sources/CoreAudioTypes -swift-version 5
swift_module CoreAudio Sources/CoreAudio -swift-version 5 &
(swift_module CoreMIDI Sources/CoreMIDI -swift-version 5; swift_module AudioToolbox Sources/AudioToolbox -swift-version 6; swift_module AudioUnit Sources/AudioUnit -swift-version 6) &
for name in Symbols CoreHaptics; do swift_module "$name" Sources/"$name" -swift-version 5 & done
# The world map, the cities and the reader of map servers, for CoreLocation and MapKit
clang -c Sources/_MapData/data.S -ISources/_MapData -o "$objects/mapdata.o"
(swift_module _MapData Sources/_MapData -swift-version 6 -suppress-warnings -Xcc -fmodule-map-file=Sources/_MapData/module.modulemap "$objects/mapdata.o" -lz
 after FoundationAdditions  # which asks for permission
 for name in CoreLocation Contacts; do swift_module "$name" Sources/"$name" -swift-version 5; done) &
for name in StoreKit BackgroundTasks LocalAuthentication; do swift_module "$name" Sources/"$name" -swift-version 6 & done
swift_module CoreServices Sources/CoreServices -swift-version 6 &
swift_module MobileCoreServices Sources/CoreServices -swift-version 6 &
[ "${SIMRENDER_DIR:-}" ] || swift_module Accelerate Sources/Accelerate -swift-version 5 -import-underlying-module &
# Metal draws with the engine that Objective-C apps use too.
clang++ -std=c++17 -O2 -fPIC -fblocks -ffast-math -fvisibility=hidden -I "$(dirname "$(command -v swiftc)")/../lib/swift" -c ../objc-frameworks/src/MetalDraw.cpp -o "$objects/metal.o"
clang++ -std=c++17 -O2 -fPIC -fsigned-char -fvisibility=hidden -Wno-unused-function -c ../objc-frameworks/src/MetalBlocks.cpp -o "$objects/blocks.o"
clang++ -std=c++17 -O2 -fPIC -fvisibility=hidden -c Sources/CMetal/numbers.cpp -o "$objects/numbers.o"
wait "$compression"  # Metal unpacks files with it
wait "$simd"         # and brings simd along
swift_module Spatial Sources/Spatial -swift-version 5 &
swift_module Metal Sources/Metal -swift-version 5 -import-underlying-module -suppress-warnings -Xcc -fmodule-map-file=Sources/CMetal/module.modulemap "$objects/metal.o" "$objects/blocks.o" "$objects/numbers.o" -lstdc++ -ldl -lm
([ -z "${SIMRENDER_DIR:-}" ] || after CoreGraphics  # for conversions between color spaces
 swift_module MetalPerformanceShaders Sources/MetalPerformanceShaders -swift-version 5 -suppress-warnings
 swift_module MetalPerformanceShadersGraph Sources/MetalPerformanceShadersGraph -swift-version 5 -suppress-warnings) &
# Drawing needs the renderer: a folder with include/ and lib/, as rendering/ makes and publishes it.
if [ "${SIMRENDER_DIR:-}" ]; then
  (swift_module CoreGraphics Sources/CoreGraphics -swift-version 6 -import-underlying-module -Xcc -fmodule-map-file=Sources/CPDF/module.modulemap -Xcc -fmodule-map-file="$SIMRENDER_DIR/include/module.modulemap" \
     -L "$SIMRENDER_DIR/lib" -Xlinker -rpath -Xlinker "$SIMRENDER_DIR/lib"
   swift_module CoreText Sources/CoreText -swift-version 5 -Xcc -fmodule-map-file="$SIMRENDER_DIR/include/module.modulemap" \
     -L "$SIMRENDER_DIR/lib" -Xlinker -rpath -Xlinker "$SIMRENDER_DIR/lib" -lsimrender
   swift_module ImageIO Sources/ImageIO -swift-version 6 -import-underlying-module -Xcc -fmodule-map-file="$SIMRENDER_DIR/include/module.modulemap" \
     -L "$SIMRENDER_DIR/lib" -Xlinker -rpath -Xlinker "$SIMRENDER_DIR/lib" -lsimrender
   swift_module CoreVideo Sources/CoreVideo -swift-version 6 -import-underlying-module
   swift_module Accelerate Sources/Accelerate -swift-version 5 -import-underlying-module &
   swift_module ModelIO Sources/ModelIO -swift-version 5 -suppress-warnings
   swift_module CoreMedia Sources/CoreMedia -swift-version 6
   swift_module VideoToolbox Sources/VideoToolbox -swift-version 5
   swift_module MediaToolbox Sources/MediaToolbox -swift-version 6
   after FoundationAdditions; after CoreLocation; swift_module EventKit Sources/EventKit -swift-version 5
   clang++ -std=c++17 -O3 -ffp-contract=fast -fPIC -shared -fvisibility=hidden -w -I Sources/CoreImage/faces Sources/CoreImage/faces/*.cpp Sources/CoreImage/faces/libfacedetection/*.cpp -o "$out/libTapsimFaces.so"
   swift_module CoreImage Sources/CoreImage -swift-version 5 -import-underlying-module
   swift_module _Testing_CoreGraphics Sources/_Testing_CoreGraphics -swift-version 6 -enable-upcoming-feature InternalImportsByDefault
   swift_module _Testing_CoreImage Sources/_Testing_CoreImage -swift-version 6
   clang++ -std=c++17 -O3 -ffp-contract=fast -fno-math-errno -fno-trapping-math -fPIC -shared -fvisibility=hidden -Wall Sources/CoreML/kernels/kernels.cpp -o "$out/libTapsimNeural.so" \
     -I "$(dirname "$(command -v swiftc)")/../lib/swift" -L "$(dirname "$(command -v swiftc)")/../lib/swift/linux" -ldispatch
   swift_module CoreML Sources/CoreML -swift-version 6
   swift_module NaturalLanguage Sources/NaturalLanguage -swift-version 5
   swift_module Vision Sources/Vision -swift-version 6; wait) &
else
  echo "SIMRENDER_DIR is not set: leaving out CoreGraphics, CoreText, ImageIO and CoreImage" >&2
fi
(after dnssd; after Security; swift_module Network Sources/Network -swift-version 6 -Xcc -fmodule-map-file=Sources/CNetwork/module.modulemap "$objects/network.o" "$objects/tls.o" -ldl; swift_module SystemConfiguration Sources/SystemConfiguration -swift-version 6) &
clang -O2 -fPIC -Wall -Wextra -Werror -fvisibility=hidden -I "$crypto/include" -c Sources/CSecurity/security.c -o "$objects/security.o"
swift_module Security Sources/Security -swift-version 5 -Xcc -fmodule-map-file=Sources/CSecurity/module.modulemap "$objects/security.o" \
  -Xlinker -Bsymbolic -Xlinker --exclude-libs -Xlinker ALL "$crypto/libCCryptoBoringSSL.a" -lstdc++ &
for job in $(jobs -p); do wait "$job"; done
[ ! -e "$objects/failed" ] || { echo "These modules did not build: $(tr '\n' ' ' < "$objects/failed")" >&2; exit 1; }
# These need FoundationAdditions.
(after CoreLocation; swift_module UserNotifications Sources/UserNotifications -swift-version 6) &
swift_module Accessibility Sources/Accessibility -swift-version 5 &  # needs CoreGraphics
swift_module _LinkPresentationCore Sources/_LinkPresentationCore -swift-version 6 &
swift_module CoreSpotlight Sources/CoreSpotlight -swift-version 6 &
swift_module CloudKit Sources/CloudKit -swift-version 5 &
(after CloudKit; after CoreData; swift_module _CloudKit_CoreData Sources/_CloudKit_CoreData -swift-version 5) &
(after CoreLocation; after UserNotifications; swift_module Intents Sources/Intents -swift-version 5) &
swift_module AppleArchive Sources/AppleArchive -swift-version 6 -suppress-warnings -I "$out" -lCompression &
swift_module FoundationModels Sources/FoundationModels -swift-version 5 &
(after UserNotifications; after notify; swift_module ActivityKit Sources/ActivityKit -swift-version 5) &
(after CoreLocation; swift_module HealthKit Sources/HealthKit -swift-version 5 -enable-upcoming-feature NonisolatedNonsendingByDefault) &
swift_module _MultipeerConnectivityCore Sources/_MultipeerConnectivityCore -swift-version 5 &
for job in $(jobs -p); do wait "$job"; done
[ ! -e "$objects/failed" ] || { echo "These modules did not build: $(tr '\n' ' ' < "$objects/failed")" >&2; exit 1; }
swift_module AppIntents Sources/AppIntents -swift-version 5
swift_module _UserNotifications_AppIntents Sources/_UserNotifications_AppIntents -swift-version 6
swift_module WidgetKit Sources/WidgetKit -swift-version 5
swift_module _PhotosCore Sources/_PhotosCore -swift-version 6
swift_module PhotosUI Sources/PhotosUI -swift-version 6
[ ! -e "$objects/failed" ] || { echo "These modules did not build: $(sort -u "$objects/failed" | tr '\n' ' ')" >&2; exit 1; }
# A name that Foundation has too stops every app that uses it. The tests look at all modules, this at the one where it happens.
if [ -z "${ONLY:-}" ] || [[ " $ONLY " == *" FoundationAdditions "* ]]; then python3 scripts/check-twice-declared.py "$out" FoundationAdditions >&2; fi
