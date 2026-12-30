#!/bin/bash
# Fetches Box2D (MIT) at a pinned commit and builds it as a static library, for SpriteKit's physics.
# Prints the folder with the library and its headers. Later runs reuse it.
set -euo pipefail
commit=8c661469c9507d3ad6fbd2fea3f1aa71669c2fe3   # 3.1.1
work=${FRAMEWORKS_CACHE:-$HOME/.cache/simulator-frameworks}/box2d-$commit
if [ ! -e "$work/done" ]; then
  exec 3>&1 1>&2
  mkdir -p "$work/objects" "$work/CBox2D"
  if [ ! -d "$work/src/.git" ]; then
    git init -q "$work/src"
    git -C "$work/src" fetch -q --depth 1 https://github.com/erincatto/box2d "$commit"
    git -C "$work/src" -c advice.detachedHead=false checkout -q FETCH_HEAD
  fi
  export work
  find "$work/src/src" -name '*.c' -print0 | xargs -0 -P "$(nproc)" -I{} bash -c \
    'clang -std=c17 -O2 -DNDEBUG -fPIC -fvisibility=hidden -ffp-contract=off -w -D_POSIX_C_SOURCE=199309L -I "$work/src/include" -I "$work/src/src" -c "$1" -o "$work/objects/$(basename "$1").o"' _ {}
  rm -f "$work/libCBox2D.a"; ar qcs "$work/libCBox2D.a" "$work"/objects/*.o; rm -r "$work/objects"
  cp -r "$work/src/include/box2d" "$work/CBox2D/"; cp "$work/src/LICENSE" "$work/LICENSE-box2d.txt"
  printf 'module CBox2D {\n  header "box2d/box2d.h"\n  export *\n}\n' > "$work/CBox2D/module.modulemap"
  touch "$work/done"
  exec 1>&3
fi
echo "$work"
