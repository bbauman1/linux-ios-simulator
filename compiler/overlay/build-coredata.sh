#!/usr/bin/env bash
# Adds Core Data to the output of build.sh. The source is the one in frameworks/, with real @NSManaged from CoreData.swift.
# usage: SWIFTC=path overlay/build-coredata.sh OUTPUT_DIR
# Needs the headers of SQLite 3.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); out=$1; S=$here/../../frameworks; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mapfile -t F < "$out/flags"
rm -rf "$out/include/SQLite3"; cp -r "$S/modules/SQLite3" "$out/include/"; cp "$here/sqlite3.h" "$out/include/"
for f in "$S"/Sources/{CoreData,SQLiteFile}/*.swift; do
  n=$(basename "$f"); [ "$n" != Macros.swift ] || continue
  sed -E -e 's/^(@_exported )?import FoundationAdditions$/\1import Foundation/' -e 's#/\*override\*/#override#' -e 's/^open class NSPersistentHistory(Transaction|Change)\b/@objcMembers &/' -e 's/^(open class NS\w+<ResultType)>/\1: NSFetchRequestResult>/' -e 's/public required (init\(entity|convenience init\(context)/public \1/' -e 's/objectClass\.init\(/objectClass._make(/' -e 's/(func (fetch|start)<T)>/\1: NSFetchRequestResult>/' "$f" > "$tmp/$n"
  case $f in */CoreData/*) python3 -I "$here/coredata-names.py" "$tmp/$n" "$tmp/$n";; esac
done
inc=$out/include/CoreData; rm -rf "$inc"; mkdir -p "$inc"
cp "$here/CoreDataRequests.h" "$inc/"
sqlite=$(cd "$here/../../frameworks" && scripts/sqlite.sh); cp -P "$sqlite"/libsqlite3.so* "$out/lib/"  # has snapshots, which GRDB needs
printf 'module CoreData [system] {\n  header "CoreDataRequests.h"\n  export *\n}\n' > "$inc/module.modulemap" # until the other header is written
clang -O2 -fPIC -fobjc-runtime=gnustep-2.0 -fblocks -fexceptions -fobjc-exceptions -fobjc-arc -w -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -D_NATIVE_OBJC_EXCEPTIONS \
  -isystem "${GNUSTEP_PREFIX:-/opt/openswift/gnustep}/include" -c "$here/CoreDataRequests.m" -o "$tmp/requests.o"
clang -O2 -fPIC -c "$here/objc/allocate.c" -o "$tmp/allocate.o"
# Clang looks for a parent class under this name, which our compiler doesn't give to classes written in Swift.
parent=(-Xlinker '--defsym=._OBJC_CLASS_NSManagedObject=OBJC_CLASS_$_NSManagedObject' -Xlinker --wrap=objc_allocWithZone -Xlinker "$tmp/allocate.o")
"$SWIFTC" "${F[@]}" "${parent[@]}" -D SIM_OBJC_RUNTIME -O -wmo -swift-version 5 -parse-as-library -emit-library -emit-module -module-name CoreData -import-underlying-module -Xlinker "$tmp/requests.o" -module-link-name swiftCoreData \
  -emit-module-path "$out/include/CoreData.swiftmodule" -o "$out/lib/libswiftCoreData.so" "$tmp"/*.swift "$here/CoreData.swift" -lsqlite3 \
  -emit-objc-header-path "$inc/CoreData-Swift.h"
python3 -I "$here/coredata-names.py" --header "$inc/CoreData-Swift.h"
python3 -I "$here/coredata-names.py" --strings "$S/Sources/CoreData" > "$tmp/strings"
sed -e "/^\/\/ STRINGS/{r $tmp/strings" -e 'd}' "$here/CoreData.h" > "$inc/CoreData.h"
printf 'module CoreData [system] {\n  header "CoreData.h"\n  header "CoreData-Swift.h"\n  export *\n  link "swiftCoreData"\n}\n' > "$inc/module.modulemap"
