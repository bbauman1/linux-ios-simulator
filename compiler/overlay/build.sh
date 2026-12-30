#!/usr/bin/env bash
# Builds the Swift halves of ObjectiveC and Foundation with our compiler.
# usage: SWIFTC=path GNUSTEP_PREFIX=path overlay/build.sh OUTPUT_DIR
# OUTPUT_DIR gets include/ (headers, module maps, .swiftmodule files) and lib/.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); out=$1; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
mkdir -p "$out/lib"
python3 -I "$here/make-foundation-headers.py" "$G/include" "$out/include"
python3 -I "$here/foundation-names.py" "$out/include"
cp "$here"/include/*.h "$here"/include/module.modulemap "$out/include/"
"$here/flags.sh" "$out" > "$out/flags"
mapfile -t F < "$out/flags"
build() { # module sources...
  local m=$1; shift
  "$SWIFTC" "${F[@]}" ${EXTRA_FLAGS:-} -O -parse-as-library -emit-library -emit-module -module-name "$m" -Xfrontend -disable-autolink-library -Xfrontend os \
    -module-link-name "swift$m" -emit-module-path "$out/include/$m.swiftmodule" \
    -o "$out/lib/libswift$m.so" "$@"
}
# Apple's Foundation comes with os_unfair_lock. Its header says to link os, which is built last because it needs Foundation.
os=$here/../../xcode-build/runtime/os
mkdir -p "$out/include/os"; cp "$os"/include/os/* "$out/include/os/"
clang -O2 -fPIC -I "$os/include" -c "$os/Sources/lock.c" -o "$out/lock.o"
# Plurals, lists and relative dates, from the ICU that FoundationInternationalization brings.
L=$here/../../frameworks/Sources/CLocalized
clang -O2 -fPIC -fvisibility=hidden -DSIM_GNUSTEP_FOUNDATION -I "${ICU_INCLUDE:-$(dirname "$SWIFTC")/../lib/swift}" -c "$L/localized.c" -o "$out/localized.o"
# Darwin sits in a folder of its own, because packages that also support Linux ask whether it exists. What it contains is in
# SimDarwin, which Foundation brings along: "import Foundation" is enough for the C library on Apple's systems.
D=$here/../../frameworks inc=$out/include/SimDarwin
mkdir -p "$inc" "$out/darwin/include" "$out/tmp"; cp -r "$D"/modules/darwin/include/{Darwin.h,libkern,mach,sys} "$inc/"
sed -i '/XATTR_CREATE\|XATTR_REPLACE/d' "$inc/Darwin.h" # As macros they would break glibc's own header, so Darwin/Files.swift has them.
printf 'module SimDarwin [system] {\n  header "Darwin.h"\n  header "statfs.h"\n}\n' > "$inc/module.modulemap"
cp "$here/Darwin/statfs.h" "$inc/"
clang -O2 -fPIC -I "$D/modules" -c "$D/Sources/Darwin/darwin.c" -o "$out/tmp/darwin.o"
clang -O2 -fPIC -c "$here/Darwin/stat.c" -o "$out/tmp/stat.o"
sed 's/@_exported import Darwin/@_exported import SimDarwin/' "$D/Sources/Darwin/Darwin.swift" > "$out/tmp/SimDarwin.swift"
build SimDarwin -import-underlying-module "$out/tmp/SimDarwin.swift" "$here"/Darwin/*.swift "$out"/tmp/{darwin,stat}.o
sed -e 's/header "Darwin.h"/header "empty.h"/' -e '/link "Darwin"/d' "$D/modules/darwin/include/module.modulemap" > "$out/darwin/include/module.modulemap"
: > "$out/darwin/include/empty.h"; printf '@_exported import %s\n' Darwin SimDarwin > "$out/tmp/Darwin.swift"
"$SWIFTC" "${F[@]}" -parse-as-library -import-underlying-module -module-name Darwin -emit-module -emit-module-path "$out/darwin/include/Darwin.swiftmodule" -I "$out/darwin/include" "$out/tmp/Darwin.swift"
build ObjectiveC "$here/ObjectiveC.swift"
build CoreFoundation "$here"/CoreFoundation/*.swift
build Foundation -enable-bare-slash-regex "$here"/Foundation/{,corelibs/}*.swift \
  "$here/../../frameworks/Sources/FoundationAdditions"/{Localization,Markdown,ICU}.swift -Xcc "-fmodule-map-file=$L/module.modulemap" -l_FoundationICU "$out/localized.o" "$out/lock.o"
printf '#!/bin/bash\nmapfile -t F < %q\nexec %q "${F[@]}" "$@"\n' "$out/flags" "$SWIFTC" > "$out/swiftc-os"; chmod +x "$out/swiftc-os"
SWIFTC=$(realpath "$out/swiftc-os") "$os/build.sh" "$out/include"
mv "$out"/include/lib*.so "$out/lib/"; rm "$out"/{swiftc-os,lock.o,localized.o}
