#!/bin/bash
# Runs metal-probe on the iOS 18.0 reference simulator, which must be booted, one section at a time: one that stops the app is
# written down in stopped.txt, and the others still run.
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 16 iOS 18.0"; OUT=metal-probe/reference/iphone16-ios18.0; mkdir -p "$OUT"
xcodebuild -project metal-probe/MetalProbe.xcodeproj -scheme MetalProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/metal-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/metal-probe/Build/Products/Debug-iphonesimulator/MetalProbe.app
docs="$(xcrun simctl get_app_container "$SIM" dev.simref.MetalProbe data)/Documents"
rm -f "$OUT/stopped.txt"
for section in about memory pictures filters transposed padding upsampling models; do
  rm -f "$docs/metal-probe-$section.json"
  xcrun simctl launch --terminate-running-process "$SIM" dev.simref.MetalProbe -section $section >/dev/null
  for i in $(seq 30); do [ -s "$docs/metal-probe-$section.json" ] && break; sleep 1; done
  sleep 1
  if [ -s "$docs/metal-probe-$section.json" ]; then cp "$docs/metal-probe-$section.json" "$OUT/$section.json"; else echo "$section" >> "$OUT/stopped.txt"; fi
done
xcrun simctl terminate "$SIM" dev.simref.MetalProbe || true
