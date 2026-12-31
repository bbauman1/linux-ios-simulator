#!/bin/bash
# Fetches QuickJS (MIT) at a pinned commit and builds it as a static library, for JavaScriptCore.
# Prints the folder with the library and its header. Later runs reuse it.
set -euo pipefail
commit=1be9d97be830a174ac53ff64fa3d819d264c62df   # quickjs-ng 0.19.0
work=${FRAMEWORKS_CACHE:-$HOME/.cache/simulator-frameworks}/quickjs-$commit
if [ ! -e "$work/done" ]; then
  exec 3>&1 1>&2
  mkdir -p "$work/objects"
  if ! git --git-dir="$work/src/.git" rev-parse -q --verify HEAD > /dev/null 2>&1; then  # also after a download that was cut off
    git init -q "$work/src"
    git -C "$work/src" fetch -q --depth 1 https://github.com/quickjs-ng/quickjs "$commit"
    git -C "$work/src" -c advice.detachedHead=false checkout -q FETCH_HEAD
  fi
  export work
  printf '%s\n' dtoa libregexp libunicode quickjs | xargs -P 4 -I{} clang -std=gnu11 -O2 -DNDEBUG -D_GNU_SOURCE -fPIC -fvisibility=hidden -w -c "$work/src/{}.c" -o "$work/objects/{}.o"
  rm -f "$work/libquickjs.a"; ar qcs "$work/libquickjs.a" "$work"/objects/*.o; rm -r "$work/objects"
  cp "$work/src/quickjs.h" "$work/"; cp "$work/src/LICENSE" "$work/LICENSE-quickjs.txt"
  touch "$work/done"
  exec 1>&3
fi
echo "$work"
