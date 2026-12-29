#!/usr/bin/env bash
# Builds FoundationEssentials (Swift's own Data, Date, URL...) from swift-foundation with our compiler.
# usage: SWIFTC=path ICU=stock-swift/usr/lib/swift MACROS=dir-with-libFoundationMacros.so overlay/build-essentials.sh SOURCES OVERLAY_DIR
# SOURCES holds swift-foundation (release/6.3, with ../patches/swift-foundation.patch and ../../frameworks/patches/swift-foundation-locale.patch), swift-collections (1.1.4) and swift-corelibs-libdispatch.
# The result doesn't depend on Foundation, so it needs building once. Run build.sh after it.
set -euo pipefail
src=$(realpath "$1"); mkdir -p "$2/essentials" "$2/lib" "$2/obj"; out=$(realpath "$2"); inc=$out/essentials # apart from include/, which build.sh rewrites
f=$src/swift-foundation/Sources c=$src/swift-collections/Sources
here=$(cd "$(dirname "$0")" && pwd); cp -r "$here/include/_FoundationTypes" "$inc/"
rm -rf "$inc/_FoundationCShims"; cp -r "$f/_FoundationCShims/include" "$inc/_FoundationCShims"
S=("$SWIFTC" -Xfrontend -enable-objc-interop -O -wmo -parse-as-library -swift-version 5 -I "$inc")
objects=()
for s in "$f"/_FoundationCShims/*.c; do
  o=$out/obj/$(basename "$s").o; clang -O2 -fPIC -D_GNU_SOURCE -I"$inc/_FoundationCShims" -c "$s" -o "$o"; objects+=("$o")
done
module() { # name sources-folder flags...
  local m=$1 d=$2; shift 2
  # Whatever comes after a rebuilt module was compiled against the old one.
  if [ -z "${REBUILD:-}${changed:-}" ] && [ "$m" != "${ONLY:-FoundationEssentials}" ] && [ -f "$out/obj/$m.o" ] && [ -f "$inc/$m.swiftmodule" ]; then objects+=("$out/obj/$m.o"); return; fi
  changed=1; mapfile -t files < <(find "$d" -name '*.swift' | sort)
  "${S[@]}" "$@" -module-name "$m" -emit-module -emit-module-path "$inc/$m.swiftmodule" -emit-object "${files[@]}" -o "$out/obj/$m.o"
  objects+=("$out/obj/$m.o")
}
module InternalCollectionsUtilities "$c/InternalCollectionsUtilities" &&
module _RopeModule "$c/RopeModule" && module OrderedCollections "$c/OrderedCollections" &&
module DequeModule "$c/DequeModule"
A=()
for v in 0.1 0.2 0.3 0.4 6.0.2 6.1 6.2 6.3; do for n in FoundationPreview FoundationPredicate FoundationPredicateRegex; do
  A+=(-Xfrontend -enable-experimental-feature -Xfrontend "AvailabilityMacro=$n $v:macOS 15, iOS 18, tvOS 18, watchOS 11")
done; done
E=()
for e in ImportMacroAliases VariadicGenerics LifetimeDependence AddressableTypes AllowUnsafeAttribute BuiltinModule AccessLevelOnImport; do
  E+=(-enable-experimental-feature "$e")
done
module FoundationEssentials "$f/FoundationEssentials" "${A[@]}" -plugin-path "$MACROS" -package-name SwiftFoundation \
  -enable-upcoming-feature InferSendableFromCaptures -enable-upcoming-feature MemberImportVisibility "${E[@]}" -Xcc -D_GNU_SOURCE
link() { # library objects...
  local l=$1; shift
  "$SWIFTC" -emit-library -Xfrontend -disable-autolink-framework "$@" -L "$G/lib" -L "$out/lib" -Xlinker -rpath -Xlinker "\$ORIGIN" \
    -Xlinker -rpath -Xlinker "$G/lib" -o "$out/lib/libswift$l.so"
}
G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
link FoundationEssentials "${objects[@]}"

# Time zones, locales, calendars and formatting. ICU itself is plain C, so stock Swift's copy will do.
cp -r "$ICU/_foundation_unicode" "$inc/"; cp "$ICU/linux/lib_FoundationICU.so" "$out/lib/"
objects=()
module FoundationInternationalization "$f/FoundationInternationalization" "${A[@]}" -plugin-path "$MACROS" -package-name SwiftFoundation \
  -enable-upcoming-feature InferSendableFromCaptures -enable-upcoming-feature MemberImportVisibility "${E[@]}"
link FoundationInternationalization "${objects[@]}" -lswiftFoundationEssentials -l_FoundationICU

# Dispatch. Its shims assume that queues are Objective-C objects whenever the language is Objective-C, which isn't so on Linux.
d=$src/swift-corelibs-libdispatch/src/swift
rm -rf "$out/obj/shims"; cp -r "$d/shims" "$out/obj/shims"; sed -i 's/^#ifdef __OBJC__/#if 0/' "$out/obj/shims/DispatchOverlayShims.h"
"$SWIFTC" -Xfrontend -enable-objc-interop -O -wmo -parse-as-library -swift-version 5 -emit-library -emit-module -module-name Dispatch \
  -module-link-name swiftDispatch -emit-module-path "$inc/Dispatch.swiftmodule" -o "$out/lib/libswiftDispatch.so" \
  -I "$G/include" -Xcc -fblocks -I "$out/obj/shims" "$d"/*.swift -L "$G/lib" -Xlinker -rpath -Xlinker "$G/lib" -ldispatch -lBlocksRuntime
