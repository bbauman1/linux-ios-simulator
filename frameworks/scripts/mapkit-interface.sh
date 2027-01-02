#!/bin/bash
# Copies MapKit's sources as apps see them: views of annotations have no required initializers, as in Apple's MapKit. Only the module file is made from the copies.
# usage: scripts/mapkit-interface.sh <folder for the copies> <sources>...  Prints their paths.
set -euo pipefail
out=$1; shift; mkdir -p "$out"
for file in "$@"; do
  sed -E -e '/^@MainActor private func made</,/^\}/s/  return type\.init\(.*/  fatalError()/' \
    -e '/@preconcurrency @MainActor open class MKAnnotationView: /,/^\}/s/public required init\(annotation:/public init(annotation:/' \
    -e 's/public required init\(annotation:/public override init(annotation:/' "$file" > "$out/$(basename "$file")"
  echo "$out/$(basename "$file")"
done
