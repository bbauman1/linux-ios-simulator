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
  "$SWIFTC" "${F[@]}" ${EXTRA_FLAGS:-} -O -parse-as-library -emit-library -emit-module -module-name "$m" \
    -module-link-name "swift$m" -emit-module-path "$out/include/$m.swiftmodule" \
    -o "$out/lib/libswift$m.so" "$@"
}
# Apple's Foundation comes with os_unfair_lock. Its header says to link os, which is built last because it needs Foundation.
os=$here/../../xcode-build/runtime/os
mkdir -p "$out/include/os"; cp "$os"/include/os/* "$out/include/os/"
clang -O2 -fPIC -I "$os/include" -c "$os/Sources/lock.c" -o "$out/lock.o"
# Plurals, lists and relative dates, from the ICU that FoundationInternationalization brings.
L=$here/../../frameworks/Sources/CLocalized
clang -O2 -fPIC -fvisibility=hidden -I "${ICU_INCLUDE:-$(dirname "$SWIFTC")/../lib/swift}" -c "$L/localized.c" -o "$out/localized.o"
build ObjectiveC "$here/ObjectiveC.swift"
build CoreFoundation "$here"/CoreFoundation/*.swift
build Foundation -enable-bare-slash-regex -Xfrontend -disable-autolink-library -Xfrontend os "$here"/Foundation/{,corelibs/}*.swift \
  "$here/../../frameworks/Sources/FoundationAdditions"/{Localization,Markdown,ICU}.swift -Xcc "-fmodule-map-file=$L/module.modulemap" -l_FoundationICU "$out/localized.o" "$out/lock.o"
printf '#!/bin/bash\nmapfile -t F < %q\nexec %q "${F[@]}" "$@"\n' "$out/flags" "$SWIFTC" > "$out/swiftc-os"; chmod +x "$out/swiftc-os"
SWIFTC=$(realpath "$out/swiftc-os") "$os/build.sh" "$out/include"
mv "$out"/include/lib*.so "$out/lib/"; rm "$out"/{swiftc-os,lock.o,localized.o}
# Darwin sits in a folder of its own, because packages that also support Linux ask whether it exists.
D=$here/../../frameworks
mkdir -p "$out/darwin/include"; cp -r "$D"/modules/darwin/include/* "$out/darwin/include/"
clang -O2 -fPIC -I "$D/modules" -c "$D/Sources/Darwin/darwin.c" -o "$out/darwin.o"
"$SWIFTC" "${F[@]}" -O -parse-as-library -import-underlying-module -module-name Darwin -module-link-name Darwin -emit-library -emit-module \
  -emit-module-path "$out/darwin/include/Darwin.swiftmodule" -o "$out/lib/libDarwin.so" -Xlinker -soname=libDarwin.so -I "$out/darwin/include" "$D/Sources/Darwin/Darwin.swift" "$out/darwin.o"
rm "$out/darwin.o"
