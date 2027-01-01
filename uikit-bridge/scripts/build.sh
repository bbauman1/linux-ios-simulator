#!/bin/bash
# Builds the Swift UIKit module and everything under it.
# usage: scripts/build.sh <build folder>     Result: <build folder>/lib, simrewrite and selectors.json
# Needs: Swift 6.4.4 (SWIFT_USR, default /opt/swift/usr), clang, cmake, ninja, the GNUstep runtime (GNUSTEP, made by
# uikit/scripts/setup-runtime.sh), frameworks/ built (FRAMEWORKS), and the built renderer and symbols (RENDERING, SYMBOLS: folders with include/ and lib/).
# Also a SwiftUI build (SWIFTUI), for Combine and UIHostingController. Its Combine has to be there; the rest is optional.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd); root=$(dirname "$here")
mkdir -p "$1"; build=$(realpath "$1"); gen=$build/generated; stage=$build/headers; lib=$build/lib
swift=${SWIFT_USR:-/opt/swift/usr}; gnustep=${GNUSTEP:-/opt/openswift/gnustep}
rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}
mkdir -p "$gen" "$lib"

# The headers again, with Swift's names for them
rm -rf "$stage"; mkdir -p "$stage"
cp -r "$root"/uikit/include/{UIKit,QuartzCore,CoreGraphics} "$here"/include/* "$stage/"
sed -i 's/) id availableDateRange/) NSDateInterval *availableDateRange/' "$stage/UIKit/UICalendarView.h"
# In Swift an override can't have a looser type than the original
sed -i 's/(null_resettable, nonatomic, copy) NSArray<NSTextTab/(nonatomic, copy) NSArray<NSTextTab/' "$stage/UIKit/NSText.h"
python3 "$here/scripts/make-apinotes.py" "$stage" "$stage"
if [ ! -f "$gen/stamp" ] || [ -n "$(find "$root/uikit/include" "$here/include" "$here/scripts" "$here/Sources/UIKit/OldNames.swift" -newer "$gen/stamp" -type f)" ]; then
  python3 "$here/scripts/generate.py" "$swift" "$stage" "$gnustep/include" "$gen" 2> >(grep -v GSConfig >&2)
  touch "$gen/stamp"
fi

# CoreGraphics and the other system modules
cp -ru "${FRAMEWORKS:-/mnt/project-files/frameworks/lib}"/* "$lib/"
mkdir -p "$lib/shadow" && cp "$here"/Sources/ExtensionHost/ExtensionHost.swift "$lib/shadow/"  # simbuild compiles it into extensions
swiftui=${SWIFTUI:-/mnt/project-files/swiftui/lib}
# ImageResource and ColorResource, and Combine. The folder may have no SwiftUI yet.
for f in DeveloperToolsSupport.swiftmodule libDeveloperToolsSupport.so Combine.swiftmodule _CombineNames.swiftmodule libCombine.so; do [ ! -f "$swiftui/$f" ] || cmp -s "$swiftui/$f" "$lib/$f" || cp "$swiftui/$f" "$lib/"; done

export PATH=$swift/bin:$PATH
cmake -S "$here" -B "$build/objc" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_CXX_COMPILER=/usr/bin/clang++ \
  -DCMAKE_OBJC_COMPILER=/usr/bin/clang -DGNUSTEP_PREFIX="$gnustep" -DGENERATED="$gen" -DLIB="$lib" -DSIMRENDER_INCLUDE="$rendering/include" \
  -DSIMRENDER_LIBRARY="$rendering/lib/libsimrender.so" -DSIMSYMBOLS_DIR="$symbols" ${SIMLINK_DIR:+-DSIMLINK_DIR="$SIMLINK_DIR"} >/dev/null
ninja -C "$build/objc" SimObjC > "$build/objc.log" 2>&1 || { grep -v GSConfig "$build/objc.log" >&2; exit 1; }

# The tool that rewrites copies of an app's sources
host=$swift/lib/swift/host
if [ ! "$build/simrewrite" -nt "$here/Sources/simrewrite/main.swift" ]; then
  swiftc ${SWIFT_OPT:--O} -swift-version 5 -I "$host" -L "$host" -lSwiftSyntax -lSwiftParser -Xlinker -rpath -Xlinker "$host" "$here/Sources/simrewrite/main.swift" -o "$build/simrewrite" &
  rewriter=$!
fi
cp "$gen/selectors.json" "$build/"

mkdir -p "$lib/SimObjC" && cp "$here"/Sources/SimObjC/include/* "$lib/SimObjC/"
flags=(-parse-as-library -swift-version 5 -I "$lib" -L "$lib" -Xlinker -rpath -Xlinker '$ORIGIN' -suppress-warnings)
# Not as a whole module, which would use one core for minutes. Swift gives each core a run of files in the order of the list, so
# order-files.py spreads the large ones. The map keeps object files apart: without it Swift 6.4.4 loses some of them.
objects=$build/objects; rm -rf "$objects"; mkdir -p "$objects"; jobs=$(nproc)
python3 -I "$here/scripts/order-files.py" "$jobs" "$objects" "$here"/Sources/UIKit/*.swift "$gen"/Generated*.swift > "$objects/files"
mapfile -t sources < "$objects/files"
swiftc ${UIKIT_OPT:-${SWIFT_OPT:--O}} -no-whole-module-optimization -enable-batch-mode -j "$jobs" -output-file-map "$objects/map.json" -emit-library -emit-module -module-name UIKit -module-link-name UIKit -emit-module-path "$lib/UIKit.swiftmodule" \
  -o "$lib/libUIKit.so" "${flags[@]}" -lSimObjC -Xlinker -rpath-link -Xlinker "$gnustep/lib" "${sources[@]}"
[ -z "${rewriter:-}" ] || wait $rewriter

# With a SwiftUI build at hand, also the module that joins the two. build-hosting.sh can also run by itself later.
[ ! -f "$swiftui/libSwiftUI.so" ] || SWIFTUI=$swiftui "$here/scripts/build-hosting.sh" "$build"
# The modules of frameworks/ that need UIKit, such as AuthenticationServices
GNUSTEP=$gnustep "$root/frameworks/scripts/build-on-uikit.sh" "$build"

# For simbuild (xcode-build/). Paths are relative to this file, except in flags.
cat > "$build/toolchain.json" <<JSON
{
  "moduleSearchPaths": ["lib"],
  "modulePathsWhenImported": { "Darwin": ["lib/darwin/include"] },
  "librarySearchPaths": ["lib"],
  "runtimeLibraryPaths": ["$gnustep/lib", "$rendering/lib", "$symbols/lib"],
  "implicitImports": ["FoundationNetworking", "FoundationXML", "CoreFoundation"],
  "pluralStrings": false,
  "swiftFlags": ["-enable-experimental-feature", "SymbolLinkageMarkers", "-Xfrontend", "-enable-cross-import-overlays", "-plugin-path", "$lib/plugins"],
  "sourceRewriter": ["\$(TOOLCHAIN_FILE_DIR)/simrewrite", "--selectors", "\$(TOOLCHAIN_FILE_DIR)/selectors.json"]
}
JSON
