#!/bin/bash
# Builds a Swift UIKit test app from its unmodified sources and plays its flow.json without a screen.
# usage: scripts/run-app.sh <build folder of scripts/build.sh> <app folder> <output folder> [iphone16|iphone17] [light|dark|both]
# With NOBUILD=1 it plays the app that was built last time.
set -euo pipefail
build=$(realpath "$1"); app=$(realpath "$2"); mkdir -p "$3"; out=$(realpath "$3"); device=${4:-iphone16}; schemes=${5:-both}
[ "$schemes" = both ] && schemes="light dark"
swift=${SWIFT_USR:-/opt/swift/usr}; gnustep=${GNUSTEP:-/opt/openswift/gnustep}; lib=$build/lib
rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}
bundle=$out/app
if [ -z "${NOBUILD:-}" ]; then
  rm -rf "$bundle" "$out/sources"; mkdir -p "$bundle"
  find "$app/Sources" -name '*.swift' | sort > "$out/sources.txt"
  "$build/simrewrite" --selectors "$build/selectors.json" --output "$out/sources" --sources "$out/sources.txt"
  find "$out/sources" -name '*.swift' -print0 | xargs -0 "$swift/bin/swiftc" -parse-as-library -swift-version 5 -enable-experimental-feature SymbolLinkageMarkers \
    -suppress-warnings -module-name App -I "$lib" -L "$lib" -I "$(dirname "$0")/../Sources/SimObjC/include" -Xlinker -rpath -Xlinker "$lib" \
    -Xlinker -rpath-link -Xlinker "$gnustep/lib:$rendering/lib:$symbols/lib" -o "$bundle/App"
  (cd "$app/Sources" && find . -maxdepth 1 -type f ! -name '*.swift' -exec cp -t "$bundle" {} +)
fi
count=$(python3 -Ic 'import json,sys; print(len(json.load(open(sys.argv[1]))["scenarios"]))' "$app/flow.json")
status=0; pids=()
for scheme in $schemes; do
  for ((i = 0; i < count; i++)); do
    mapfile -t args < <(python3 -Ic 'import json,sys; print(*json.load(open(sys.argv[1]))["scenarios"][int(sys.argv[2])].get("args", []), sep="\n")' "$app/flow.json" "$i")
    [ "${args[0]:-}" ] || args=()
    (
      home=$(mktemp -d); trap 'rm -rf "$home"' EXIT   # a fresh install
      mkdir -p "$home/Documents" "$home/Library/Caches" "$home/tmp"
      HOME=$home CFFIXED_USER_HOME=$home SIM_FLOW=$app/flow.json SIM_SCENARIO=$i SIM_OUT=$out SIM_SCHEME=$scheme SIM_DEVICE=$device \
        SIM_LABEL=$(basename "$app") timeout 100 "$bundle/App" "${args[@]}" 2>&1 | { grep -v "unable to determine version of library" || true; }
      exit "${PIPESTATUS[0]}"
    ) & pids+=($!)
    while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait -n || true; done
  done
done
for p in "${pids[@]}"; do wait "$p" || status=1; done
exit $status
