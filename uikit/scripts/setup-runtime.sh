#!/usr/bin/env bash
# Builds the Objective-C runtime and Foundation that UIKit sits on (Ubuntu 24.04).
# Same sources, refs and prefix as the compiler track (OpenSwiftProject/toolchain-docker),
# without the Swift compiler. Set SRC / BUILD / PREFIX to relocate.
set -euo pipefail
PREFIX="${PREFIX:-/opt/openswift/gnustep}"
SRC="${SRC:-/root/work/uikit-runtime/src}"
BUILD="${BUILD:-/root/work/uikit-runtime/build}"
JOBS="${JOBS:-$(nproc)}"
BASE=https://github.com/OpenSwiftProject

apt-get update -q
DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends \
  autoconf automake build-essential clang cmake git lld ninja-build pkg-config \
  libcurl4-openssl-dev libffi-dev libgnutls28-dev libicu-dev libxml2-dev libxslt1-dev \
  libssl-dev tzdata uuid-dev zlib1g-dev

fetch() { # repo ref
  [[ -d "$SRC/$1/.git" ]] || git clone -q --depth 1 --branch "$2" "$BASE/$1.git" "$SRC/$1"
}
mkdir -p "$SRC" "$BUILD" "$PREFIX"
fetch libobjc2 v2.3                              # MIT
fetch swift-corelibs-libdispatch release/6.3     # Apache-2.0
fetch tools-make make-2_9_3                      # GPL-3 (build tool only)
fetch libs-base base-1_31_1                      # LGPL-2.1
for r in libobjc2 swift-corelibs-libdispatch tools-make libs-base; do
  echo "$r $(git -C "$SRC/$r" rev-parse HEAD)"
done | tee "$BUILD/revisions.txt"

export PATH="$PREFIX/bin:$PATH" LD_LIBRARY_PATH="$PREFIX/lib"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig"
CM=(-G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX="$PREFIX"
    -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++)

cmake -S "$SRC/libobjc2" -B "$BUILD/libobjc2" "${CM[@]}" -DGNUSTEP_INSTALL_TYPE=NONE
ninja -C "$BUILD/libobjc2" -j"$JOBS" install
cmake -S "$SRC/swift-corelibs-libdispatch" -B "$BUILD/dispatch" "${CM[@]}" \
  -DINSTALL_PRIVATE_HEADERS=YES -DINSTALL_BLOCK_HEADERS_DIR="$PREFIX/include" \
  -DINSTALL_DISPATCH_HEADERS_DIR="$PREFIX/include/dispatch" -DINSTALL_OS_HEADERS_DIR="$PREFIX/include/os"
ninja -C "$BUILD/dispatch" -j"$JOBS" install

FLAGS=(CC=clang CXX=clang++ "CFLAGS=-g -O2 -I$PREFIX/include" "CPPFLAGS=-I$PREFIX/include"
       "LDFLAGS=-fuse-ld=lld -L$PREFIX/lib")
(cd "$SRC/tools-make" && ./configure --prefix="$PREFIX" --with-layout=fhs \
   --enable-native-objc-exceptions --enable-objc-arc --enable-debug-by-default "${FLAGS[@]}" \
   && make -j"$JOBS" && make install)
set +u; . "$PREFIX/share/GNUstep/Makefiles/GNUstep.sh"; set -u
(cd "$SRC/libs-base" && ./configure --prefix="$PREFIX" "${FLAGS[@]}" \
   && make -j"$JOBS" && make install)
echo "runtime ready in $PREFIX"
