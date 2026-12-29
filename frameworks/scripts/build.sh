#!/bin/bash
# Builds every module into one folder, for tools that call swiftc or clang directly.
# usage: scripts/build.sh <output folder>
# An app then needs only -I <output> -L <output> and an rpath: importing a module links its library.
# Needs Swift 6.3.3 and clang on PATH, plus zlib1g-dev and libsqlite3-dev.
set -euo pipefail
mkdir -p "$1"; out=$(realpath "$1"); cd "$(dirname "$0")/.."
crypto=$(scripts/crypto.sh)   # static BoringSSL and the patched swift-crypto sources
cp -r modules/* "$out/"
objects=$(mktemp -d); trap 'rm -r "$objects"' EXIT

c_module() {  # name, extra flags
  local name=$1; shift
  clang -O2 -fPIC -shared -Wall -Wextra -Werror -fvisibility=default -I modules Sources/"$name"/*.c -o "$out/lib$name.so" "$@"
}
# Symbols of static archives stay hidden, so an app with its own copy of BoringSSL does not clash with ours.
hidden="-Wl,-Bsymbolic -Wl,--exclude-libs,ALL"
c_module CommonCrypto -I "$crypto/include" $hidden "$crypto/libCCryptoBoringSSL.a" -lstdc++ -lpthread &
c_module Compression -lz &

swift_module() {  # name, source folders separated by colons, extra flags
  local name=$1 dirs; IFS=: read -ra dirs <<< "$2"; shift 2
  local files=(); while IFS= read -r -d '' f; do files+=("$f"); done < <(find "${dirs[@]}" -name '*.swift' -print0 | sort -z)
  swiftc -O -whole-module-optimization -parse-as-library -emit-library -emit-module -module-name "$name" -module-link-name "$name" \
    -emit-module-path "$out/$name.swiftmodule" -o "$out/lib$name.so" -I "$out" -L "$out" -Xlinker -rpath -Xlinker '$ORIGIN' "$@" "${files[@]}"
}
swift_module CryptoKit "$crypto/CryptoKit:Sources/CryptoKit" -swift-version 5 -suppress-warnings @"$crypto/swift-flags" \
  -Xlinker -Bsymbolic -Xlinker --exclude-libs -Xlinker ALL "$crypto/libCryptoSupport.a" "$crypto/libCCryptoBoringSSL.a" -lstdc++ &
swift_module CoreFoundation Sources/CoreFoundation -swift-version 6
swift_module UniformTypeIdentifiers Sources/UniformTypeIdentifiers -swift-version 6 &
clang -O2 -fPIC -Wall -Wextra -Werror -fvisibility=hidden -c Sources/CNetwork/network.c -o "$objects/network.o"
# Drawing needs the renderer: a folder with include/ and lib/, as rendering/ makes and publishes it.
if [ "${SIMRENDER_DIR:-}" ]; then
  (swift_module CoreGraphics Sources/CoreGraphics -swift-version 6 -Xcc -fmodule-map-file="$SIMRENDER_DIR/include/module.modulemap" \
     -L "$SIMRENDER_DIR/lib" -Xlinker -rpath -Xlinker "$SIMRENDER_DIR/lib"
   swift_module ImageIO Sources/ImageIO -swift-version 6) &
else
  echo "SIMRENDER_DIR is not set: leaving out CoreGraphics and ImageIO" >&2
fi
(swift_module Network Sources/Network -swift-version 6 -Xcc -fmodule-map-file=Sources/CNetwork/module.modulemap "$objects/network.o"; swift_module SystemConfiguration Sources/SystemConfiguration -swift-version 6) &
clang -O2 -fPIC -Wall -Wextra -Werror -fvisibility=hidden -I "$crypto/include" -c Sources/CSecurity/security.c -o "$objects/security.o"
swift_module Security Sources/Security -swift-version 5 -Xcc -fmodule-map-file=Sources/CSecurity/module.modulemap "$objects/security.o" \
  -Xlinker -Bsymbolic -Xlinker --exclude-libs -Xlinker ALL "$crypto/libCCryptoBoringSSL.a" -lstdc++ &
for job in $(jobs -p); do wait "$job"; done
