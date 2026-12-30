#!/usr/bin/env bash
# Adds Swift's CoreGraphics, QuartzCore and UIKit to an overlay made by build.sh.
# usage: SWIFTC=path UIKIT_LIB=dir-with-libuikit overlay/build-uikit.sh OVERLAY_DIR
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); root=$here/../..; out=$1; inc=$out/include
rm -rf "$inc"/{UIKit,QuartzCore,CoreGraphics}; mkdir -p "$out/maps"
cp -r "$root"/uikit/include/{UIKit,QuartzCore,CoreGraphics} "$inc/"
cp "$root/uikit/include/SIMHost.h" "$inc/"
python3 -I "$root/uikit-bridge/scripts/make-apinotes.py" "$root/uikit/include" "$inc"
cp "$root/uikit-bridge/include/QuartzCore.apinotes" "$inc/"
python3 -I "$here/uikit-names.py" "$inc"
grep -q "^module UIKit" "$inc/module.modulemap" || cat "$root/uikit/include/module.modulemap" >> "$inc/module.modulemap"
mapfile -t F < "$out/flags"
build() { # module sources...
  local m=$1; shift
  "$SWIFTC" "${F[@]}" ${EXTRA_FLAGS:-} -O -parse-as-library -emit-library -emit-module -module-name "$m" \
    -module-link-name "swift$m" -emit-module-path "$inc/$m.swiftmodule" -L "$UIKIT_LIB" -lUIKit \
    -o "$out/lib/libswift$m.so" "$@"
}
build CoreGraphics "$here/CoreGraphics.swift"
G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
clang -fobjc-runtime=gnustep-2.0 -fblocks -fexceptions -fobjc-arc -fPIC -O2 -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 \
  -D_NATIVE_OBJC_EXCEPTIONS -fconstant-string-class=NSConstantString -I"$root/uikit/include" -isystem "$G/include" \
  -c "$root/uikit-bridge/Sources/SimObjC/Flow.m" -o "$out/maps/Flow.o"
build UIKit "$here"/UIKit/*.swift "$root"/uikit-bridge/Sources/UIKit/{DragDrop,MoreNames}.swift "$out/maps/Flow.o"
