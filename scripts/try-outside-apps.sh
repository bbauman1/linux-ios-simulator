#!/bin/bash
# Builds and opens the open source apps of outside-apps.txt, to notice when apps that worked no longer do.
#   scripts/try-outside-apps.sh [name...]      all of them without a name
# Ends with 1 if an app is broken, and with 3 if none could be downloaded.
# It uses the installed tapsim, or the one in TAPSIM. The apps are downloaded for this, and are not part of this repo.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tapsim=${TAPSIM:-tapsim}
work=${OUTSIDE_APPS:-}
if [ -z "$work" ]; then work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; fi
mkdir -p "$work"
broken=() skipped=() tried=0

download() { # name address commit
  [ "$(git -C "$work/$1" rev-parse -q --verify HEAD 2> /dev/null)" = "$3" ] && return
  rm -rf "${work:?}/$1"; git init -q "$work/$1" || return
  for wait in 0 5 20; do
    sleep $wait
    git -C "$work/$1" fetch -q --depth 1 "$2" "$3" && git -C "$work/$1" checkout -q FETCH_HEAD && return
  done
  return 1
}

open() { # folder text
  timeout 1200 "$tapsim" run "$1" --background --session outside || return
  for wait in 0 1 2 4; do
    sleep $wait
    "$tapsim" tree --session outside > "$work/tree" 2>&1 && grep -qF -- "$2" "$work/tree" && return
  done
  echo "Its first screen has no \"$2\":"; head -n 30 "$work/tree"; return 1
}

while read -r name address commit folder text <&3; do
  case $name in ''|'#'*) continue;; esac
  [ $# -eq 0 ] || [[ " $* " == *" $name "* ]] || continue
  start=$SECONDS; tried=$((tried + 1))
  # An app that can't be downloaded says nothing about tapsim.
  if ! download "$name" "$address" "$commit" > "$work/$name.log" 2>&1; then
    skipped+=("$name"); echo "$name could not be downloaded:"; tail -n 3 "$work/$name.log"; continue
  fi
  # A second try, because the packages of an app are downloaded too.
  if open "$work/$name/$folder" "$text" > "$work/$name.log" 2>&1; then echo "$name works ($((SECONDS - start)) s)"
  elif "$tapsim" stop --session outside > /dev/null 2>&1; sleep 5; open "$work/$name/$folder" "$text" > "$work/$name.log" 2>&1; then
    echo "$name works, but only at the second try ($((SECONDS - start)) s)"
  else broken+=("$name"); echo "$name worked before and no longer does:"; tail -n 60 "$work/$name.log"; fi
  "$tapsim" stop --session outside > /dev/null 2>&1
done 3< "$here/outside-apps.txt"

[ $tried -gt 0 ] || { echo "No such app in outside-apps.txt: $*"; exit 2; }
[ ${#skipped[@]} -lt $tried ] || { echo "None of the apps could be downloaded, so nothing was tried."; exit 3; }
[ ${#broken[@]} -eq 0 ] || { echo "Broken: ${broken[*]}"; exit 1; }
