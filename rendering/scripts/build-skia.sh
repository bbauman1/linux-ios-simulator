#!/bin/sh
# Fetches Skia at a pinned commit and builds the parts SimRender needs.
# Usage: scripts/build-skia.sh [skia-directory]
set -eu
COMMIT=6a0ecb79bd4a09d2c4e115e50e3bcd182fd06d0b  # chrome/m160
here=$(cd "$(dirname "$0")/.." && pwd)
dir=${1:-$here/build/skia}
if [ ! -d "$dir/.git" ]; then
    mkdir -p "$dir"
    git -C "$dir" init -q
    git -C "$dir" remote add origin https://github.com/google/skia
fi
if [ "$(git -C "$dir" rev-parse -q --verify HEAD || true)" != "$COMMIT" ]; then
    git -C "$dir" fetch -q --depth 1 origin "$COMMIT"
    git -C "$dir" checkout -q FETCH_HEAD
fi
# SkParagraph moves each line right by half its first letter spacing. iOS puts
# all of the spacing after the letter.
sed -i '/^ *fShift += cluster->getHalfLetterSpacing();$/d' "$dir/modules/skparagraph/src/TextLine.cpp"
# Pictures have red first here, and Skia has its fast ways of drawing for only one order.
sed -i 's/"SK_R32_SHIFT=16"/"SK_R32_SHIFT=0"/' "$dir/BUILD.gn"
# What a recording finds out about where its commands draw was wrong inside a save in perspective, so tilted layers vanished:
# rectangles went back and forth through the matrix of each save, and perspective cuts them on the way. Only saves with a paint need it.
draw=$dir/src/core/SkRecordDraw.cpp
grep -q 'only saves with a paint' "$draw" || sed -i 's|^\( *\)auto inverse = fSaveStack\[i\].ctm.invert();$|\1if (!fSaveStack[i].paint) continue;  // only saves with a paint\n\1if (fSaveStack[i].ctm.hasPerspective()) return false;\n&|' "$draw"
grep -q 'only saves with a paint' "$draw"
out=$dir/out/simrender
mkdir -p "$out"
cp "$here/scripts/skia-args.gn" "$out/args.gn"
cd "$dir"
gn gen out/simrender --script-executable=python3
ninja -C out/simrender skia modules/skparagraph modules/skshaper modules/skunicode pathops
# Skia has path operations only as loose objects.
rm -f out/simrender/libsrpathops.a
ar rcs out/simrender/libsrpathops.a out/simrender/obj/src/pathops/*.o
