#!/bin/sh
# Builds the modules and checks them.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$here/build.sh" "$out"
${SWIFTC:-swiftc} -swift-version 5 -I "$out" -L "$out" -Xlinker -rpath -Xlinker "$out" "$here/Tests/main.swift" -o "$out/check"
"$out/check"
if "$out/check" --misuse > "$out/misuse" 2>&1; then echo "locking twice was not caught"; exit 1; fi
grep -q "locked twice" "$out/misuse"
SIMULATOR_LOG=error "$out/check" > "$out/quiet" 2>&1 && { echo "SIMULATOR_LOG has no effect"; exit 1; }
# Locks can be shown to files that import neither os nor anything else, and that does not bring Logger along.
printf 'func f(_ l: os_unfair_lock_t) { os_unfair_lock_lock(l) }\nstruct Logger {}\nlet logger = Logger()\n' > "$out/implicit.swift"
${SWIFTC:-swiftc} -typecheck -parse-as-library -I "$out" -Xfrontend -import-module -Xfrontend os_lock "$out/implicit.swift"
printf 'let logger = Logger()\n' > "$out/none.swift"
${SWIFTC:-swiftc} -typecheck -parse-as-library -I "$out" -Xfrontend -import-module -Xfrontend os_lock "$out/none.swift" 2> /dev/null \
    && { echo "os_lock shows Logger"; exit 1; }
# An import of OSLog alone brings Foundation along, as Apple's does.
printf 'import OSLog\nlet name = ProcessInfo.processInfo.processName\n' > "$out/foundation.swift"
${SWIFTC:-swiftc} -typecheck -parse-as-library -I "$out" "$out/foundation.swift"
echo "all checks passed"
