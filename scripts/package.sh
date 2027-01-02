#!/bin/bash
# Packs what `./tapsim setup` built into <out folder>/tapsim-linux-x86_64.tar.zst, which install.sh downloads.
# The package has the same layout as the repo, with only the files that building and running an app needs.
# With --objc it packs what scripts/get-objc-compiler.sh made instead, the compiler for Objective-C and all that was built for it, into
# tapsim-objc-linux-x86_64.tar.zst. Both packages need the same version, because the second only fits into the first.
#   scripts/package.sh [--objc] [out folder] [version]
set -euo pipefail
cd "$(dirname "$0")/.."
objc=; [ "${1:-}" = --objc ] && { objc=yes; shift; }
root=$PWD sim=$PWD/.sim out=$(realpath -m "${1:-.sim/package}") version=${2:-$(git rev-parse --short HEAD)}
needed=toolchain.json; [ -z "$objc" ] || needed=objc/toolchain.json
[ -f "$sim/$needed" ] || { echo "Run ./tapsim setup first${objc:+, then scripts/get-objc-compiler.sh}"; exit 1; }
for tool in patchelf zstd npm; do command -v $tool > /dev/null || { echo "$tool is needed"; exit 1; }; done
work=$(mktemp -d); trap 'rm -rf "$work" "$out"/*.part' EXIT; mkdir -p "$out"

# Find libraries from where each file is, instead of from where they were built. Drop debug information.
tidy() { # folder, which stands for .sim or a folder in it, and that folder
  find "$1" -type f \( -name '*.so*' -o -perm -u+x \) | while read -r file; do
    [ "$(head -c 4 "$file" | tail -c 3)" = ELF ] || continue
    old=$(patchelf --print-rpath "$file") new= at=$2${file#"$1"}
    if [[ $old == *"$sim"* ]]; then
      IFS=: read -ra folders <<< "$old"
      for folder in "${folders[@]}"; do
        case $folder in
          "$sim/build/uikit/lib") [ "$2" = "$sim" ] && continue || folder=$sim/modules/uikit ;;
          ''|"$sim/build/uikit"*|"$sim/modules/.new-"*) continue ;;
          "$sim/modules/frameworks") folder=$sim/modules/uikit ;;
        esac
        [[ $folder == '$ORIGIN'* ]] || folder="\$ORIGIN/$(realpath -m -s --relative-to="$(dirname "$at")" "$folder")"
        [[ :$new: == *":$folder:"* ]] || new=${new:+$new:}$folder
      done
      patchelf --set-rpath "$new" "$file"
    fi
    strip --strip-unneeded "$file"
  done
}
pack() { # name of the package, folder in $work
  tar -C "$work" --owner=0 --group=0 --sort=name -c "$2" | zstd -q -T0 "-${ZSTD_LEVEL:-19}" --long=27 -f -o "$out/$1.part"
  mv "$out/$1.part" "$out/$1"  # so that a failure leaves nothing that looks like a package
  (cd "$out" && sha256sum "$1" > "$1.sha256")
  echo "$out/$1: $(du -m "$out/$1" | cut -f1) MB, $(du -sm "$work/$2" | cut -f1) MB unpacked"
}

