#!/usr/bin/env bash
# Adds Swift's CoreGraphics, QuartzCore and UIKit to an overlay made by build.sh.
# usage: SWIFTC=path UIKIT_LIB=dir-with-libuikit RENDERING=dir overlay/build-uikit.sh OVERLAY_DIR
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); root=$here/../..; out=$1; inc=$out/include
rm -rf "$inc"/{UIKit,QuartzCore,CoreGraphics}; mkdir -p "$out/maps"
cp -r "$root"/uikit/include/{UIKit,QuartzCore,CoreGraphics} "$inc/"
cp "$root/uikit/include/SIMHost.h" "$inc/"
python3 -I "$root/uikit-bridge/scripts/make-apinotes.py" "$root/uikit/include" "$inc"
cp "$root/uikit-bridge/include/QuartzCore.apinotes" "$inc/"
python3 -I "$here/uikit-names.py" "$inc"
sed -i -E '/^module (CoreGraphics|QuartzCore) /d; /^module UIKit /,/^}/d' "$inc/module.modulemap"; cat "$root/uikit/include/module.modulemap" >> "$inc/module.modulemap"
mapfile -t F < "$out/flags"
build() { # module sources...
  local m=$1; shift
  "$SWIFTC" "${F[@]}" ${EXTRA_FLAGS:-} ${OPTIMIZE:--O} -j "${JOBS:-4}" -parse-as-library -emit-library -emit-module -module-name "$m" \
    -module-link-name "swift$m" -emit-module-path "$inc/$m.swiftmodule" -L "$UIKIT_LIB" -lUIKit \
    -o "$out/lib/libswift$m.so" "$@"
}
# Fonts, PDF files and image files come from frameworks/. PDFium reads the PDF files; its script fetches it.
fw=$root/frameworks; pdfium=$("$fw/scripts/pdfium.sh"); cp "$pdfium/lib/libpdfium.so" "$out/lib/"
clang -O2 -fPIC -shared -I "$pdfium/include" -I "$fw/Sources/CPDF" "$fw"/Sources/CPDF/*.c -o "$out/lib/libCPDF.so" -Wl,-rpath,'$ORIGIN' -ldl -lpthread -lm
rm -rf "$out/maps/shared"; mkdir -p "$out/maps/shared"; python3 -I "$here/coregraphics-shared.py" "$out/maps/shared"
cg=("$here/CoreGraphics.swift" "$here"/CoreGraphics/*.swift "$fw"/Sources/CoreGraphics/{DataProviders,Font,GlyphNames,Encoding,PDF,PDFObjects,PDFWriting}.swift "$out"/maps/shared/*.swift)
if [ -n "${C_CORE_FOUNDATION:-}" ]; then # see build.sh: CFData and the like aren't names for Foundation's classes then
  rm -rf "$out/maps/cg"; mkdir -p "$out/maps/cg"
  for f in "${cg[@]}"; do sed -E 's/\bCF(Array|Data|String|URL)\b/NS\1/g' "$f" > "$out/maps/cg/$(basename "$f")"; done
  cg=("$out"/maps/cg/*.swift)
fi
build CoreGraphics -D SIM_OBJC_RUNTIME -suppress-warnings "${cg[@]}" \
  -Xcc -fmodule-map-file="$fw/Sources/CPDF/module.modulemap" -Xcc -fmodule-map-file="$root/rendering/include/module.modulemap" -Xfrontend -disable-autolink-library -Xfrontend simrender
# UIKit brings Core Image, Image I/O, Core Text and notifications along, as on iOS.
OPT=${OPTIMIZE:--O} "$here/build-frameworks.py" "$out" uikit
G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
clang -fobjc-runtime=gnustep-2.0 -fblocks -fexceptions -fobjc-arc -fPIC -O2 -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 \
  -D_NATIVE_OBJC_EXCEPTIONS -fconstant-string-class=NSConstantString -I"$root/uikit/include" -isystem "$G/include" \
  -c "$root/uikit-bridge/Sources/SimObjC/Flow.m" -o "$out/maps/Flow.o"
# The framework classes that apps watch, such as AVPlayer, tell their watchers themselves. Observing.swift needs Combine.
[ -e "$inc/Combine.swiftmodule" ] || build Combine -wmo -swift-version 5 -suppress-warnings $(find "$root/swiftui/Sources/Combine" -name "*.swift" | sort)
build _CombineNames "$root/swiftui/Sources/_CombineNames/Names.swift" # what apps see without importing Combine
sed 's/_SIMObject/NSObject/; s/_tellObserver(observer, path, object, change, context)/observer.observeValue(forKeyPath: path, of: object, change: change, context: context)/' "$root/uikit-bridge/Sources/UIKit/Observing.swift" > "$out/maps/Observing.swift"
build DeveloperToolsSupport -wmo -swift-version 5 -suppress-warnings "$root"/swiftui/Sources/DeveloperToolsSupport/*.swift
sed '/ColorLiteral/d; /ImageLiteral/d; /UICornerRadius/d' "$root/uikit-bridge/Sources/UIKit/Resources.swift" > "$out/maps/Resources.swift"
build Symbols -wmo -swift-version 5 -suppress-warnings "$fw"/Sources/Symbols/*.swift
sed '/^import SimObjC$/d' "$root/uikit-bridge/Sources/UIKit/Traits.swift" > "$out/maps/Traits.swift"
sed '/^import SimObjC$/d; s/: _SIMObject,/: NSObject,/' "$root/uikit-bridge/Sources/UIKit/TextSearching.swift" > "$out/maps/TextSearching.swift"
sed '/^import SimObjC$/d' "$root/uikit-bridge/Sources/UIKit/Detection.swift" > "$out/maps/Detection.swift"
sed '/^import FoundationAdditions$/d' "$root/uikit-bridge/Sources/UIKit/Commands.swift" > "$out/maps/Commands.swift"
# A notification reaches those who listen for a message of its name by itself here.
sed '/^\/\/\/ Swift.s Foundation for Linux/,/^}$/d' "$root/uikit-bridge/Sources/UIKit/Messages.swift" > "$out/maps/Messages.swift"
build UIKit "$here"/UIKit/*.swift "$root"/uikit-bridge/Sources/UIKit/{CoreText,DragDrop,ModelTracking,MoreNames,OldNames,Previews,Scribble,SymbolEffects,TextItem,WritingTools}.swift "$out"/maps/{Observing,Traits,Commands,Resources,Messages,TextSearching,Detection}.swift "$out/maps/Flow.o"
# The compiler leaves a module's file alone when only the C headers behind it changed. Its date tells simbuild to build apps again.
touch "$inc/UIKit.swiftmodule"
