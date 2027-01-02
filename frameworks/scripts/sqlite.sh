#!/bin/bash
# Fetches SQLite (public domain) at a pinned commit and builds it with what Apple's has and Ubuntu's lacks, such as snapshots, which
# GRDB needs. It has the name of Ubuntu's library, so apps find it first. Prints the folder with it. Later runs reuse it.
set -euo pipefail
commit=28088295583f32a20e11e8b23f10d4d442c017b8   # 3.54.0
work=${FRAMEWORKS_CACHE:-$HOME/.cache/simulator-frameworks}/sqlite-$commit
functions=$(dirname "$0")/../Sources/SQLiteFile/uuid.c
done=$work/done-$(cat "$0" "$functions" | cksum | cut -d' ' -f1)
if [ ! -e "$done" ]; then
  exec 3>&1 1>&2
  mkdir -p "$work"
  if [ ! -d "$work/src/.git" ]; then
    git init -q "$work/src"
    git -C "$work/src" fetch -q --depth 1 https://github.com/swiftlang/swift-toolchain-sqlite "$commit"
    git -C "$work/src" -c advice.detachedHead=false checkout -q FETCH_HEAD
  fi
  options=(ENABLE_SNAPSHOT ENABLE_PREUPDATE_HOOK ENABLE_SESSION ENABLE_COLUMN_METADATA ENABLE_FTS3 ENABLE_FTS3_PARENTHESIS ENABLE_FTS3_TOKENIZER ENABLE_FTS4
    ENABLE_FTS5 ENABLE_RTREE ENABLE_GEOPOLY ENABLE_DBSTAT_VTAB ENABLE_STMTVTAB ENABLE_STMT_SCANSTATUS ENABLE_UNLOCK_NOTIFY ENABLE_UPDATE_DELETE_LIMIT
    ENABLE_MATH_FUNCTIONS SOUNDEX USE_URI MAX_VARIABLE_NUMBER=500000)
  clang -O2 -fPIC -shared -w "${options[@]/#/-DSQLITE_}" -DHAVE_ISNAN -DHAVE_USLEEP -DSQLITE_EXTRA_INIT=tapsim_sqlite_init \
    -I "$work/src/Sources/CSQLite/include" "$work/src/Sources/CSQLite/sqlite3.c" "$functions" -Wl,-soname,libsqlite3.so.0 -lpthread -ldl -lm -o "$work/new.so"
  mv "$work/new.so" "$work/libsqlite3.so.0"  # apps that run keep the old one
  ln -sf libsqlite3.so.0 "$work/libsqlite3.so"
  touch "$done"
  exec 1>&3
fi
echo "$work"
