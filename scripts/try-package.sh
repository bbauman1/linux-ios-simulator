#!/bin/bash
# Checks an installed tapsim: builds each app from a copy outside the repo, opens it, and takes a screenshot.
#   scripts/try-package.sh <app folder>...
set -euo pipefail
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
for app in "$@"; do
  name=$(basename "$app"); cp -r "$app" "$work/"; cd "$work/$name"
  tapsim run --background --session try
  [ "$(tapsim tree --session try | wc -l)" -gt 4 ] || { echo "$name shows almost nothing"; exit 1; }
  tapsim screenshot out="$work/$name.png" --session try
  [ "$(stat -c %s "$work/$name.png")" -gt 5000 ] || { echo "$name's screenshot is almost empty"; exit 1; }
  tapsim stop --session try
  echo "$name works"
done
