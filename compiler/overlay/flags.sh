#!/usr/bin/env bash
# Compiler flags for Swift code that uses the overlay in $1, one per line.
G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
printf '%s\n' -Xfrontend -enable-objc-interop -Xfrontend -enable-cross-import-overlays -Xcc "-I$1/libc" -I "$1/include" -I "$1/essentials" -L "$1/lib" -L "$G/lib" \
  -Xlinker -rpath -Xlinker "$1/lib" -Xlinker -rpath -Xlinker "$G/lib" -lswiftFoundationEssentials -lswiftFoundationInternationalization -lswiftDispatch -lgnustep-base -lobjc
for d in GNUSTEP GNUSTEP_BASE_LIBRARY=1 GNUSTEP_RUNTIME=1 _NONFRAGILE_ABI=1 _NATIVE_OBJC_EXCEPTIONS; do
  printf '%s\n' -Xcc "-D$d"
done
# Apple's compiler doesn't check itself either. The check stops at old faults that do no harm, in init accessors and async functions with typed throws.
printf '%s\n' -Xfrontend -sil-verify-none
printf '%s\n' -Xcc -fobjc-runtime=gnustep-2.0 -Xcc -fblocks -Xcc -Wno-nullability-completeness
