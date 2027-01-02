#!/usr/bin/env bash
# Builds the Swift halves of ObjectiveC and Foundation with our compiler.
# usage: SWIFTC=path GNUSTEP_PREFIX=path [C_CORE_FOUNDATION=1] [OPTIMIZE=-Onone] overlay/build.sh OUTPUT_DIR
# OUTPUT_DIR gets include/ (headers, module maps, .swiftmodule files) and lib/.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); out=$1; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
mkdir -p "$out/lib"
python3 -I "$here/make-foundation-headers.py" "$G/include" "$out/include"
[ -z "${C_CORE_FOUNDATION:-}" ] || sed -i "1i #define SIM_C_CORE_FOUNDATION" "$out/include/Foundation/AppleNames.h"
python3 -I "$here/foundation-names.py" "$out/include"
cp "$here"/include/*.h "$here"/include/module.modulemap "$here/../../frameworks/modules/"{TargetConditionals,utmp}.h "$here/../../objc-frameworks/include/Availability.h" "$out/include/"
cp -r "$here"/../../objc-frameworks/include/mach-o "$out/include/"
cp -r "$here"/include/{sys,pthread} "$out/include/" # C headers that Apple has and Linux lacks or fills differently
[ -z "${C_CORE_FOUNDATION:-}" ] || echo '#pragma once' > "$out/include/MacTypes.h" # see below: that Core Foundation brings Boolean and Apple's old number names itself
# Foundation.h has it all; these make `import Foundation.NSObject` and the like compile.
names=$(cd "$out/include/Foundation" && printf '  module %s {}\n' $(ls NS*.h | sed 's/\.h$//'))
sed -i "/header \"Foundation\/Foundation.h\"/{n;r /dev/stdin
}" "$out/include/module.modulemap" <<< "$names"
"$here/flags.sh" "$out" > "$out/flags"
rm -rf "$out/essentials"/Dispatch.swift* # where older versions of build-essentials.sh put it
cp "$here"/Dispatch/{module.modulemap,Dispatch.apinotes} "$out/include/dispatch/"
# A source that is only known by its protocol (`any DispatchSourceTimer`) may go to other threads too, as on Apple's systems.
sed -i 's/^\(\t*\)@protocol OS_OBJECT_CLASS(name)/\1__attribute__((swift_attr("@Sendable"))) @protocol OS_OBJECT_CLASS(name)/' "$out/include/os/object.h"
mapfile -t F < <(grep -v '^-lswift' "$out/flags") # the first two modules come before those libraries
build() { # module sources...
  local m=$1; shift
  "$SWIFTC" "${F[@]}" ${EXTRA_FLAGS:-} ${OPTIMIZE:--O} -j "${JOBS:-4}" -parse-as-library -emit-library -emit-module -module-name "$m" -Xfrontend -disable-autolink-library -Xfrontend os \
    -module-link-name "swift$m" -emit-module-path "$out/include/$m.swiftmodule" \
    -o "$out/lib/libswift$m.so" "$@"
}
build ObjectiveC "$here/ObjectiveC.swift"
# Queues are Objective-C objects, as on Apple's systems. That takes libdispatch with ../patches/libdispatch-objc-objects.patch.
C=(); for f in "${F[@]}"; do case $f in -fblocks|-fobjc-*|-D*) C+=("$f");; esac; done
clang -w -O2 -fPIC -fobjc-exceptions "${C[@]}" -I "$out/include" -I "$out/essentials" -c "$here/Dispatch/Stubs.m" -o "$out/dispatch.o"
build Dispatch -import-underlying-module -swift-version 5 -Xcc "-I$here/Dispatch/shims" -I "$here/Dispatch/shims" "$here"/Dispatch/*.swift "$out/dispatch.o" -ldispatch -lBlocksRuntime
rm "$out/dispatch.o"; mapfile -t F < "$out/flags"
# Apple's Foundation comes with os_unfair_lock. Its header says to link os, which is built last because it needs Foundation.
os=$here/../../xcode-build/runtime/os
mkdir -p "$out/include/os"; cp "$os"/include/os/* "$out/include/os/"
clang -O2 -fPIC -I "$os/include" -c "$os/Sources/lock.c" -o "$out/lock.o"
clang -O2 -fPIC -I "$os/include" -c "$os/Sources/proc.c" -o "$out/proc.o"
# Plurals, lists and relative dates, from the ICU that FoundationInternationalization brings.
L=$here/../../frameworks/Sources/CLocalized
clang -O2 -fPIC -fvisibility=hidden -DSIM_GNUSTEP_FOUNDATION -I "${ICU_INCLUDE:-$(dirname "$SWIFTC")/../lib/swift}" -c "$L/localized.c" -o "$out/localized.o"
for f in "$here/Foundation/transform.c" "$here/../../frameworks/Sources/CoreFoundation/breaks.c"; do
  clang -O2 -fPIC -fvisibility=hidden -I "${ICU_INCLUDE:-$(dirname "$SWIFTC")/../lib/swift}" -c "$f" -o "$out/$(basename "$f" .c).o"
done
clang -O2 -fPIC -c "$here/Foundation/main-loop.c" -o "$out/main-loop.o"
clang -fPIC -c "$here/Foundation/forwarding.S" -o "$out/forwarding.o"
# Darwin sits in a folder of its own, because packages that also support Linux ask whether it exists. What it contains is in
# SimDarwin, which Foundation brings along: "import Foundation" is enough for the C library on Apple's systems.
D=$here/../../frameworks inc=$out/include/SimDarwin
mkdir -p "$inc" "$out/darwin/include" "$out/tmp"; cp -r "$D"/modules/darwin/include/{Darwin.h,libkern,mach,sys} "$inc/"
sed -i '/XATTR_CREATE\|XATTR_REPLACE/d' "$inc/Darwin.h" # As macros they would break glibc's own header, so include/sys/xattr.h has them.
printf 'module SimDarwin [system] {\n  header "Darwin.h"\n  header "statfs.h"\n}\n' > "$inc/module.modulemap"
cp "$here/Darwin/statfs.h" "$inc/"
clang -O2 -fPIC -I "$D/modules" -c "$D/Sources/Darwin/darwin.c" -o "$out/tmp/darwin.o"
clang -O2 -fPIC -c "$here/Darwin/stat.c" -o "$out/tmp/stat.o"
# sys/xattr.h gives code in C and Swift Apple's XATTR_CREATE and XATTR_REPLACE.
sed '/^public var XATTR_\(CREATE\|REPLACE\)/d; s/@_exported import Darwin/@_exported import SimDarwin/' "$D/Sources/Darwin/Darwin.swift" > "$out/tmp/SimDarwin.swift"
build SimDarwin -import-underlying-module "$out/tmp/SimDarwin.swift" "$D"/Sources/Darwin/{FileCopies,AppleNames}.swift "$here"/Darwin/*.swift "$out"/tmp/{darwin,stat}.o
sed -e 's/header "Darwin.h"/header "empty.h"/' -e '/link "Darwin"/d' "$D/modules/darwin/include/module.modulemap" > "$out/darwin/include/module.modulemap"
: > "$out/darwin/include/empty.h"; printf '@_exported import %s\n' Darwin SimDarwin > "$out/tmp/Darwin.swift"
"$SWIFTC" "${F[@]}" -parse-as-library -import-underlying-module -module-name Darwin -emit-module -emit-module-path "$out/darwin/include/Darwin.swiftmodule" -I "$out/darwin/include" "$out/tmp/Darwin.swift" "$D/Sources/Darwin/Sockets.swift"
"$SWIFTC" "${F[@]}" ${OPTIMIZE:--O} -parse-as-library -emit-library -emit-module -module-name MachO -Xfrontend -disable-autolink-library -Xfrontend os -module-link-name swiftMachO -emit-module-path "$out/darwin/include/MachO.swiftmodule" \
  -I "$out/darwin/include" -o "$out/lib/libswiftMachO.so" "$D/Sources/MachO/MachO.swift"
build CoreFoundation "$here"/CoreFoundation/*.swift
# NSItemProvider needs UTType, so Foundation holds the uniform types too, and the module of that name passes them on.
A=$here/../../frameworks/Sources; mkdir -p "$out/tmp/types"; rm -f "$out"/tmp/types/*.swift
for f in "$A"/UniformTypeIdentifiers/*.swift "$A"/CFNetwork/Hosts.swift "$A"/FoundationAdditions/{AddressFormat,Concurrency,ErrorTexts,LinguisticTagger,MetadataQuery,NetServices,NetworkErrors,OnDemandResources,JSON5,ExtraValues,MeasurementStyle,StringComparators,Questions,DiffableSnapshots,Sharing,AttributedRanges,TextBreaks,PredicateText,DateFormatters,OtherFormatters,ValueTransformer,Files,AppleFoundation,DataDetector,TextDates,Threads,Atomics,Sendable,Networking,WebSocket,Locks,Streams,NotificationSequence,AttributedStrings,Bookmarks,CFunctions,Limits,Coding,Sockets,Interfaces,Decimals}.swift; do
  sed -E '/^(@_exported )?import (Foundation|CoreFoundation|UniformTypeIdentifiers|FoundationNetworking)$/d; s:/\*\?\*/:?:g; s:/\*(@objc\([A-Za-z\:]*\))\*/:\1:g; 1i import CoreFoundation' "$f" > "$out/tmp/types/Shared$(basename "$f")"
