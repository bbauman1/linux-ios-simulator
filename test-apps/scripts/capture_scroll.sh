#!/bin/bash
# Swipes in scroll-probe on a reference simulator, which must be booted, and saves the app's logs.
# Usage: capture_scroll.sh [ios18|ios27]. Run it while the Mac is idle.
# Each case runs three times, because the timing of the touches varies a little. The -warm cases tap once first.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-ios18}" in
  ios18) SIM="SimRef iPhone 16 iOS 18.0"; OUT=scroll-probe/reference/iphone16-ios18.0;;
  ios27) SIM="SimRef iPhone 17 iOS 27.2"; OUT=scroll-probe/reference/iphone17-ios27.2;;
  *) echo "unknown device $1" >&2; exit 1;;
esac
mkdir -p "$OUT"
UDID=$(xcrun simctl list devices | sed -n "s/.*$SIM (\([0-9A-F-]*\)).*/\1/p")
xcodebuild -project scroll-probe/ScrollProbe.xcodeproj -scheme ScrollProbe -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/scroll-probe ARCHS=arm64 build -quiet
xcrun simctl install "$UDID" build/scroll-probe/Build/Products/Debug-iphonesimulator/ScrollProbe.app
swipe() {  # name, swipe duration in seconds, launch arguments
  local log run
  log="$(xcrun simctl get_app_container "$UDID" dev.simref.ScrollProbe data)/Documents/scroll.json"
  for run in 1 2 3; do
    rm -f "$log"
    xcrun simctl launch --terminate-running-process "$UDID" dev.simref.ScrollProbe "${@:3}" >/dev/null
    sleep 1.5
    case "$*" in *"-warm 1"*) axe tap -x 200 -y 500 --udid "$UDID" >/dev/null; sleep 1;; esac
    axe swipe --start-x 200 --start-y 700 --end-x 200 --end-y 300 --duration $2 --udid "$UDID" >/dev/null
    for _ in $(seq 40); do [ -f "$log" ] && break; sleep 0.25; done
    cp "$log" "$OUT/$1-$run.json"
  done
}
swipe swipe-0.2s 0.2
swipe swipe-0.6s 0.6
swipe swipe-1.5s 1.5
swipe bottom-edge-0.6s 0.6 -start 8600
swipe fast-rate-0.6s 0.6 -fast 1
swipe swipe-0.2s-warm 0.2 -warm 1
swipe swipe-0.6s-warm 0.6 -warm 1
swipe swipe-1.5s-warm 1.5 -warm 1
xcrun simctl terminate "$UDID" dev.simref.ScrollProbe || true
