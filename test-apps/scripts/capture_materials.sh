#!/bin/bash
# Captures every material-probe page on the iOS 18.0 reference simulator, which must be booted.
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 16 iOS 18.0"; OUT=material-probe/reference/iphone16-ios18.0; mkdir -p "$OUT"
xcodebuild -project material-probe/MaterialProbe.xcodeproj -scheme MaterialProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/material-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/material-probe/Build/Products/Debug-iphonesimulator/MaterialProbe.app
shot() {  # name, launch arguments
  xcrun simctl launch --terminate-running-process "$SIM" dev.simref.MaterialProbe "${@:2}" >/dev/null
  sleep 2
  xcrun simctl io "$SIM" screenshot --type=png --mask=ignored "$OUT/$1.png" 2>/dev/null
}
for mode in light dark; do
  xcrun simctl ui "$SIM" appearance $mode
  for page in ${PAGES:-tiles edge bars}; do
    for material in ultraThin thin regular thick ultraThick bar chrome none; do
      shot "$page-$material-$mode" -page $page -material $material
    done
  done
  if [ $mode = light ]; then shot corners-light -page corners; fi
done
xcrun simctl ui "$SIM" appearance light
