#!/usr/bin/env bash
# x86_64 variant of OpenSwiftProject/toolchain-docker's build-swift-toolchain.sh,
# reduced to compiler + stdlib + libdispatch.
# usage: build-swift-x86_64.sh [SOURCES] [BOOTSTRAP_USR] [INSTALL]. GNUSTEP_PREFIX is where libobjc2 and GNUstep are. With CCACHE_DIR set, compiled C++ is kept there for the next run.
set -euo pipefail
S=${1:-/root/work/osp/swift-projects} B=${2:-/opt/openswift-bootstrap/usr} I=${3:-/opt/openswift/swift-6.3-gnustep}
cache=(); [ -z "${CCACHE_DIR:-}" ] || cache=(--cmake-c-launcher "$(command -v ccache)" --cmake-cxx-launcher "$(command -v ccache)")
export SWIFT_BUILD_ROOT=$S/build PATH="$B/bin:$PATH" SWIFTC=$B/bin/swiftc
export LD_LIBRARY_PATH="$B/lib/swift/linux:$B/lib"
exec $S/swift/utils/build-script --workspace $S --build-subdir gnustep-x86_64 \
  --install-prefix /usr --install-destdir "$I" "${cache[@]}" \
  --host-target linux-x86_64 --stdlib-deployment-targets=linux-x86_64 \
  --llvm-targets-to-build=X86 \
  --native-clang-tools-path $B/bin --bootstrapping=hosttools \
  --host-cc /usr/bin/clang --host-cxx /usr/bin/clang++ \
  --cmake /usr/bin/cmake --ninja-bin /usr/bin/ninja \
  --release --llvm-build-type Release --swift-build-type Release --swift-stdlib-build-type Release \
  --no-assertions --no-llvm-assertions --swift-enable-assertions false --swift-stdlib-enable-assertions false \
  --swift-stdlib-enable-strict-availability false --jobs "${JOBS:-5}" \
  --build-swift-libexec true --build-swift-examples false \
  --swift-include-tests false --llvm-include-tests false \
  --build-swift-clang-overlays true --swift-source-dirname swift \
  --skip-build-benchmarks --libdispatch --skip-build-lldb --skip-build-libcxx \
  --skip-build-static-libdispatch --build-swift-dynamic-stdlib --build-swift-dynamic-sdk-overlay \
  --skip-build-android --skip-build-clang-tools-extra --skip-test-swift --skip-test-libdispatch \
  --skip-early-swift-driver --skip-build-lld \
  "--extra-swift-cmake-options=-USWIFT_DARWIN_SUPPORTED_ARCHS -DSWIFT_GNUSTEP_PREFIX:PATH=${GNUSTEP_PREFIX:-/opt/openswift/gnustep} -DSWIFT_STDLIB_ENABLE_OBJC_INTEROP:BOOL=TRUE -DSWIFT_BUILD_SOURCEKIT:BOOL=FALSE -DSWIFT_EXPERIMENTAL_EXTRA_FLAGS:STRING=-Xllvm;-sil-disable-pass=code-sinking" \
  "--extra-cmake-options=-DFETCHCONTENT_SOURCE_DIR_SWIFTSYNTAX:PATH=$S/swift-syntax" \
  --swift-objc-interop=1 --install-llvm --install-swift --install-libdispatch --llvm-install-components=IndexStore
