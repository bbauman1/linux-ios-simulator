#!/bin/bash
# Captures every glass-probe page on the iOS 27.2 reference simulator, which must be booted.
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 17 iOS 27.2"; OUT=glass-probe/reference/iphone17-ios27.2; mkdir -p "$OUT"
xcodebuild -project glass-probe/GlassProbe.xcodeproj -scheme GlassProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/glass-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/glass-probe/Build/Products/Debug-iphonesimulator/GlassProbe.app
for mode in light dark; do
  xcrun simctl ui "$SIM" appearance $mode
  for page in ${PAGES:-ramp edge lines tiles scene merge}; do
    for glass in none regular clear tint; do
      xcrun simctl launch --terminate-running-process "$SIM" dev.simref.GlassProbe -page $page -glass $glass >/dev/null
      sleep 2.5
      xcrun simctl io "$SIM" screenshot --type=png --mask=ignored "$OUT/$page-$glass-$mode.png" 2>/dev/null
    done
  done
done
xcrun simctl ui "$SIM" appearance light
