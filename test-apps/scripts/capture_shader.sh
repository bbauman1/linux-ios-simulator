#!/bin/bash
# Captures shader-probe on the iOS 18.0 reference simulator, which must be booted.
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 16 iOS 18.0"; OUT=shader-probe/reference/iphone16-ios18.0; mkdir -p "$OUT"
xcodebuild -project shader-probe/ShaderProbe.xcodeproj -scheme ShaderProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/shader-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/shader-probe/Build/Products/Debug-iphonesimulator/ShaderProbe.app
xcrun simctl status_bar "$SIM" override --time 9:41 --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100
for mode in light dark; do
  xcrun simctl ui "$SIM" appearance $mode
  xcrun simctl launch --terminate-running-process "$SIM" dev.simref.ShaderProbe >/dev/null
  sleep 3
  xcrun simctl io "$SIM" screenshot --type=png --mask=ignored "$OUT/shaders-$mode.png" 2>/dev/null
done
xcrun simctl terminate "$SIM" dev.simref.ShaderProbe || true
xcrun simctl ui "$SIM" appearance light
