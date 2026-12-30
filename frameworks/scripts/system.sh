#!/bin/bash
# Fetches Apple's swift-system (Apache 2.0) at a pinned commit and builds it under the name that it has on iOS: System.
# usage: scripts/system.sh <lib folder>    SYSTEM_SWIFTC=path builds it with another compiler.
set -euo pipefail
commit=97add3185a407c9c2a8b5a09578c49bda2706dba   # 1.9.1
out=$(realpath "$1"); cd "$(dirname "$0")/.."; work=${FRAMEWORKS_CACHE:-$HOME/.cache/simulator-frameworks}/swift-system-$commit
if [ ! -e "$work/done" ]; then
  mkdir -p "$work"; [ -d "$work/src/.git" ] || git init -q "$work/src"
  git -C "$work/src" fetch -q --depth 1 https://github.com/apple/swift-system "$commit"
  git -C "$work/src" -c advice.detachedHead=false checkout -q FETCH_HEAD
  touch "$work/done"
fi
built=$(mktemp -d); trap 'rm -r "$built"' EXIT
# Without io_uring, which only Linux has. The C halves get names of their own, so that an app can also use the package SystemPackage.
cp -r "$work/src/Sources/System" "$built/System"; rm -r "$built/System/IORing"
find "$built/System" -name '*.swift' -exec sed -i -E 's/\bimport CSystem\b/import CSystemForSystem/; s/\bimport CSystemStatFS\b/import CSystemStatFSForSystem/' {} +
rm -rf "$out/CSystemForSystem"; mkdir "$out/CSystemForSystem"; cp "$work/src/Sources/CSystem/include/"{CSystemLinux,CSystemShared}.h "$out/CSystemForSystem/"
sed -i '/include "io_uring.h"/d' "$out/CSystemForSystem/CSystemLinux.h"
printf 'module CSystemForSystem [system] {\n  header "CSystemShared.h"\n  header "CSystemLinux.h"\n  export *\n}\n' > "$out/CSystemForSystem/module.modulemap"
rm -rf "$out/CSystemStatFSForSystem"; mkdir "$out/CSystemStatFSForSystem"; cp "$work/src/Sources/CSystemStatFS/"*.h "$out/CSystemStatFSForSystem/"
sed 's/module CSystemStatFS/module CSystemStatFSForSystem/' "$work/src/Sources/CSystemStatFS/module.modulemap" > "$out/CSystemStatFSForSystem/module.modulemap"
clang -O2 -fPIC -fvisibility=hidden -w -D_GNU_SOURCE -I "$work/src/Sources/CSystem/include" -c "$work/src/Sources/CSystem/shims.c" -o "$built/shims.o"
flags=(); for v in 0.0.1 0.0.2 0.0.3 1.1.0 1.1.1 1.2.0 1.2.1 1.3.0 1.3.1 1.3.2 1.4.0 1.7.0 1.9.0 199; do flags+=(-enable-experimental-feature "AvailabilityMacro=System $v:macOS 10.10, iOS 8.0, watchOS 2.0, tvOS 9.0, visionOS 1.0"); done
${SYSTEM_SWIFTC:-swiftc} ${SWIFT_OPT:--O} -whole-module-optimization -parse-as-library -swift-version 5 -suppress-warnings -D SYSTEM_PACKAGE "${flags[@]}" -enable-experimental-feature Lifetimes \
  -emit-library -emit-module -module-name System -module-link-name System -emit-module-path "$out/System.swiftmodule" -o "$out/libSystem.so" -I "$out" \
  -Xlinker "$built/shims.o" Sources/System/*.swift $(find "$built/System" -name '*.swift')
