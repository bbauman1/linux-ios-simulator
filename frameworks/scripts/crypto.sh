#!/bin/bash
# Fetches apple/swift-crypto (Apache 2.0) at a pinned commit and prepares it: BoringSSL and Keccak as
# static libraries, and the sources of its Crypto module ready to compile under the name CryptoKit.
# Prints the folder with the result. Later runs reuse it.
set -euo pipefail
commit=df01f95c89b1e93435419ed15ffd51c9d98293db   # 5.4.0
work=${FRAMEWORKS_CACHE:-$HOME/.cache/simulator-frameworks}/swift-crypto-$commit
prepared="$work/prepared-5"
if [ ! -e "$prepared/done" ]; then
  exec 3>&1 1>&2
  mkdir -p "$work"
  if ! git --git-dir="$work/src/.git" rev-parse -q --verify HEAD > /dev/null 2>&1; then  # also after a download that was cut off
    git init -q "$work/src"
    git -C "$work/src" fetch -q --depth 1 https://github.com/apple/swift-crypto "$commit"
    git -C "$work/src" -c advice.detachedHead=false checkout -q FETCH_HEAD
  fi
  src="$work/src/Sources"
  export src prepared
  mkdir -p "$prepared"
  for old in 4 3; do [ ! -e "$work/prepared-$old/done" ] || cp -n "$work/prepared-$old/libCCryptoBoringSSL.a" "$prepared/"; done
  if [ ! -e "$prepared/libCCryptoBoringSSL.a" ]; then   # the slow part
  mkdir -p "$prepared/objects"
  # The same files that swift-crypto's Package.swift leaves out.
  (cd "$src/CCryptoBoringSSL" && find . \( -name '*.cc' -o -name '*.c' -o -name '*.S' \) ! -path ./crypto/bio/connect.cc \
      ! -path ./crypto/bio/socket.cc ! -path ./crypto/bio/socket_helper.cc -print0) |
    xargs -0 -P "$(nproc)" -I{} bash -c 'f=$1; o="$prepared/objects/$(echo "${f#./}" | tr / _).o"
      std=; case $f in *.cc) std=-std=c++17;; esac
      clang $std -O2 -fPIC -fvisibility=hidden -w -I "$src/CCryptoBoringSSL/include" -I "$src/CCryptoBoringSSL" -c "$src/CCryptoBoringSSL/$f" -o "$o"' _ {}
  ar qcs "$prepared/BoringSSL.tmp" "$prepared"/objects/*.o
  mv "$prepared/BoringSSL.tmp" "$prepared/libCCryptoBoringSSL.a"
  rm -r "$prepared/objects"
  fi
  cp -rT "$src/CCryptoBoringSSL/include" "$prepared/include"

  # Keccak and its C shims become one static library.
  k="$src/CXKCP"; mkdir -p "$prepared/support"
  keccak="-DXKCP_has_KeccakP1600 -I $k/include -I $k/high -I $k/low -I $k/low/KeccakP-1600 -I $k/low/common -I $k/common"
  find "$k" "$src/CXKCPShims" -name '*.c' | while read -r f; do
    clang -O2 -fPIC -w $keccak -I "$src/CXKCPShims/include" -c "$f" -o "$prepared/support/$(basename "$f").o"
  done
  mkdir -p "$prepared/clang"
  for m in CCryptoBoringSSL CXKCP CXKCPShims; do
    [ -e "$src/$m/include/module.modulemap" ] && cp "$src/$m/include/module.modulemap" "$prepared/clang/$m.modulemap" || true
    if [ -e "$prepared/clang/$m.modulemap" ]; then map="$src/$m/include/module.modulemap"
    else
      map="$prepared/clang/$m.modulemap"
      printf 'module %s {\n  umbrella "%s"\n  export *\n}\n' "$m" "$src/$m/include" > "$map"
    fi
    printf -- '-Xcc -fmodule-map-file=%s -Xcc -I%s ' "$map" "$src/$m/include"
  done > "$prepared/swift-flags"
  printf -- '-I %s -package-name cryptokit -DCRYPTO_IN_SWIFTPM -enable-experimental-feature Lifetimes -enable-experimental-feature SourceWarningControl -enable-upcoming-feature MemberImportVisibility\n' "$prepared/support" >> "$prepared/swift-flags"
  ar rcs "$prepared/libCryptoSupport.a" "$prepared"/support/*.o

  # Crypto re-exports CryptoKit where that exists. Here it is CryptoKit, so that branch has to go. The wrapper module
  # is compiled in, because apps would otherwise have to find it, and could mix it up with a copy of their own.
  rm -rf "$prepared/CryptoKit"
  cp -rT "$src/Crypto" "$prepared/CryptoKit"
  mkdir "$prepared/CryptoKit/BoringWrapper"
  find "$src/CryptoBoringWrapper" -name '*.swift' | while read -r f; do cp "$f" "$prepared/CryptoKit/BoringWrapper/Wrapper_$(basename "$f")"; done
  # An app can have swift-crypto itself, whose public names would clash with these.
  sed -i -E 's/^( *)public /\1/; s/@usableFromInline package /@usableFromInline /' "$prepared"/CryptoKit/BoringWrapper/*.swift
  # Two small helpers exist in both modules.
  rm "$prepared/CryptoKit/BoringWrapper/Wrapper_Data+Span.swift" "$prepared/CryptoKit/Util/BoringSSL/RNG_boring.swift"
  find "$prepared/CryptoKit" -name '*.swift' -exec sed -i -E 's/#if canImport\(CryptoKit\)$/#if false/; s/\bCrypto\./CryptoKit./g; s/\bCryptoBoringWrapper\./CryptoKit./g; /^import CryptoBoringWrapper$/d' {} +
  # Apps and packages have a property of this name for everything that is ContiguousBytes, which is the one they mean.
  find "$prepared/CryptoKit" -name '*.swift' -exec sed -i -E 's/^( *)public var bytes: RawSpan/\1@_disfavoredOverload public var bytes: RawSpan/' {} +
  cp "$work/src/LICENSE.txt" "$prepared/LICENSE-swift-crypto.txt"
  touch "$prepared/done"
  exec 1>&3
fi
echo "$prepared"
