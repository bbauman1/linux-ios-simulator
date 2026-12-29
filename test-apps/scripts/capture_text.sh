#!/bin/bash
# Captures every text-probe page on the iOS 18.0 reference simulator, which must be booted.
# The cjk page is also captured with Japanese as the app's language; those files end in "-ja".
set -euo pipefail
cd "$(dirname "$0")/.."
SIM="SimRef iPhone 16 iOS 18.0"; OUT=text-probe/reference/iphone16-ios18.0; mkdir -p "$OUT"
xcodebuild -project text-probe/TextProbe.xcodeproj -scheme TextProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/text-probe ARCHS=arm64 build -quiet
xcrun simctl install "$SIM" build/text-probe/Build/Products/Debug-iphonesimulator/TextProbe.app
xcrun simctl ui "$SIM" appearance light
# A warm-up launch, so that the home indicator has faded out before the first screenshot.
xcrun simctl launch --terminate-running-process "$SIM" dev.simref.TextProbe >/dev/null; sleep 4
capture() {  # page, language, file name suffix
  local part=1 parts=1 docs
  while [ $part -le $parts ]; do
    xcrun simctl launch --terminate-running-process "$SIM" dev.simref.TextProbe -page $1 -part $part -AppleLanguages "($2)" >/dev/null
    sleep 2.5
    xcrun simctl io "$SIM" screenshot --type=png --mask=ignored "$OUT/$1-$part$3.png" 2>/dev/null
    docs="$(xcrun simctl get_app_container "$SIM" dev.simref.TextProbe data)/Documents"
    cp "$docs/page-$1.json" "$OUT/page-$1$3.json"
    parts=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["parts"])' "$OUT/page-$1$3.json")
    part=$((part + 1))
  done
  cp "$docs/text-probe.json" "$OUT/text-probe$3.json"
}
for page in rtl cjk emoji scripts paragraphs; do capture $page en ""; done
capture cjk ja -ja
xcrun simctl terminate "$SIM" dev.simref.TextProbe || true
