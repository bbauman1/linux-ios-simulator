#!/bin/bash
# Captures the shadow-probe menu over every color in shadow-probe/colors.txt, light and dark, on the
# iOS 18.0 reference simulator, which must be booted. COLORS="000000 ffffff" limits the run.
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 16 iOS 18.0"; OUT=shadow-probe/reference/iphone16-ios18.0; mkdir -p "$OUT"
xcodebuild -project shadow-probe/ShadowProbe.xcodeproj -scheme ShadowProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/shadow-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/shadow-probe/Build/Products/Debug-iphonesimulator/ShadowProbe.app
for mode in light dark; do
  xcrun simctl ui "$SIM" appearance $mode
  for color in ${COLORS:-$(cat shadow-probe/colors.txt)}; do
    xcrun simctl launch --terminate-running-process "$SIM" dev.simref.ShadowProbe -color $color >/dev/null
    sleep 2
    xcrun simctl io "$SIM" screenshot --type=png --mask=ignored "$OUT/$color-$mode.png" 2>/dev/null
  done
done
xcrun simctl terminate "$SIM" dev.simref.ShadowProbe || true
xcrun simctl ui "$SIM" appearance light
