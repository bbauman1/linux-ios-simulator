#!/usr/bin/env bash
# Packs the compiler, runtimes and Swift overlay into one archive that runs from any folder.
# usage: SWIFT_BUILD=build-dir BOOTSTRAP=usr-dir SOURCES=dir ESSENTIALS=dir compiler/package.sh OUTPUT.tar.xz
#   SWIFT_BUILD  the Swift build folder (has bin/swift-frontend and lib/swift)
#   BOOTSTRAP    usr folder of the stock Swift that built it; the compiler itself runs on those libraries
#   SOURCES      folder holding gnustep-src and swift-projects, for their licenses
#   ESSENTIALS   folder that overlay/build-essentials.sh wrote to
# Needs patchelf, strip, clang and lld.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); B=$SWIFT_BUILD; S=$BOOTSTRAP; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
out=$(realpath -m "$1"); tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; P=$tmp/sim-swift; L=$P/usr/lib/swift
mkdir -p "$P/bin" "$P/usr/bin" "$L/host/compiler" "$P/usr/lib/host-runtime" "$P/licenses"

cp "$B/bin/swift-frontend" "$P/usr/bin/"
for t in swift swiftc swift-autolink-extract swift-symbolgraph-extract swift-api-digester; do ln -s swift-frontend "$P/usr/bin/$t"; done
cp "$B/bin/swift-demangle" "$P/usr/bin/"
for d in apinotes clang embedded migrator shims swiftToCxx linux; do cp -rL "$B/lib/swift/$d" "$L/$d"; done
cp "$B"/lib/swift/host/compiler/*.so "$L/host/compiler/"
cp "$B"/lib/swift/host/*.so "$L/host/"
mkdir -p "$L/host/plugins"; cp "$B"/lib/swift/host/plugins/*.so "$L/host/plugins/"
# FoundationEssentials' macros (#Predicate) come from stock Swift.
cp "$S/lib/swift/host/plugins/libFoundationMacros.so" "$L/host/plugins/"
# The macros of SwiftUI and of the modules that overlay/build-frameworks.py makes. The compiler has swift-syntax loaded already.
macros() {
  "$S/bin/swiftc" -O -wmo -parse-as-library -swift-version 5 -module-name "$1Macros" -emit-library -o "$L/host/plugins/lib$1Macros.so" \
    -I "$S/lib/swift/host" -L "$S/lib/swift/host" -lSwiftSyntax -lSwiftSyntaxMacros -lSwiftSyntaxBuilder -lSwiftDiagnostics -no-toolchain-stdlib-rpath -Xlinker --as-needed \
    -disable-implicit-concurrency-module-import -Xfrontend -disable-implicit-string-processing-module-import "$here/../$2/Sources/$1Macros"/*.swift
}
macros SwiftUI swiftui
for m in SwiftData TipKit FoundationModels AppIntents; do macros $m frameworks; done
for l in swiftCore swift_Concurrency swiftGlibc swift_Builtin_float swift_StringProcessing swift_RegexParser swiftSwiftOnoneSupport swiftSynchronization dispatch BlocksRuntime; do
  cp "$S/lib/swift/linux/lib$l.so" "$P/usr/lib/host-runtime/"
done
mkdir -p "$P/gnustep"; cp -a "$G"/{lib,include} "$P/gnustep/"
# With objc-frameworks/ on the path this include would find ours, which needs Core Graphics, which needs Foundation.
sed -i 's|__has_include(<CoreFoundation/CoreFoundation.h>)|0|' "$P/gnustep/include/Foundation/Foundation.h"

# Swift's own libdispatch has no Objective-C objects, so everything has to load the other one.
for d in "$L/linux" "$L/linux/x86_64"; do [ ! -e "$d/libdispatch.so" ] || ln -sf "$(realpath --relative-to="$d" "$P/gnustep/lib")/libdispatch.so" "$d/libdispatch.so"; done

# Every library finds its neighbours relative to itself, never through this machine's folders.
rp() { local r=$1; shift; for f in "$@"; do [ -L "$f" ] || { chmod u+w "$f"; patchelf $kind --set-rpath "$r" "$f"; }; done; }
# The compiler needs stock Swift's libraries, and apps need ours. --force-rpath makes the compiler find
# its own even when LD_LIBRARY_PATH points at the apps' copies, which would crash it.
kind=--force-rpath
rp '$ORIGIN' "$P"/usr/lib/host-runtime/*.so
rp '$ORIGIN/../lib/host-runtime:$ORIGIN/../lib/swift/host/compiler' "$P/usr/bin/swift-frontend" "$P/usr/bin/swift-demangle"
rp '$ORIGIN:$ORIGIN/../../../host-runtime' "$L"/host/compiler/*.so
rp '$ORIGIN:$ORIGIN/../../host-runtime' "$L"/host/*.so
rp '$ORIGIN/..:$ORIGIN/../../../host-runtime' "$L"/host/plugins/*.so
kind=
for d in "$L/linux" "$L/linux/x86_64"; do
  up=$(realpath --relative-to="$d" "$P/gnustep/lib"); rp "\$ORIGIN:\$ORIGIN/$up" "$d"/*.so
done
rp '$ORIGIN' "$P"/gnustep/lib/lib*.so*
find "$P" -name '*.so*' -type f -exec strip --strip-unneeded {} +; strip "$P/usr/bin/swift-frontend" "$P/usr/bin/swift-demangle"

cat > "$P/bin/swiftc" <<'W'
#!/usr/bin/env bash
root=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
exec "$root/usr/bin/swiftc" -resource-dir "$root/usr/lib/swift" -use-ld=lld "$@"
W
cp "$here/overlay/flags.sh" "$P/bin/overlay-flags.sh"
cat > "$P/setup.sh" <<'W'
#!/usr/bin/env bash
# Run once after unpacking or moving: writes overlay/flags for this folder and checks what the system must provide.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
GNUSTEP_PREFIX=$root/gnustep "$root/bin/overlay-flags.sh" "$root/overlay" > "$root/overlay/flags"
missing=$( { ldd "$root/usr/bin/swift-frontend"; ldd "$root/gnustep/lib/libgnustep-base.so"; } | awk '/not found/{print $1}' | sort -u)
for t in clang ld.lld; do command -v "$t" > /dev/null || missing+=" $t"; done
[ -z "$missing" ] || { echo "missing: $missing"; echo "install the Ubuntu packages listed in README.md"; exit 1; }
echo "ready: $root/bin/swiftc"
W
chmod +x "$P"/bin/* "$P/setup.sh"
# The compiler's own build leaves RegexBuilder out.
"$here/build-regexbuilder.sh" "$SOURCES/swift-projects/swift-experimental-string-processing" "$P/bin/swiftc" "$L/linux" "$P/gnustep/lib"
rp '$ORIGIN:$ORIGIN/../../../../gnustep/lib' "$L/linux/libswiftRegexBuilder.so"
mkdir -p "$P/overlay/lib"; cp -r "$ESSENTIALS/essentials" "$P/overlay/"
for l in FoundationEssentials FoundationInternationalization; do cp "$ESSENTIALS/lib/libswift$l.so" "$P/overlay/lib/"; done
cp "$ESSENTIALS/lib/lib_FoundationICU.so" "$P/overlay/lib/"
ICU_INCLUDE=$S/lib/swift SWIFTC=$P/bin/swiftc GNUSTEP_PREFIX=$P/gnustep "$here/overlay/build.sh" "$P/overlay"
mapfile -t F < "$P/overlay/flags"
find "$here/../swiftui/Sources/Combine" -name '*.swift' -print0 | xargs -0 "$P/bin/swiftc" "${F[@]}" -O -parse-as-library -emit-library -emit-module \
  -module-name Combine -module-link-name swiftCombine -emit-module-path "$P/overlay/include/Combine.swiftmodule" -o "$P/overlay/lib/libswiftCombine.so"
SWIFTC=$P/bin/swiftc "$here/overlay/build-coredata.sh" "$P/overlay"
rp '$ORIGIN:$ORIGIN/../../gnustep/lib:$ORIGIN/../../usr/lib/swift/linux' "$P"/overlay/lib/*.so
rm "$P/overlay/flags"
# A library with a missing symbol builds without complaint and then breaks every app that loads it.
for f in "$L"/linux/*.so "$P"/overlay/lib/*.so; do
  bad=$(ldd -r "$f" 2>&1 | grep -E "undefined symbol|not found" || true); [ -z "$bad" ] || { echo "$f: $bad"; exit 1; }
done
for x in GNUstep-base:$SOURCES/gnustep-src/libs-base/COPYING.LIB GNUstep-corebase:$SOURCES/gnustep-src/libs-corebase/COPYING.LIB \
  LLVM:$SOURCES/swift-projects/llvm-project/LICENSE.TXT libdispatch:$SOURCES/swift-projects/swift-corelibs-libdispatch/LICENSE \
  BlocksRuntime:$SOURCES/swift-projects/swift-corelibs-blocksruntime/LICENSE swift-syntax:$SOURCES/swift-projects/swift-syntax/LICENSE.txt \
  swift-collections:$SOURCES/swift-projects/swift-collections/LICENSE.txt \
  swift-foundation:$SOURCES/swift-projects/swift-foundation/LICENSE.md swift-experimental-string-processing:$SOURCES/swift-projects/swift-experimental-string-processing/LICENSE.txt; do
  # Core Base is only there on machines that still build it; nothing in the package comes from it then.
  case $x in GNUstep-corebase:*) [ -e "${x#*:}" ] || continue;; esac
  cp "${x#*:}" "$P/licenses/LICENSE-${x%%:*}.txt"; done
cp "$here"/../licenses/{swift-foundation-icu,icu,opencombine}.txt "$P/licenses/"
cp "$here/package-readme.md" "$P/README.md"; cp "$here"/patches/LICENSE* "$P/licenses/"
git -C "$here" rev-parse HEAD > "$P/VERSION"
mkdir -p "$(dirname "$out")"
tar -C "$tmp" --owner=0 --group=0 -c sim-swift | xz -T0 -3 > "$out"
ls -lh "$out"
