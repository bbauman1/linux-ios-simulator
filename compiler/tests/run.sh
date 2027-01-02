#!/usr/bin/env bash
# Usage: GNUSTEP_PREFIX=/opt/openswift/gnustep tests/run.sh
set -euo pipefail
cd "$(dirname "$0")"; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}; O=$(mktemp -d)
F="$("$G/bin/gnustep-config" --objc-flags | sed 's/-MMD//;s/-MP//') -w -fobjc-runtime=gnustep-2.0 -fobjc-arc -fblocks -I$G/include"
L="-L$G/lib -fuse-ld=lld -Wl,-rpath,$G/lib -lgnustep-base -lobjc -lBlocksRuntime -ldispatch"
clang -c -Wall -g -I"$G/include" ../runtime/SwiftClassAdapter.c -o "$O/adapter.o"
for t in objc_runtime_smoke class_adapter_test weak_after_associated; do
  echo "== $t"; clang $F -c $t.m -o "$O/$t.o"; clang "$O/$t.o" "$O/adapter.o" $L -o "$O/$t"; "$O/$t"
done
echo "== forwarding"; clang $F -c forwarding.m -o "$O/forwarding.o"; clang "$O/forwarding.o" ../overlay/Foundation/forwarding.S $L -o "$O/forwarding"; "$O/forwarding"
