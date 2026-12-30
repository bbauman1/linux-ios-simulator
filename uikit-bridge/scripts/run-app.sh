#!/bin/bash
# Builds a Swift UIKit test app from its unmodified sources and plays its flow.json without a screen.
# usage: scripts/run-app.sh <build folder of scripts/build.sh> <app folder> <output folder> [iphone16|iphone17] [light|dark|both]
# Needs simbuild (SIMBUILD, by default the debug build in xcode-build/, made with `swift build`). With NOBUILD=1 it plays the app that was built last time.
set -euo pipefail
build=$(realpath "$1"); app=$(realpath "$2"); mkdir -p "$3"; out=$(realpath "$3"); device=${4:-iphone16}; schemes=${5:-both}
[ "$schemes" = both ] && schemes="light dark"
swift=${SWIFT_USR:-/opt/swift/usr}; gnustep=${GNUSTEP:-/opt/openswift/gnustep}; lib=$build/lib
rendering=${RENDERING:-/mnt/project-files/rendering}; symbols=${SYMBOLS:-/mnt/project-files/symbols}
simbuild=${SIMBUILD:-$(dirname "$0")/../../xcode-build/.build/debug/simbuild}
export LD_LIBRARY_PATH=$lib:$gnustep/lib:$rendering/lib:$symbols/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH} PATH=$swift/bin:$PATH
# simbuild doesn't notice a new UIKit, and an app built with an older one crashes
if [ -z "${NOBUILD:-}" ] && [ -d "$out/build" ] && [ -n "$(find "$lib" -maxdepth 1 -name '*.swiftmodule' -newer "$out/build/.built" 2>&1)" ]; then rm -r "$out/build"; fi
[ -n "${NOBUILD:-}" ] || "$simbuild" build "$app" -o "$out/build" --toolchain "$build/toolchain.json"
[ ! -d "$out/build" ] || touch "$out/build/.built"
bundle=$(ls -d "$out"/build/Products/*/*.app | head -1); program=$bundle/$(basename "$bundle" .app)
count=$(python3 -Ic 'import json,sys; print(len(json.load(open(sys.argv[1]))["scenarios"]))' "$app/flow.json")
# The references were made without a keyboard on the screen, unless the flow presses its keys
keyboard=$(grep -q '"keys"' "$app/flow.json" && echo 0 || echo 1)
status=0; pids=()
for scheme in $schemes; do
  for ((i = 0; i < count; i++)); do
    mapfile -t args < <(python3 -Ic 'import json,sys; print(*json.load(open(sys.argv[1]))["scenarios"][int(sys.argv[2])].get("args", []), sep="\n")' "$app/flow.json" "$i")
    [ "${args[0]:-}" ] || args=()
    (
      home=$(mktemp -d); trap 'rm -rf "$home"' EXIT   # a fresh install
      mkdir -p "$home/Documents" "$home/Library/Caches" "$home/tmp"
      HOME=$home CFFIXED_USER_HOME=$home SIM_FLOW=$app/flow.json SIM_SCENARIO=$i SIM_OUT=$out SIM_SCHEME=$scheme SIM_DEVICE=$device SIM_HARDWARE_KEYBOARD=${SIM_HARDWARE_KEYBOARD:-$keyboard} \
        SIM_LABEL=$(basename "$app") timeout 100 "$program" "${args[@]}" 2>&1 | { grep -v "unable to determine version of library" || true; }
      exit "${PIPESTATUS[0]}"
    ) & pids+=($!)
    while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait -n || true; done
  done
done
for p in "${pids[@]}"; do wait "$p" || status=1; done
exit $status
