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
  # Everything is pinned, so that a second build gives the same compiler. These are the versions of Swift 6.4.4.
  get "$S/swift" $apple/swift 92e53ed5986fdf5c873876b5fb2ea6e0e4143eda; patched "$S/swift" "$here"/patches/0[0-9][0-9][0-9]-*.patch
  get "$S/llvm-project" $apple/llvm-project b665d3e35c3c225c729256d26f44c187d9681a70
  get "$S/cmark" $apple/swift-cmark 08ddb528923cc1a6527e02b7a1aee9e516ca749a
  get "$S/swift-syntax" $apple/swift-syntax 050f1a346fbbac0ca2cfb15a95274f7bd1cf0ccf
  get "$S/swift-experimental-string-processing" $apple/swift-experimental-string-processing 1aff0639198e4dd7845c16d24f9700f77b975609
  get "$S/swift-corelibs-blocksruntime" $apple/swift-corelibs-blocksruntime 63319b62157ceb7642d91d42eac22b99555568f8
  get "$S/swift-corelibs-libdispatch" $apple/swift-corelibs-libdispatch 024805abec6daa9cdda569fd736b9c7686dfd735
  patched "$S/swift-corelibs-libdispatch" "$here/patches/libdispatch-objc-objects.patch"
  get "$S/swift-collections" https://github.com/apple/swift-collections c11818f3cae0780656baa430b49e7f163f08dffd
  get "$S/swift-foundation" $apple/swift-foundation 3b2296d9ed86ccc4e653fe8190de568d75c94b47
  patched "$S/swift-foundation" "$here/patches/swift-foundation.patch"; patched "$S/swift-foundation" "$root/frameworks/patches/swift-foundation-locale.patch"
  get "$GS/libobjc2" $osp/libobjc2 e877e782fb965c4e870d2ecf6aff58dddc6290ae; git -C "$GS/libobjc2" submodule -q update --init --depth 1
  patched "$GS/libobjc2" "$here/patches/libobjc2-swift-subclasses.patch"
  get "$GS/tools-make" $osp/tools-make 214a57eb7a6d2e0590a8aece4970a72561beb8d5
  get "$GS/libs-base" $osp/libs-base 6307e474dd39e36eb2c5f6ee15ade8b51e337970; patched "$GS/libs-base" "$here/patches/gnustep-base-home-and-run-loop.patch"
  python3 "$root/scripts/fetch-swift.py" "$W/bootstrap" 6.3.3
  ;;
gnustep)
  export PATH=$GNUSTEP_PREFIX/bin:$PATH LD_LIBRARY_PATH=$GNUSTEP_PREFIX/lib PKG_CONFIG_PATH=$GNUSTEP_PREFIX/lib/pkgconfig
  C=(-G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo "-DCMAKE_INSTALL_PREFIX=$GNUSTEP_PREFIX" -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_CXX_COMPILER=/usr/bin/clang++)
  cmake -S "$GS/libobjc2" -B "$W/build/libobjc2" "${C[@]}" -DGNUSTEP_INSTALL_TYPE=NONE; ninja -C "$W/build/libobjc2" install
  cmake -S "$S/swift-corelibs-libdispatch" -B "$W/build/dispatch" "${C[@]}" -DINSTALL_PRIVATE_HEADERS=YES "-DINSTALL_BLOCK_HEADERS_DIR=$GNUSTEP_PREFIX/include" \
    "-DINSTALL_DISPATCH_HEADERS_DIR=$GNUSTEP_PREFIX/include/dispatch" "-DINSTALL_OS_HEADERS_DIR=$GNUSTEP_PREFIX/include/os"; ninja -C "$W/build/dispatch" install
  F=(CC=/usr/bin/clang CXX=/usr/bin/clang++ "CPPFLAGS=-I$GNUSTEP_PREFIX/include" "LDFLAGS=-fuse-ld=lld -L$GNUSTEP_PREFIX/lib")
  (cd "$GS/tools-make"; ./configure --prefix="$GNUSTEP_PREFIX" --with-layout=fhs --enable-native-objc-exceptions --enable-objc-arc --enable-debug-by-default \
    "${F[@]}" "CFLAGS=-I$GNUSTEP_PREFIX/include"; make; make install)
  set +u; . "$GNUSTEP_PREFIX/share/GNUstep/Makefiles/GNUstep.sh"; set -u
  (cd "$GS/libs-base"; ./configure --prefix="$GNUSTEP_PREFIX" "${F[@]}" "CFLAGS=-g -O2 -I$GNUSTEP_PREFIX/include"
    # GNUstep's makefiles drop -O2 from the flags of a debug build, which --enable-debug-by-default makes the rule.
    O=(debug=no "OPTFLAG=-g -O2 -fno-strict-aliasing -I$GNUSTEP_PREFIX/include"); make -j"$(nproc)" "${O[@]}"; make install "${O[@]}")
  ;;
swift)
  timeout "${TIME_LIMIT:-0}" bash "$here/build-swift-x86_64.sh" "$S" "$B" "$W/install" && exit
  status=$?; [ $status != 124 ] || status=75; exit $status
  ;;
package)
  SWIFT_BUILD=$(ls -d "$S"/build/gnustep-x86_64/swift-linux-x86_64)
  export SWIFT_BUILD BOOTSTRAP=$B SOURCES=$W ESSENTIALS=$W/essentials
  # Straight from its build folder, the compiler has to be told to run on stock Swift's libraries. Next to it are those for apps.
  printf '#!/bin/sh\nLD_LIBRARY_PATH="%s" PATH="%s:$PATH" exec "%s/bin/swiftc" -resource-dir "%s/lib/swift" -use-ld=lld "$@"\n' \
    "$B/lib/swift/linux:$B/lib" "$B/bin" "$SWIFT_BUILD" "$SWIFT_BUILD" > "$W/swiftc"; chmod +x "$W/swiftc"
  SWIFTC="$W/swiftc" ICU=$B/lib/swift MACROS=$B/lib/swift/host/plugins bash "$here/overlay/build-essentials.sh" "$S" "$ESSENTIALS"
  bash "$here/package.sh" "$W/dist/sim-swift-x86_64.tar.xz"
  (cd "$W/dist"; sha256sum sim-swift-x86_64.tar.xz | tee sim-swift-x86_64.tar.xz.sha256)
  ;;
*) echo "unknown step $step"; exit 2 ;;
esac