done
# On Apple's systems, Foundation brings Core Foundation's types and functions along. Its run
# loops are in Foundation/CFRunLoop.swift.
# The others call the C part of swift-corelibs-foundation, which isn't here. Foundation/CFFunctions.swift has the most used ones.
# With C_CORE_FOUNDATION=1 they are left out, for apps that use a Core Foundation in C, such as the one in ../../objc-frameworks:
# there CFData is a type of its own, and next to an alias of the same name neither could be used.
own=("$here"/Foundation/{,corelibs/}*.swift)
rm -f "$out"/tmp/types/CF*.swift
if [ -n "${C_CORE_FOUNDATION:-}" ]; then
  mapfile -t own < <(printf '%s\n' "${own[@]}" | grep -vE '/CF[A-Za-z]+\.swift$')
else
  for f in "$A"/CoreFoundation/{ByteOrder,CoreFoundation,Encodings,Types,Calendars,ObjectiveCPointer,MessagePort,Unretained}.swift; do
    sed -E '/^(@_exported )?import (Foundation|CoreFoundation)$/d; /as _CFObject/d; 1i import CoreFoundation' "$f" > "$out/tmp/types/CF$(basename "$f")"
  done
  # Of these only the types, plain values and notifications
  { echo 'import CoreFoundation'; sed -n '/^public typealias CFMutableAttributedString/,$p' "$A/CoreFoundation/Objects.swift" | grep -v '^public struct DarwinBoolean'  # SimDarwin has it
    sed -n -e '/^public typealias CFComparatorFunction/,/^public typealias CFBagCallBacks/p' -e '/^public func CFErrorCreate/,/^public let kCFErrorDomainPOSIX/p' \
      -e '/^public let kCFAbsoluteTimeIntervalSince1970/,/^public var kCFBundleExecutableArchitectureARM64/p' -e '/^public struct CFGregorianDate/,/^\/\/\/ libFoundation leaves/p' "$A/CoreFoundation/Collections.swift"
    sed -n '/^public typealias CFContextRetain/,/^private class Holder/p' "$A/CoreFoundation/Sources.swift" | grep -v '^private class Holder'
    sed -n '/^\/\/ MARK: Tokenizer/,$p' "$A/CoreFoundation/Sources.swift"
    sed -n -e '/^public struct CFBinaryHeapCompareContext/,/^nonisolated/p' -e '/^public struct CFTreeContext/,/^}/p' "$A/CoreFoundation/Collections.swift" | grep -v '^nonisolated'
    sed -n '/^\/\/ MARK: Notifications/,/^public func CFNotificationCenterGetTypeID/p' "$A/CoreFoundation/Sources.swift"
    sed '/^import /d' "$A/CoreFoundation/DarwinSignals.swift"
  } > "$out/tmp/types/CFOnlyTypes.swift"
