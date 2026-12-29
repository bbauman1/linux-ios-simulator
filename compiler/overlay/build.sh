#!/usr/bin/env bash
# Builds the Swift halves of ObjectiveC and Foundation with our compiler.
# usage: SWIFTC=path GNUSTEP_PREFIX=path overlay/build.sh OUTPUT_DIR
# OUTPUT_DIR gets include/ (headers, module maps, .swiftmodule files) and lib/.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); out=$1; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
mkdir -p "$out/lib"
python3 -I "$here/make-foundation-headers.py" "$G/include" "$out/include"
python3 -I "$here/foundation-names.py" "$out/include"
cp "$here"/include/*.h "$here"/include/module.modulemap "$out/include/"
"$here/flags.sh" "$out" > "$out/flags"
mapfile -t F < "$out/flags"
build() { # module sources...
  local m=$1; shift
  "$SWIFTC" "${F[@]}" ${EXTRA_FLAGS:-} -O -parse-as-library -emit-library -emit-module -module-name "$m" \
    -module-link-name "swift$m" -emit-module-path "$out/include/$m.swiftmodule" \
    -o "$out/lib/libswift$m.so" "$@"
}
build ObjectiveC "$here/ObjectiveC.swift"
build CoreFoundation "$here"/CoreFoundation/*.swift
build Foundation "$here"/Foundation/*.swift
