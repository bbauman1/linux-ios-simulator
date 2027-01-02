#!/bin/bash
# Builds and opens the open source apps of outside-apps.txt, or of the list in OUTSIDE_LIST, to notice when apps that worked no longer do.
#   scripts/try-outside-apps.sh [--build | --open] [name...]      all apps without a name, both steps without an option
# It uses the installed tapsim, or the one in TAPSIM, and keeps the apps in the folder OUTSIDE_APPS if that is set.
# Building needs a network, for the apps and their packages. They are opened without one, because their servers and
# accounts are not for tests: in a network namespace of their own, or on a machine that has no network by then.
# Ends with 1 if an app is broken, and with 3 if none could be downloaded.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tapsim=${TAPSIM:-tapsim} list=${OUTSIDE_LIST:-outside-apps.txt}
step=both; case ${1:-} in --build|--open) step=${1#--}; shift;; esac

if [ $step = both ]; then
  if [ -z "${OUTSIDE_APPS:-}" ]; then OUTSIDE_APPS=$(mktemp -d); export OUTSIDE_APPS; trap 'rm -rf "$OUTSIDE_APPS"' EXIT; fi
  "$0" --build "$@"; built=$?
  [ $built -le 1 ] || exit $built
  "$0" --open "$@" && exit $built
  exit 1
fi
work=${OUTSIDE_APPS:?Set it to a folder that both steps use}
mkdir -p "$work"

if [ $step = open ] && ! python3 -Ic 'import sys; sys.exit(any(l.split(":")[0].strip() != "lo" for l in open("/proc/net/dev").readlines()[2:]))'; then
  unshare -rn true 2> /dev/null || { echo "The apps are only opened without a network, and this machine has one."; exit 1; }
  # Only the machine itself can be reached there, once that is switched on.
  exec unshare -rn python3 -Ic 'import fcntl, os, socket, struct, sys
fcntl.ioctl(socket.socket(), 0x8914, struct.pack("16sh14x", b"lo", 0x41))
os.execv(sys.argv[1], sys.argv[1:])' "$here/try-outside-apps.sh" --open "$@"
fi

download() { # name address commit
  if [ "$2" = here ]; then mkdir -p "$work/$1" && cp -r "$here/$3/." "$work/$1/"; return; fi   # an app of this repository, in scripts/<commit>
  [ "$(git -C "$work/$1" rev-parse -q --verify HEAD 2> /dev/null)" = "$3" ] && return
  rm -rf "${work:?}/$1"; git init -q "$work/$1" || return
  for wait in 0 5 20; do
    sleep $wait
    git -C "$work/$1" fetch -q --depth 1 "$2" "$3" && git -C "$work/$1" checkout -q FETCH_HEAD && return
  done
  return 1
}

build() { timeout 1200 "$tapsim" build "$1"; } # folder

open() { # folder text
  timeout 120 "$tapsim" run "$1" --background --session outside || return
  for wait in 0 1 2 4; do
    sleep $wait
    "$tapsim" tree --session outside > "$work/tree" 2>&1 && grep -qF -- "$2" "$work/tree" && return
  done
  echo "Its first screen has no $2:"; head -n 30 "$work/tree"; return 1
}

broken=() skipped=0 tried=0
while read -r name address commit folder text <&3; do
  case $name in ''|'#'*) continue;; esac
  [ $# -eq 0 ] || [[ " $* " == *" $name "* ]] || continue
  start=$SECONDS log=$work/$name.log; tried=$((tried + 1))
  if [ $step = build ]; then
    rm -f "$work/$name.built"
    # An app that can't be downloaded says nothing about tapsim.
    if ! download "$name" "$address" "$commit" > "$log" 2>&1; then
      skipped=$((skipped + 1)); echo "$name could not be downloaded:"; tail -n 3 "$log"; continue
    fi
    # A second try, because the packages of an app are downloaded too.
    if build "$work/$name/$folder" > "$log" 2>&1 || { sleep 5; build "$work/$name/$folder" > "$log" 2>&1; }; then
      touch "$work/$name.built"; echo "$name builds ($((SECONDS - start)) s)"; continue
    fi
  else
    [ -e "$work/$name.built" ] || continue
    open "$work/$name/$folder" "$text" > "$log" 2>&1; opened=$?
    "$tapsim" stop --session outside > /dev/null 2>&1
    [ $opened -ne 0 ] || { echo "$name opens ($((SECONDS - start)) s)"; continue; }
  fi
  broken+=("$name"); echo "$name worked before and no longer does:"; tail -n 60 "$log"
done 3< "$here/$list"

[ $tried -gt 0 ] || { echo "No such app in $list: $*"; exit 2; }
[ $skipped -lt $tried ] || { echo "None of the apps could be downloaded, so nothing was tried."; exit 3; }
[ ${#broken[@]} -eq 0 ] || { echo "Broken: ${broken[*]}"; exit 1; }
