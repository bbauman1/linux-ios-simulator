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
[ $# -gt 0 ] || rm -f "$OUT/stopped.txt"  # one section alone leaves what is known about the others
for section in ${*:-about memory pictures filters scaling lookup matrices transposed transposed-same transposed-full transposed-valid padding upsampling models shapes \
    folding folding-part pad-zero pad-clamp pad-constant pad-mirror pad-mirror-edge reshaping resizing regions comparing gram groups grid weighted defaults arrays array-shapes array-memory array-buffer array-math array-sums \
    graph-math graph-math-fed graph-windows graph-windows-fed graph-grid graph-recurrent graph-activations graph-random graph-fourier graph-sparse graph-boxes}; do
  rm -f "$docs/metal-probe-$section.json"
  pid=$(xcrun simctl launch --terminate-running-process "$SIM" dev.simref.MetalProbe -section "$section" | awk '{print $NF}')
  # Sections write their file more than once, so wait until it hasn't changed for two seconds.
  last=; for i in $(seq 30); do sleep 2; now=$(cksum "$docs/metal-probe-$section.json" 2>/dev/null || true); [ -n "$now" ] && [ "$now" = "$last" ] && break; last=$now; done
  # The graph sections can go on after an entry that stopped the app.
  if [[ $section == graph-* ]]; then for again in $(seq 25); do
    sleep 1; kill -0 "$pid" 2>/dev/null && break; echo "$section: $(tail -1 "$docs/tried.txt")" >> "$OUT/stopped.txt"
    pid=$(xcrun simctl launch --terminate-running-process "$SIM" dev.simref.MetalProbe -section "$section" -resume 1 | awk '{print $NF}'); sleep 5
  done; fi
  kill -0 "$pid" 2>/dev/null || echo "$section" >> "$OUT/stopped.txt"
  [ -s "$docs/metal-probe-$section.json" ] && cp "$docs/metal-probe-$section.json" "$OUT/$section.json"
done
xcrun simctl terminate "$SIM" dev.simref.MetalProbe || true
