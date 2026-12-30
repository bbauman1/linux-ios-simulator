#!/usr/bin/env bash
# Adds Core Data to the output of build.sh. The source is the one in frameworks/, with real @NSManaged from CoreData.swift.
# usage: SWIFTC=path overlay/build-coredata.sh OUTPUT_DIR
# Needs the headers of SQLite 3.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); out=$1; S=$here/../../frameworks; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mapfile -t F < "$out/flags"
rm -rf "$out/include/SQLite3"; cp -r "$S/modules/SQLite3" "$out/include/"
for f in "$S"/Sources/{CoreData,SQLiteFile}/*.swift; do
  [ "$(basename "$f")" = Macros.swift ] || sed -E -e 's#/\*override\*/#override#' -e 's/^(open class NS\w+<ResultType)>/\1: NSFetchRequestResult>/' -e 's/^  open func (awakeFrom|prepareForDel|will|did|validateFor)/  @objc dynamic open func \1/' "$f" > "$tmp/$(basename "$f")"
done
"$SWIFTC" "${F[@]}" -D SIM_OBJC_RUNTIME -O -wmo -swift-version 5 -parse-as-library -emit-library -emit-module -module-name CoreData -module-link-name swiftCoreData \
  -emit-module-path "$out/include/CoreData.swiftmodule" -o "$out/lib/libswiftCoreData.so" "$tmp"/*.swift "$here/CoreData.swift" -lsqlite3
