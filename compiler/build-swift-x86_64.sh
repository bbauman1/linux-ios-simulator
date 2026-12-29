#!/usr/bin/env bash
# x86_64 variant of OpenSwiftProject/toolchain-docker's build-swift-toolchain.sh,
# reduced to compiler + stdlib + libdispatch for the interop proof.
set -euo pipefail
S=/root/work/osp/swift-projects; B=/opt/openswift-bootstrap/usr
export SWIFT_BUILD_ROOT=$S/build PATH="$B/bin:$PATH" SWIFTC=$B/bin/swiftc
export LD_LIBRARY_PATH="$B/lib/swift/linux:$B/lib"
exec $S/swift/utils/build-script --workspace $S --build-subdir gnustep-x86_64 \
  --install-prefix /usr --install-destdir /opt/openswift/swift-6.3-gnustep \
  --host-target linux-x86_64 --stdlib-deployment-targets=linux-x86_64 \
  --llvm-targets-to-build=X86 \
  --native-clang-tools-path $B/bin --bootstrapping=hosttools \
  --host-cc /usr/bin/clang --host-cxx /usr/bin/clang++ \
  --cmake /usr/bin/cmake --ninja-bin /usr/bin/ninja \
  --release --llvm-build-type Release --swift-build-type Release --swift-stdlib-build-type Release \
  --swift-enable-assertions true --swift-stdlib-enable-assertions false \
  --swift-stdlib-enable-strict-availability false --jobs 5 \
  --build-swift-libexec true --build-swift-examples false \
  --swift-include-tests false --llvm-include-tests false \
  --build-swift-clang-overlays true --swift-source-dirname swift \
  --skip-build-benchmarks --libdispatch --skip-build-lldb --skip-build-libcxx \
  --skip-build-static-libdispatch --build-swift-dynamic-stdlib --build-swift-dynamic-sdk-overlay \
  --skip-build-android --skip-build-clang-tools-extra --skip-test-swift --skip-test-libdispatch \
  --skip-early-swift-driver --skip-build-lld \
  "--extra-swift-cmake-options=-USWIFT_DARWIN_SUPPORTED_ARCHS -DSWIFT_STDLIB_ENABLE_OBJC_INTEROP:BOOL=TRUE -DSWIFT_BUILD_SOURCEKIT:BOOL=FALSE -DSWIFT_EXPERIMENTAL_EXTRA_FLAGS:STRING=-Xllvm;-sil-disable-pass=code-sinking" \
  "--extra-cmake-options=-DFETCHCONTENT_SOURCE_DIR_SWIFTSYNTAX:PATH=$S/swift-syntax" \
  --swift-objc-interop=1 --install-llvm --install-swift --install-libdispatch --llvm-install-components=IndexStore
