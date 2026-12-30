#!/bin/bash
# Builds a SwiftUI test app from its unmodified sources and plays its flow.json.
# usage: SIMRENDER_DIR=<engine> SIMSYMBOLS_DIR=<icons> scripts/run-app.sh <app folder> <output folder> [light|dark] [iphone17|iphone16|iphone17-landscape|iphone16-landscape]
# CONFIGURATION=release builds with optimization, and SIM_FRAME_TIMES=200 times frames of scrolling instead of playing the script.
# With SIM_RECORD=60 SIM_ANIMATION_TIMES=1 it plays the script and times the frames of each animation.
# With SIM_RTL=1 the app runs mirrored, as in a right-to-left language, and so do the script's fixed positions.
set -euo pipefail
app=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2"); scheme=${3:-light}; device=${4:-iphone17}
: "${SIMRENDER_DIR:?folder with the include/ and lib/ of the rendering engine}" "${SIMSYMBOLS_DIR:?folder with the include/ and lib/ of the icon library}"
cd "$(dirname "$0")/.."
name=App_$(basename "$app" | tr -c 'A-Za-z0-9\n' '_')
rm -rf .apps && mkdir -p ".apps/$name"
(cd "$app/Sources" && find . -name '*.swift' -print0 | xargs -0 cp --parents -t "$OLDPWD/.apps/$name")
swift build -c "${CONFIGURATION:-debug}" --manifest-cache none --product "$name" 2>&1 | grep -E 'error:|Compiling|Build of' | sort -u && [ "${PIPESTATUS[0]}" = 0 ] || { echo "$name did not build"; exit 1; }
bin=$(swift build -c "${CONFIGURATION:-debug}" --manifest-cache none --show-bin-path)/$name
# The frameworks name no folder for Swift's own libraries.
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$(dirname "$(command -v swiftc)")/../lib/swift/linux
# Resources sit next to the binary, where Bundle.main looks for them.
bundle=$(mktemp -d); trap 'rm -rf "$bundle"' EXIT
cp "$bin" "$bundle/"; bin=$bundle/$name
(cd "$app/Sources" && find . -maxdepth 1 -type f ! -name '*.swift' -exec cp -t "$bundle" {} +)
status=0
count=$(python3 -Ic 'import json,sys; print(len(json.load(open(sys.argv[1]))["scenarios"]))' "$app/flow.json")
for ((i = 0; i < count; i++)); do
  mapfile -t args < <(python3 -Ic 'import json,sys; print(*json.load(open(sys.argv[1]))["scenarios"][int(sys.argv[2])].get("args", []), sep="\n")' "$app/flow.json" "$i")
  [ "${args[0]:-}" ] || args=()
  [ -z "${SIM_RTL:-}" ] || args+=(-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES)
  home=$(mktemp -d)   # a fresh install: no saved files or defaults
  mkdir -p "$home/Documents" "$home/Library/Caches" "$home/tmp"
  env HOME=$home CFFIXED_USER_HOME=$home SIM_FLOW=$app/flow.json SIM_SCENARIO=$i SIM_OUT=$out SIM_ASSETS=$app/Sources/Assets.xcassets SIM_SCHEME=$scheme SIM_DEVICE=$device ${SIM_RTL:+SIM_MIRROR=1} \
    SIM_LABEL=$(basename "$app") "$bin" "${args[@]}" || status=1
  rm -rf "$home"
done
exit $status
