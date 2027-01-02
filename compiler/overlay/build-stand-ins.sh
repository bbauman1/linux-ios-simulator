#!/bin/bash
# Stand-ins for libraries that exist only as binaries for Apple's systems, or that need Apple's kernel. They have a folder of their own, so that only apps which
# import them see them. Run it after build-swiftui.sh and build-frameworks.py.
# usage: SWIFTC=path GNUSTEP_PREFIX=dir UIKIT_LIB=dir overlay/build-stand-ins.sh OVERLAY_DIR
set -euo pipefail
here=$(dirname "$(realpath "$0")") out=$(realpath "$1"); inc="$out/stand-ins/include"; mapfile -t F < "$out/flags"
mkdir -p "$inc"
# They name libdispatch themselves, as an app without any use of it can't be linked otherwise.
for name in FirebaseAnalytics FirebaseCrashlytics GoogleCast; do
  cp -r "$here/$name/include/." "$inc/"
  clang -O2 -fPIC -shared -w -fobjc-arc -fobjc-runtime=gnustep-2.0 -fblocks -fexceptions -fobjc-exceptions -fconstant-string-class=NSConstantString -include dispatch/dispatch.h \
    -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NATIVE_OBJC_EXCEPTIONS -I "$inc" -I "$out/include" -I "$out/essentials" -I "$GNUSTEP_PREFIX/include" \
    "$here/$name/$name.m" -o "$out/lib/lib$name.so" -L "$GNUSTEP_PREFIX/lib" -Wl,--as-needed -ldispatch -Wl,-rpath,'$ORIGIN/../../gnustep/lib'
  [ -e "$here/$name/$name.swift" ] || continue  # Swift sees its headers
  "$SWIFTC" "${F[@]}" -O -wmo -swift-version 5 -suppress-warnings -parse-as-library -import-underlying-module -module-name "$name" -module-link-name "swift$name" \
    -Xcc -I -Xcc "$inc" -I "$inc" -emit-module -emit-module-path "$inc/$name.swiftmodule" -emit-library -o "$out/lib/libswift$name.so" -L "$out/lib" -L "$UIKIT_LIB" "$here/$name/$name.swift"
done
