#!/usr/bin/env bash
# Runs the Swift tests: usage SWIFTC=path SWIFT_LIB=dir-with-libswiftCore tests/swift.sh OVERLAY_DIR
# OVERLAY_DIR comes from overlay/build.sh.
set -euo pipefail
ov=$(realpath "$1"); cd "$(dirname "$0")"; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}; O=$(mktemp -d); trap 'rm -rf "$O"' EXIT
mapfile -t F < "$ov/flags"; export LD_LIBRARY_PATH=$SWIFT_LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
quiet() { "$@" > "$O/log" 2>&1 || { grep -E "error|undefined" "$O/log"; exit 1; }; }
for t in interop_basic interop_foundation interop_apps interop_files; do
  echo "== $t"; quiet "$SWIFTC" "${F[@]}" -O "$t.swift" -o "$O/$t"; "$O/$t"
done
for t in interop_async interop_dispatch interop_memory interop_values; do
  echo "== $t"; quiet "$SWIFTC" "${F[@]}" -O -parse-as-library "$t.swift" -o "$O/$t"; "$O/$t"
done
echo "== mixed Swift and Objective-C"
C=("$SWIFTC" "${F[@]}" -module-name Mixed -parse-as-library -import-objc-header mixed/Legacy.h)
quiet "${C[@]}" -emit-module -emit-module-path "$O/Mixed.swiftmodule" -emit-objc-header -emit-objc-header-path "$O/Mixed-Swift.h" mixed/Main.swift
quiet "${C[@]}" -c mixed/Main.swift -o "$O/Main.o"
quiet clang -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NONFRAGILE_ABI=1 -D_NATIVE_OBJC_EXCEPTIONS -fobjc-runtime=gnustep-2.0 \
  -fblocks -fobjc-arc -fexceptions -fobjc-exceptions -fconstant-string-class=NSConstantString -I. -Imixed -I"$O" -I"$G/include" -c mixed/Legacy.m -o "$O/Legacy.o"
quiet "$SWIFTC" "${F[@]}" "$O/Main.o" "$O/Legacy.o" -o "$O/mixed"; "$O/mixed"
if [ -e "$ov/include/CoreData.swiftmodule" ] && [ -d ../../frameworks/Tests ]; then
  echo "== Core Data with @NSManaged"
  python3 -I coredata.py ../../frameworks/Tests/CoreDataTests.swift "$O/CoreDataTests.swift"
  quiet "$SWIFTC" "${F[@]}" -swift-version 5 -parse-as-library "$O/CoreDataTests.swift" ../../frameworks/Tests/Support/Check.swift -o "$O/coredata"
  mkdir "$O/home"; (cd ../../frameworks/Tests; HOME=$O/home "$O/coredata")
fi
