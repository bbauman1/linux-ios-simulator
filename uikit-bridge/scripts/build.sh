#!/bin/bash
# Builds the Swift UIKit module and everything under it.
# usage: scripts/build.sh <build folder>     Result: <build folder>/lib, simrewrite and selectors.json
# Needs: Swift 6.3.3 (SWIFT_USR, default /opt/swift/usr), clang, cmake, ninja, the GNUstep runtime (GNUSTEP, made by
# uikit/scripts/setup-runtime.sh), frameworks/ built (FRAMEWORKS), and the built renderer and symbols (RENDERING, SYMBOLS: folders with include/ and lib/).
# Optional: a SwiftUI build (SWIFTUI), for Combine and UIHostingController.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd); root=$(dirname "$here")
mkdir -p "$1"; build=$(realpath "$1"); gen=$build/generated; stage=$build/headers; lib=$build/lib
swift=${SWIFT_USR:-/opt/swift/usr}; gnustep=${GNUSTEP:-/opt/openswift/gnustep}
rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}
mkdir -p "$gen" "$lib"

# The headers again, with Swift's names for them
rm -rf "$stage"; mkdir -p "$stage"
cp -r "$root"/uikit/include/{UIKit,QuartzCore,CoreGraphics} "$here"/include/* "$stage/"
# Apple's header has a type for these keys, and apps spell it out
sed -i 's/didFinishLaunchingWithOptions:(nullable NSDictionary \*)/didFinishLaunchingWithOptions:(nullable NSDictionary<UIApplicationLaunchOptionsKey, id> *)/; 0,/^NS_ASSUME_NONNULL_BEGIN/s//NS_ASSUME_NONNULL_BEGIN\ntypedef NSString *UIApplicationLaunchOptionsKey NS_TYPED_ENUM;/' "$stage/UIKit/UIApplication.h"
sed -i 's/) id availableDateRange/) NSDateInterval *availableDateRange/' "$stage/UIKit/UICalendarView.h"
python3 "$here/scripts/make-apinotes.py" "$stage" "$stage"
if [ ! -f "$gen/stamp" ] || [ -n "$(find "$root/uikit/include" "$here/include" "$here/scripts" -newer "$gen/stamp" -type f)" ]; then
  python3 "$here/scripts/generate.py" "$swift" "$stage" "$gnustep/include" "$gen" 2> >(grep -v GSConfig >&2)
  touch "$gen/stamp"
fi

# The other modules of frameworks/ are used as they are (ImageIO needs the CoreGraphics it was built with)
frameworks=${FRAMEWORKS:-/mnt/project-files/frameworks/lib}
(cd "$frameworks" && cp -ru $(ls | grep -v -E "CoreGraphics|ImageIO") "$lib/")

# Combine comes with the SwiftUI build, when there is one
swiftui=${SWIFTUI:-/mnt/project-files/swiftui/lib}
[ ! -f "$swiftui/libCombine.so" ] || cp -u "$swiftui"/Combine.swiftmodule "$swiftui"/libCombine.so "$lib/"

# CoreGraphics comes from frameworks/, with a way in for the contexts that UIKit draws with
cg=$build/CoreGraphics; mkdir -p "$cg"; cgpid=
export PATH=$swift/bin:$PATH
if [ ! -f "$lib/libCoreGraphics.so" ] || [ -n "$(find "$root/frameworks/Sources/CoreGraphics" "$here/Sources/CoreGraphics" "$0" -newer "$lib/libCoreGraphics.so")" ]; then
cp "$root"/frameworks/Sources/CoreGraphics/*.swift "$here"/Sources/CoreGraphics/*.swift "$cg/"
python3 - "$cg/Context.swift" <<'PY'
import sys
path = sys.argv[1]; text = open(path).read()
# Other modules read this class's fields by their place, so the new one goes behind them.
assert "    private let ref: OpaquePointer\n" in text and "    deinit {\n        release(ref)" in text
text = text.replace("    private let ref: OpaquePointer\n", "    let ref: OpaquePointer\n", 1)
text = text.replace("    deinit {\n        release(ref)", """    public private(set) var _simOwner: UnsafeMutableRawPointer?
    init(live ref: OpaquePointer, owner: UnsafeMutableRawPointer) {
        sr_retain(UnsafeMutableRawPointer(ref))
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        self.ref = ref; _simOwner = owner; colorSpace = space; width = 0; height = 0; bytesPerRow = 0; flip = .identity
        format = PixelFormat(space: space, info: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), bitsPerPixel: nil)!
        pixels = .allocate(byteCount: 1, alignment: 1); ownsPixels = true; isShared = false; lastSeen = Data()
    }
    deinit {
        release(ref)""", 1)
open(path, "w").write(text)
PY
swiftc -O -wmo -parse-as-library -swift-version 5 -emit-library -emit-module -module-name CoreGraphics -module-link-name CoreGraphics -I "$lib" -L "$lib" -Xlinker -rpath -Xlinker '$ORIGIN' \
  -emit-module-path "$lib/CoreGraphics.swiftmodule" -o "$lib/libCoreGraphics.so" -Xcc -fmodule-map-file="$rendering/include/module.modulemap" \
  -L "$rendering/lib" -Xlinker -rpath -Xlinker "$rendering/lib" "$cg"/*.swift &
cgpid=$!
fi

cmake -S "$here" -B "$build/objc" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_CXX_COMPILER=/usr/bin/clang++ \
  -DCMAKE_OBJC_COMPILER=/usr/bin/clang -DGNUSTEP_PREFIX="$gnustep" -DGENERATED="$gen" -DLIB="$lib" -DSIMRENDER_INCLUDE="$rendering/include" \
  -DSIMRENDER_LIBRARY="$rendering/lib/libsimrender.so" -DSIMSYMBOLS_DIR="$symbols" ${SIMLINK_DIR:+-DSIMLINK_DIR="$SIMLINK_DIR"} >/dev/null
ninja -C "$build/objc" SimObjC > "$build/objc.log" 2>&1 || { grep -v GSConfig "$build/objc.log" >&2; exit 1; }
[ -z "$cgpid" ] || wait $cgpid

# The tool that rewrites copies of an app's sources
host=$swift/lib/swift/host
if [ ! "$build/simrewrite" -nt "$here/Sources/simrewrite/main.swift" ]; then
  swiftc -O -swift-version 5 -I "$host" -L "$host" -lSwiftSyntax -lSwiftParser -Xlinker -rpath -Xlinker "$host" "$here/Sources/simrewrite/main.swift" -o "$build/simrewrite" &
  rewriter=$!
fi
cp "$gen/selectors.json" "$build/"

mkdir -p "$lib/SimObjC" && cp "$here"/Sources/SimObjC/include/* "$lib/SimObjC/"
flags=(-parse-as-library -swift-version 5 -I "$lib" -L "$lib" -Xlinker -rpath -Xlinker '$ORIGIN' -suppress-warnings)
swiftc ${UIKIT_OPT:--O} -wmo -num-threads 4 -emit-library -emit-module -module-name UIKit -module-link-name UIKit -emit-module-path "$lib/UIKit.swiftmodule" \
  -o "$lib/libUIKit.so" "${flags[@]}" -lSimObjC -Xlinker -rpath-link -Xlinker "$gnustep/lib" "$here"/Sources/UIKit/*.swift "$gen/Generated.swift"
[ -z "${rewriter:-}" ] || wait $rewriter

# SwiftUI, when there is a build of it, and the module that joins the two. `import SwiftUI` next to `import UIKit` brings it in.
if [ -f "$swiftui/libSwiftUI.so" ]; then
  cp -u "$swiftui"/SwiftUI.swiftmodule "$swiftui"/libSwiftUI.so "$lib/"
  host=$build/hosting; mkdir -p "$host" "$lib/SwiftUI.swiftcrossimport"
  printf 'version: 1\nmodules:\n- name: _SwiftUI_UIKit\n' > "$lib/SwiftUI.swiftcrossimport/UIKit.swiftoverlay"
  cp "$here"/Sources/SwiftUIHosting/*.swift "$host/"
  for f in Drawing TextEngine; do
    sed 's/^import Sim/@_implementationOnly import Sim/; s/private func draw(_ node: RenderNode, _ context/func draw(_ node: RenderNode, _ context/' "$root/swiftui/Sources/SimRenderHost/$f.swift" > "$host/$f.swift"
  done
  rm -rf "$host/rewritten"
  "$build/simrewrite" --selectors "$gen/selectors.json" --module _SwiftUI_UIKit --output "$host/rewritten" "$host"/{Host,Representable}*.swift
  mapfile -t sources < <(find "$host/rewritten" -name '*.swift'; for f in "$host"/*.swift; do [ -f "$host/rewritten$f" ] || echo "$f"; done)
  swiftc ${UIKIT_OPT:--O} -wmo -emit-library -emit-module -module-name _SwiftUI_UIKit -module-link-name _SwiftUI_UIKit -emit-module-path "$lib/_SwiftUI_UIKit.swiftmodule" \
    -o "$lib/lib_SwiftUI_UIKit.so" "${flags[@]}" -Xfrontend -disable-cross-import-overlays -enable-experimental-feature SymbolLinkageMarkers \
    -Xcc -fmodule-map-file="$rendering/include/module.modulemap" -Xcc -fmodule-map-file="$symbols/include/module.modulemap" \
    -L "$rendering/lib" -L "$symbols/lib" -lsimrender -lsimsymbols -Xlinker -rpath-link -Xlinker "$gnustep/lib" "${sources[@]}"
fi

# For simbuild (xcode-build/). Paths are relative to this file.
cat > "$build/toolchain.json" <<JSON
{
  "moduleSearchPaths": ["lib"],
  "modulePathsWhenImported": { "Darwin": ["lib/darwin/include"] },
  "librarySearchPaths": ["lib"],
  "runtimeLibraryPaths": ["$gnustep/lib", "$rendering/lib", "$symbols/lib"],
  "implicitImports": ["FoundationNetworking", "FoundationXML", "CoreFoundation"],
  "pluralStrings": false,
  "swiftFlags": ["-enable-experimental-feature", "SymbolLinkageMarkers", "-Xfrontend", "-enable-cross-import-overlays"],
  "sourceRewriter": ["\$(TOOLCHAIN_FILE_DIR)/simrewrite", "--selectors", "\$(TOOLCHAIN_FILE_DIR)/selectors.json"]
}
JSON