if [ -n "$objc" ]; then
  to=$work/objc; mkdir -p "$to/frameworks"
  tar -C "$sim/objc" --exclude=sim-swift/overlay/tmp --exclude='*.swiftsourceinfo' --exclude='*.swiftdoc' -c sim-swift | tar -C "$to" -x
  cp "$sim"/objc/frameworks/*.so "$to/frameworks/"
  cp "$sim/objc/ProtocolReferences.o" "$to/"
  cp -r licenses THIRD_PARTY.md "$to/"  # of what is built into the frameworks. Those of the compiler are in sim-swift/licenses.
  cp -r compiler/patches "$to/changes"  # GNUstep Base is LGPL, so our changes to it go along
  echo "$version" > "$to/VERSION"
  tidy "$to" "$sim/objc"
  pack tapsim-objc-linux-x86_64.tar.zst objc
  exit
fi

to=$work/tapsim; mkdir -p "$to"/{scripts,viewer,.sim/build/simbuild/release}

# Swift without the parts for other systems, debugging, editors and embedded devices: 0.8 GB instead of 3.3 GB.
from=$sim/swift/usr swift=$to/.sim/swift/usr
mkdir -p "$swift"/{bin,lib/clang,share/swift}
for tool in swift-frontend swift-driver swift-package swift-build-tool swift-plugin-server clang clang++ clang-[0-9]* llvm-ar llvm-ranlib lld ld.lld \
    swift swiftc swift-autolink-extract swift-build swift-test swift-run swift-legacy-driver swiftc-legacy-driver; do
  cp -P "$from"/bin/$tool "$swift/bin/"
done
cp -r "$from/lib/swift" "$swift/lib/"; rm -rf "$swift"/lib/swift/{embedded,FrameworkABIBaseline,migrator,swiftToCxx}
for version_folder in "$from"/lib/clang/*; do
  mkdir -p "$swift/lib/clang/$(basename "$version_folder")/lib"
  cp -r "$version_folder/include" "$swift/lib/clang/$(basename "$version_folder")/"
done
cp -r "$from/share/pm" "$swift/share/"; cp -r "$from/libexec" "$swift/"
cp "$from"/share/swift/{LICENSE.txt,features.json} "$swift/share/swift/"

cp -r "$sim/modules" "$to/.sim/"; rm -rf "$to/.sim/modules/frameworks"
find "$to/.sim/modules" \( -name '*.swiftsourceinfo' -o -name '*.swiftdoc' \) -delete
# SwiftUI's own folder is only used for the part that draws and the macros. The rest is in modules/uikit.
find "$to/.sim/modules/swiftui" -type f ! -name libSimRenderHost.so ! -path '*/plugins/*' -delete
mkdir -p "$to"/.sim/{gnustep/lib,render/lib,symbols/lib}
cp -P "$sim"/gnustep/lib/*.so* "$to/.sim/gnustep/lib/"
cp -r "$sim/gnustep/lib/GNUstep" "$to/.sim/gnustep/lib/"
cp "$sim"/render/lib/*.so "$to/.sim/render/lib/"; cp "$sim"/symbols/lib/*.so "$to/.sim/symbols/lib/"
cp -r "$sim/foundation" "$to/.sim/"
cp -r "$sim/build/rendering/fonts" "$to/.sim/fonts"
cp "$sim/build/simbuild/release/simbuild" "$to/.sim/build/simbuild/release/"

cp -r viewer/{bin,src,web,package.json,package-lock.json} "$to/viewer/"
(cd "$to/viewer" && npm ci --omit=dev --no-audit --no-fund --silent)
cp tapsim LICENSE THIRD_PARTY.md "$to/"; mkdir -p "$to/xcode-build/runtime"; cp -r xcode-build/runtime/{umbrella-headers,compiled-libraries} "$to/xcode-build/runtime/"
mkdir -p "$to/objc-frameworks"; cp -r objc-frameworks/{metal,include} "$to/objc-frameworks/"
cp scripts/{write-toolchain,get-objc-compiler,get-xcodegen,new-app,install-packages}.sh scripts/{read-bazel.py,mac-tools.sh} "$to/scripts/"; cp -r licenses "$to/"
gzip -9c "$(frameworks/scripts/pdfium.sh)/licenses/rust-library.html" > "$to/licenses/pdfium-rust.html.gz"  # 2.6 MB, so not in the repo
cp /usr/share/doc/libxml2/copyright "$to/licenses/libxml2.txt"  # its headers are in modules/uikit/libxml
echo "$version" > "$to/VERSION"

tidy "$to/.sim" "$sim"
pack tapsim-linux-x86_64.tar.zst tapsim
cp install.sh "$out/"
