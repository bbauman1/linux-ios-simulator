#!/bin/bash
# Merges the current branch into main through a pull request, once it passes the test together with main and
# everything else that is waiting. See merge.py for how:   scripts/merge.sh "<title>" <file with the description>
# Everybody has to follow the same rules, so main's version runs, not that of the branch. MERGE_HERE=1 runs the branch's.
set -e
export MERGE_ROOT=$(cd "$(dirname "$0")/.." && pwd)
script=$MERGE_ROOT/scripts/merge.py
if [ -z "$MERGE_HERE" ] && git -C "$MERGE_ROOT" fetch -q origin main; then
  mkdir -p "$MERGE_ROOT/.sim"; script=$MERGE_ROOT/.sim/merge.py
  git -C "$MERGE_ROOT" show origin/main:scripts/merge.py > "$script"
fi
exec python3 "$script" "$@"
