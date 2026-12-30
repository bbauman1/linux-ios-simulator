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
    graph-math graph-math-fed graph-windows graph-windows-fed graph-grid graph-recurrent graph-activations graph-random graph-fourier graph-sparse graph-boxes train-losses train-optimizers train-graphs train-recurrent train-recurrent-weights train-boxes train-small train-smooth train-copies train-boxes-more train-smooth-more}; do
  rm -f "$docs/metal-probe-$section.json" "$docs/finished.txt" "$docs/tried.txt"; resume=
  # The app writes finished.txt when a section is over. Until then it runs, or something stopped it.
  for again in $(seq 40); do
    pid=$(xcrun simctl launch --terminate-running-process "$SIM" dev.simref.MetalProbe -section "$section" $resume | awk '{print $NF}')
    for i in $(seq 300); do sleep 1; { [ -f "$docs/finished.txt" ] || ! kill -0 "$pid" 2>/dev/null; } && break; done
    [ -f "$docs/finished.txt" ] && break
    # The graph and training sections can go on after an entry that stopped the app.
    if [[ $section == graph-* || $section == train-* ]]; then echo "$section: $(tail -1 "$docs/tried.txt")" >> "$OUT/stopped.txt"; resume="-resume 1"; else echo "$section" >> "$OUT/stopped.txt"; break; fi
  done
  [ -s "$docs/metal-probe-$section.json" ] && cp "$docs/metal-probe-$section.json" "$OUT/$section.json"
done
xcrun simctl terminate "$SIM" dev.simref.MetalProbe || true
