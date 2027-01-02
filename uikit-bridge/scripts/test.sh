#!/bin/bash
# Builds and runs the programs in Tests/. usage: scripts/test.sh <build folder of scripts/build.sh> [names, such as weak; else all]
set -euo pipefail
build=$(realpath "$1"); shift; lib=$build/lib; here=$(cd "$(dirname "$0")/.." && pwd)
gnustep=${GNUSTEP:-/opt/openswift/gnustep}; rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}
export PATH=${SWIFT_USR:-/opt/swift/usr}/bin:$PATH LD_LIBRARY_PATH=$lib:$gnustep/lib:$rendering/lib:$symbols/lib
export build lib here
one() {
  work=$(mktemp -d); t=$1
  trap 'rm -rf "$work" 2>/dev/null || { sleep 2; rm -rf "$work"; }' EXIT  # a browser can take a moment to stop writing
  files=("$t"); for f in "${t%.swift}"/*.swift; do [ ! -e "$f" ] || files+=("$f"); done  # more files of the same module are in a folder of its name
  actor=; case $(basename "$t") in free-overrides.swift) actor=1;; esac  # as in Xcode's new projects
  "$build/simrewrite" ${actor:+--main-actor} --selectors "$build/selectors.json" --module Test --output "$work" "${files[@]}"
  mode=5; case $(basename "$t") in swift6.swift|any-thread.swift) mode=6;; swift4.swift) mode=4;; default-arguments.swift) mode="6 -enable-upcoming-feature NonisolatedNonsendingByDefault";; esac
  swiftc -parse-as-library -swift-version $mode ${actor:+-default-isolation MainActor} -suppress-warnings -enable-experimental-feature SymbolLinkageMarkers -Xfrontend -enable-cross-import-overlays \
    -plugin-path "$lib/plugins" -I "$lib" -L "$lib" -Xlinker -rpath-link -Xlinker "$LD_LIBRARY_PATH" "${files[@]/#/$work}" -o "$work/test"
  HOME=$work CFFIXED_USER_HOME=$work timeout 60 "$work/test" || { code=$?; echo "FAILED $(basename "$t"), exit $code"; exit 1; }
}
export -f one
if [ $# -gt 0 ]; then tests=("$@"); else tests=("$here"/Tests/*.swift); fi
failed=$(mktemp); export failed; trap 'rm -f "$failed"' EXIT
# Three at a time; all of them run, also after a failure
printf '%s\n' "${tests[@]}" | xargs -P "${JOBS:-3}" -I{} bash -euo pipefail -c 'n=$(basename "{}" .swift); (one "$here/Tests/$n.swift") || echo "$n" >> "$failed"'
[ -s "$failed" ] || exit 0
# On a busy machine a test can run out of time, so those that failed get a second chance, one at a time.
[ -n "${RETRY:-}" ] || exit 1
bad=0; for n in $(cat "$failed"); do echo "Again: $n"; (one "$here/Tests/$n.swift") || bad=1; done; exit $bad