fi
for f in AppleNames AppleTexts AppleFiles UserActivity Plurals Downloads; do
  clang -w -O2 -fPIC -fobjc-arc -fobjc-exceptions -include dispatch/dispatch.h -fconstant-string-class=NSConstantString "${C[@]}" -I "$out/include" -I "$out/essentials" -c "$here/Foundation/$f.m" -o "$out/$f.o"
done
build Foundation -D SIM_OBJC_RUNTIME -enable-bare-slash-regex "${own[@]}" "$out"/tmp/types/*.swift \
  "$here/../../frameworks/Sources/FoundationAdditions"/{ComponentsStyle,Localization,Markdown,ICU,Inflection}.swift -Xcc "-fmodule-map-file=$L/module.modulemap" -l_FoundationICU "$out/AppleNames.o" "$out/AppleTexts.o" "$out/AppleFiles.o" "$out/UserActivity.o" "$out/Downloads.o" "$out/Plurals.o" "$out/localized.o" "$out/lock.o" "$out/proc.o" "$out/main-loop.o" "$out/forwarding.o" "$out/transform.o" "$out/breaks.o" \
  -Xlinker '--defsym=._OBJC_CLASS_NSSecureUnarchiveFromDataTransformer=OBJC_CLASS_$_NSSecureUnarchiveFromDataTransformer' # how clang calls it
touch "$out/include/Foundation.swiftmodule"  # also when only its headers changed, so that simbuild builds apps again
cp -r "$here/../../frameworks/modules/UniformTypeIdentifiers" "$out/include/"
cp "$here/objc/UniformTypeIdentifiers.h" "$out/include/UniformTypeIdentifiers/"; sed -i 's/^module .*{$/&\n  header "UniformTypeIdentifiers.h"\n  export */' "$out/include/UniformTypeIdentifiers/module.modulemap"
printf '%s\n' '@_exported import UniformTypeIdentifiers' '@_exported import CoreFoundation' '@_exported import Foundation' \
  '@_exported import struct Foundation.UTType' '@_exported import struct Foundation.UTTagClass' > "$out/tmp/UniformTypes.swift"
build UniformTypeIdentifiers -import-underlying-module "$out/tmp/UniformTypes.swift"
printf '#!/bin/bash\nmapfile -t F < %q\nexec %q "${F[@]}" "$@"\n' "$out/flags" "$SWIFTC" > "$out/swiftc-os"; chmod +x "$out/swiftc-os"
SWIFTC=$(realpath "$out/swiftc-os") "$os/build.sh" "$out/include"
mv "$out"/include/lib*.so "$out/lib/"; rm "$out"/{swiftc-os,lock.o,proc.o,localized.o,main-loop.o,forwarding.o,AppleNames.o,AppleFiles.o,UserActivity.o,Plurals.o,Downloads.o,transform.o,breaks.o}
