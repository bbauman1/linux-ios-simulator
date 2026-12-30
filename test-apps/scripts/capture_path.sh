#!/bin/bash
# Writes path-probe/reference/iphone16-ios18.0/path-probe.json on the iOS 18.0 reference simulator, which must be booted.
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 16 iOS 18.0"; OUT=path-probe/reference/iphone16-ios18.0; mkdir -p "$OUT"
xcodebuild -project path-probe/PathProbe.xcodeproj -scheme PathProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/path-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/path-probe/Build/Products/Debug-iphonesimulator/PathProbe.app
xcrun simctl launch --terminate-running-process "$SIM" dev.simref.PathProbe >/dev/null; sleep 4
cp "$(xcrun simctl get_app_container "$SIM" dev.simref.PathProbe data)/Documents/path-probe.json" "$OUT/"
xcrun simctl terminate "$SIM" dev.simref.PathProbe || true
