#!/bin/bash
# Fetches PDFium (BSD-3-Clause and Apache 2.0) as Benoit Blanchon's pdfium-binaries project builds it, at a pinned version.
# Prints the folder with include/, lib/ and licenses/. Later runs reuse it.
set -euo pipefail
version=8244
case $(uname -m) in
  x86_64) arch=x64 sum=ad5d71bf468039425f6022ddcb1e4e30059dba4f5b72c65a22cd1f9b4d9aff44;;
  aarch64|arm64) arch=arm64 sum=b9337879acbcac2d0369d7ff4b8d55a8bb6a32bfa1a77736743bcb5c2c64bfda;;
  *) echo "There is no PDFium for $(uname -m)" >&2; exit 1;;
esac
work=${FRAMEWORKS_CACHE:-$HOME/.cache/simulator-frameworks}/pdfium-$version-$arch
if [ ! -e "$work/lib/libpdfium.so" ]; then
  new=$(mktemp -d); trap 'rm -rf "$new"' EXIT
  curl -sSfL --retry 3 -o "$new/pdfium.tgz" "https://github.com/bblanchon/pdfium-binaries/releases/download/chromium%2F$version/pdfium-linux-$arch.tgz" >&2
  echo "$sum  $new/pdfium.tgz" | sha256sum -c --quiet >&2
  mkdir -p "$new/x" "$(dirname "$work")"; tar xzf "$new/pdfium.tgz" -C "$new/x"
  rm -rf "$work"; mv "$new/x" "$work"
fi
echo "$work"
