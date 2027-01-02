#!/bin/bash
# Makes ../networks.bin for CoreMLNetworkTests. usage: make.sh <python with coremltools 9, onnx and onnxruntime>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); work=$(mktemp -d); trap 'rm -r "$work"' EXIT
sets=(mil1 mil2 mil3 mil4 nn1 nn2)
for s in "${sets[@]}"; do "$1" "$here/gen.py" "$here/$s.py" "$work"; done
"$1" "$here/own.py" "$work"
cd "$work" && "$1" "$here/pack.py" "$here/../networks.bin" 9000 "${sets[@]}" own
