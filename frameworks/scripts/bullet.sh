#!/bin/bash
# Fetches Bullet (zlib license) at a pinned commit and builds it as a static library, for SceneKit's physics.
# Prints the folder with the library and its headers. Later runs reuse it.
set -euo pipefail
commit=2c204c49e56ed15ec5fcfa71d199ab6d6570b3f5   # 3.25
work=${FRAMEWORKS_CACHE:-$HOME/.cache/simulator-frameworks}/bullet-$commit
if [ ! -e "$work/done" ]; then
  exec 3>&1 1>&2
  mkdir -p "$work/objects"
  if [ ! -d "$work/src/.git" ]; then
    git init -q "$work/src"
    git -C "$work/src" sparse-checkout set src/LinearMath src/BulletCollision src/BulletDynamics
    git -C "$work/src" fetch -q --depth 1 --filter=blob:none https://github.com/bulletphysics/bullet3 "$commit"
    git -C "$work/src" -c advice.detachedHead=false checkout -q FETCH_HEAD
  fi
  export work
  printf '%s\n' LinearMath BulletCollision BulletDynamics | xargs -P 3 -I{} bash -c \
    'clang++ -std=c++17 -O2 -DNDEBUG -fPIC -fvisibility=hidden -w -I "$work/src/src" -c "$work/src/src/bt$([ "$1" = LinearMath ] || echo Bullet)${1#Bullet}All.cpp" -o "$work/objects/$1.o"' _ {}
  rm -f "$work/libBullet.a"; ar qcs "$work/libBullet.a" "$work"/objects/*.o; rm -r "$work/objects"
  touch "$work/done"
  exec 1>&3
fi
echo "$work"
