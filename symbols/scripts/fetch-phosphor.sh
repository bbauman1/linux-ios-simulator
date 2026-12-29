#!/bin/sh
# Downloads the pinned Phosphor Icons release (MIT) into build/phosphor. Only needed to regenerate the icons.
set -eu
cd "$(dirname "$0")/.."
url=https://registry.npmjs.org/@phosphor-icons/core/-/core-2.1.1.tgz
sha512=bf8011beb8a9e2a042226384e6b98f53294e10ae228840fd6722a372fcee7b3a8c6a24404821ca71122ebefc4bfedc2f2e991f9c438308e269e5d3387998a5c5
mkdir -p build/phosphor
curl -fsSL "$url" -o build/phosphor.tgz
echo "$sha512  build/phosphor.tgz" | sha512sum -c -
tar -xzf build/phosphor.tgz -C build/phosphor --strip-components=1
