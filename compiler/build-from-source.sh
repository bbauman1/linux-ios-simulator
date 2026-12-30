#!/usr/bin/env bash
# Builds the whole compiler package from nothing: sources, runtimes, Swift itself, Foundation, and the archive. .github/workflows/compiler.yml runs it.
# usage: compiler/build-from-source.sh WORK sources|gnustep|swift|package
#   WORK  a folder for sources, builds and results, about 30 GB. The steps go in this order. The archive ends up in WORK/dist.
# CCACHE_DIR keeps compiled C++ for a second run. TIME_LIMIT=5h stops the swift step after that time with exit status 75, and a second run goes on.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); W=$(realpath -m "$1"); step=$2; root=$here/..
S=$W/swift-projects; GS=$W/gnustep-src; B=$W/bootstrap/usr
export GNUSTEP_PREFIX=$W/gnustep; mkdir -p "$S" "$GS"
osp=https://github.com/OpenSwiftProject apple=https://github.com/swiftlang

get() { # folder url commit-or-tag: only that one commit
  [ -d "$1/.git" ] || git init -q "$1"
  git -C "$1" fetch -q --depth 1 "$2" "$3"; git -C "$1" checkout -q --force --detach FETCH_HEAD; git -C "$1" clean -qfdx
}
patched() { git -C "$1" apply --whitespace=nowarn "${@:2}"; }

case $step in
sources)
  get "$S/swift" $osp/swift 38cb233d6848882a1764134360cd22ae350cf0e3
  # The repositories that belong to it, at the versions of Swift's own release.
  python3 "$S/swift/utils/update-checkout" --scheme release/6.3 --source-root "$S" --skip-repository swift --skip-history --skip-tags --clone \
    $(for r in $SKIP_REPOSITORIES; do echo "--skip-repository $r"; done)
  patched "$S/swift" "$here"/patches/000*.patch "$here"/patches/001*.patch
  get "$S/swift-corelibs-libdispatch" $osp/swift-corelibs-libdispatch "$DISPATCH"; patched "$S/swift-corelibs-libdispatch" "$here/patches/libdispatch-objc-objects.patch"
  get "$S/llvm-project" $osp/llvm-project "$LLVM"
  get "$S/swift-foundation" $apple/swift-foundation "$FOUNDATION"
  patched "$S/swift-foundation" "$here/patches/swift-foundation.patch"; patched "$S/swift-foundation" "$root/frameworks/patches/swift-foundation-locale.patch"
  get "$GS/libobjc2" $osp/libobjc2 v2.3; git -C "$GS/libobjc2" submodule -q update --init --depth 1; patched "$GS/libobjc2" "$here/patches/libobjc2-swift-subclasses.patch"
  get "$GS/tools-make" $osp/tools-make make-2_9_3
  get "$GS/libs-base" $osp/libs-base base-1_31_1; patched "$GS/libs-base" "$here/patches/gnustep-base-home-and-run-loop.patch"
  get "$GS/libs-corebase" $osp/libs-corebase openswift/corebase-0_1_1
  python3 "$root/scripts/fetch-swift.py" "$W/bootstrap"
  ;;
gnustep)
  export PATH=$GNUSTEP_PREFIX/bin:$PATH LD_LIBRARY_PATH=$GNUSTEP_PREFIX/lib PKG_CONFIG_PATH=$GNUSTEP_PREFIX/lib/pkgconfig
  C=(-G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo "-DCMAKE_INSTALL_PREFIX=$GNUSTEP_PREFIX" -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_CXX_COMPILER=/usr/bin/clang++)
  cmake -S "$GS/libobjc2" -B "$W/build/libobjc2" "${C[@]}" -DGNUSTEP_INSTALL_TYPE=NONE; ninja -C "$W/build/libobjc2" install
  cmake -S "$S/swift-corelibs-libdispatch" -B "$W/build/dispatch" "${C[@]}" -DINSTALL_PRIVATE_HEADERS=YES -DINSTALL_BLOCK_HEADERS_DIR=include \
    -DINSTALL_DISPATCH_HEADERS_DIR=include/dispatch -DINSTALL_OS_HEADERS_DIR=include/os; ninja -C "$W/build/dispatch" install
  F=(CC=/usr/bin/clang CXX=/usr/bin/clang++ "CPPFLAGS=-I$GNUSTEP_PREFIX/include" "LDFLAGS=-fuse-ld=lld -L$GNUSTEP_PREFIX/lib")
  (cd "$GS/tools-make"; ./configure --prefix="$GNUSTEP_PREFIX" --with-layout=fhs --enable-native-objc-exceptions --enable-objc-arc --enable-debug-by-default \
    "${F[@]}" "CFLAGS=-I$GNUSTEP_PREFIX/include"; make; make install)
  set +u; . "$GNUSTEP_PREFIX/share/GNUstep/Makefiles/GNUstep.sh"; set -u
  (cd "$GS/libs-base"; ./configure --prefix="$GNUSTEP_PREFIX" "${F[@]}" "CFLAGS=-g -O2 -I$GNUSTEP_PREFIX/include"; make -j"$(nproc)"; make install)
  # GNUstep's Core Foundation looks for a tool that Ubuntu no longer has.
  mkdir -p "$W/shim"; printf '#!/bin/sh\ncase "$1" in --cflags) o=--cflags;; --version) o=--modversion;; *) o=--libs;; esac\nexec pkg-config $o icu-uc icu-i18n\n' > "$W/shim/icu-config"; chmod +x "$W/shim/icu-config"
  (cd "$GS/libs-corebase"; PATH=$W/shim:$PATH ./configure --prefix="$GNUSTEP_PREFIX" "${F[@]}" "CFLAGS=-I$GNUSTEP_PREFIX/include -fcommon"; PATH=$W/shim:$PATH make -j"$(nproc)"; make install)
  ;;
swift)
  timeout "${TIME_LIMIT:-0}" "$here/build-swift-x86_64.sh" "$S" "$B" "$W/install" && exit
  status=$?; [ $status != 124 ] || status=75; exit $status
  ;;
package)
  SWIFT_BUILD=$(ls -d "$S"/build/gnustep-x86_64/swift-linux-x86_64)
  export SWIFT_BUILD BOOTSTRAP=$B SOURCES=$W ESSENTIALS=$W/essentials
  SWIFTC="$SWIFT_BUILD/bin/swiftc" ICU=$B/lib/swift MACROS=$B/lib/swift/host/plugins "$here/overlay/build-essentials.sh" "$S" "$ESSENTIALS"
  "$here/package.sh" "$W/dist/sim-swift-x86_64.tar.xz"
  (cd "$W/dist"; sha256sum sim-swift-x86_64.tar.xz | tee sim-swift-x86_64.tar.xz.sha256)
  ;;
*) echo "unknown step $step"; exit 2 ;;
esac
