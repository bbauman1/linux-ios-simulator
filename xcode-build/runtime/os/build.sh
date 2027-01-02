#!/bin/sh
# Builds the os and OSLog modules into a folder that a toolchain file can name. Usage: build.sh <output folder>
set -eu
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"
out=$(cd "$1" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir -p "$out/os"
cp "$here"/include/os/* "$out/os/"
${CC:-clang} -O2 -fPIC -Wall -Wextra -I "$here/include" -c "$here/Sources/lock.c" -o lock.o
${CC:-clang} -O2 -fPIC -Wall -Wextra -I "$here/include" -c "$here/Sources/proc.c" -o proc.o
${SWIFTC:-swiftc} -O -wmo -swift-version 6 -parse-as-library -module-name os -module-link-name os -Xfrontend -disable-autolink-library -Xfrontend os -import-underlying-module \
    -I "$out" -emit-module -emit-module-path "$out/os.swiftmodule" -emit-library -o "$out/libos.so" -Xlinker -soname=libos.so \
    "$here"/Sources/UnfairLock.swift "$here"/Sources/Message.swift "$here"/Sources/Log.swift "$here"/Sources/Signpost.swift "$here"/Sources/Activity.swift -Xlinker "$work/lock.o" -Xlinker "$work/proc.o"
${SWIFTC:-swiftc} -O -wmo -swift-version 6 -parse-as-library -module-name OSLog -module-link-name OSLog -I "$out" -L "$out" \
    -emit-module -emit-module-path "$out/OSLog.swiftmodule" -emit-library -o "$out/libOSLog.so" -Xlinker -soname=libOSLog.so "$here/Sources/OSLog.swift"
