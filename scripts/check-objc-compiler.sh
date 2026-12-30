#!/bin/bash
# Checks that the shared Swift code still builds with the compiler for Objective-C apps. Setup and the test apps use stock Swift, so
# they don't show it. Compiles Foundation and everything that goes into it, without optimizing, in a folder of its own.
#   scripts/check-objc-compiler.sh [.sim folder]
# Passes with a note while there is no compiler to check with. TAPSIM_OBJC_COMPILER=<sim-swift-x86_64.tar.xz> uses a file.
# Status: 0 fine or nothing to check with, 1 something doesn't compile, 2 the compiler couldn't be fetched.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); sim=$(realpath -m "${1:-$root/.sim}"); S=$sim/objc/sim-swift; out=$sim/objc/check
mkdir -p "$out"; exec 8> "$out/lock"; flock 8

if ! grep -q "^version='[^']" "$root/scripts/get-objc-compiler.sh" && [ -z "${TAPSIM_OBJC_COMPILER:-}" ] && [ ! -e "$S/.archive" ]; then
  echo "Not checked with the compiler for Objective-C: none is published yet"; exit 0
fi
[ "$(uname -s) $(uname -m)" = 'Linux x86_64' ] || { echo "Not checked with the compiler for Objective-C: it doesn't run on this machine"; exit 0; }
ICU_INCLUDE=${ICU_INCLUDE:-$sim/swift/usr/lib/swift}  # its headers come with stock Swift
[ -d "$ICU_INCLUDE/_foundation_unicode" ] || { echo "Not checked: run ./tapsim setup first, which brings Swift"; exit 2; }
"$root/scripts/get-objc-compiler.sh" --only-compiler "$sim" || { echo "Not checked: the compiler for Objective-C couldn't be fetched"; exit 2; }

# The files that overlay/build.sh reads
inputs=(compiler/overlay xcode-build/runtime/os frameworks/modules frameworks/Sources/{CLocalized,CoreFoundation,Darwin,MachO,UniformTypeIdentifiers,FoundationAdditions})
now=$( (cd "$root" && find "${inputs[@]}" -type f -print0 | sort -z | xargs -0 sha256sum; cat "$S/.archive") | sha256sum)
if [ "$(cat "$out/passed" 2> /dev/null)" = "$now" ]; then echo "Builds with the compiler for Objective-C (unchanged since the last check)"; exit 0; fi

start=$SECONDS; rm -rf "$out/overlay" "$out/passed"; mkdir -p "$out/overlay/lib"
cp -r "$S/overlay/essentials" "$out/overlay/"
cp "$S"/overlay/lib/{libswiftFoundationEssentials,libswiftFoundationInternationalization,lib_FoundationICU}.so "$out/overlay/lib/"
if SWIFTC=$S/bin/swiftc GNUSTEP_PREFIX=$S/gnustep ICU_INCLUDE=$ICU_INCLUDE EXTRA_FLAGS= OPTIMIZE=-Onone "$root/compiler/overlay/build.sh" "$out/overlay" > "$out/log" 2>&1; then
  rm -rf "$out/overlay"; echo "$now" > "$out/passed"
  echo "Builds with the compiler for Objective-C ($((SECONDS - start)) s)"; exit 0
fi
echo "Foundation no longer builds with the compiler for Objective-C, which apps with Objective-C code need."
# Some sources are copied before they are compiled. Name the file that somebody can edit.
errors=$(grep -aE '^[^ ]+:[0-9]+:[0-9]+: (fatal )?error:' "$out/log" | sort -u | while IFS= read -r line; do
  file=${line%%:*}; name=$(basename "$file")
  case $file in
    "$out"/overlay/tmp/types/CFOnlyTypes.swift) file="a part of frameworks/Sources/CoreFoundation/{Objects,Collections,Sources}.swift";;
    "$out"/overlay/tmp/types/Shared*) file=$(cd "$root" && find frameworks/Sources/{UniformTypeIdentifiers,FoundationAdditions} -name "${name#Shared}" | head -1);;
    "$out"/overlay/tmp/types/CF*) file=frameworks/Sources/CoreFoundation/${name#CF};;
    "$out"/overlay/tmp/SimDarwin.swift) file=frameworks/Sources/Darwin/Darwin.swift;;
    "$root"/*) file=$(realpath --relative-to="$root" "$file");;
  esac
  echo "  $file:${line#*:}"
done)
if [ -n "$errors" ]; then head -20 <<< "$errors"; else tail -20 "$out/log"; fi
echo "Code that only stock Swift needs goes between #if !SIM_OBJC_RUNTIME and #endif. The whole output is in $out/log"
exit 1
