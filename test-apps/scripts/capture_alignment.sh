#!/bin/bash
# Captures every alignment-probe case on the iOS 18.0 reference simulator, which must be booted.
# <case>.png is the plain page. <case>-guide.png and <case>-guide.txt have the outer guide that logs.
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 16 iOS 18.0"; OUT=alignment-probe/reference/iphone16-ios18.0; mkdir -p "$OUT"
xcodebuild -project alignment-probe/AlignmentProbe.xcodeproj -scheme AlignmentProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/alignment-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/alignment-probe/Build/Products/Debug-iphonesimulator/AlignmentProbe.app
xcrun simctl ui "$SIM" appearance light
log="$(xcrun simctl get_app_container "$SIM" dev.simref.AlignmentProbe data)/Documents/log.txt"
for case in A B C D E F; do
  for guide in 0 1; do
    rm -f "$log"; name=$case; [ $guide = 0 ] || name=$case-guide
    xcrun simctl launch --terminate-running-process "$SIM" dev.simref.AlignmentProbe -case $case -guide $guide >/dev/null
    sleep 2
    xcrun simctl io "$SIM" screenshot --type=png --mask=ignored "$OUT/$name.png" 2>/dev/null
    [ $guide = 0 ] || sort -u "$log" > "$OUT/$name.txt"
  done
done
xcrun simctl terminate "$SIM" dev.simref.AlignmentProbe || true
