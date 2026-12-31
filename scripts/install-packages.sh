#!/bin/bash
# Installs Ubuntu packages, and never waits forever: once, a mirror that stood still held up a release for 81 minutes.
#   scripts/install-packages.sh <package>...
set -euo pipefail
sudo=; [ "$(id -u)" = 0 ] || sudo=sudo
# The time limits are inside sudo, because only root can end what root started.
get() {  # minutes, arguments for apt-get
  local minutes=$1; shift
  $sudo timeout -k 10 "${minutes}m" env DEBIAN_FRONTEND=noninteractive apt-get -q -o Acquire::Retries=3 -o Acquire::http::Timeout=30 \
    -o Acquire::https::Timeout=30 -o DPkg::Lock::Timeout=300 "$@" && return
  echo "apt-get $1 failed, or took over $minutes minutes"; return 1
}
# Downloading is a step of its own: it can be stopped at any time, and trying again goes on with what is there.
fetch() { get 5 update && get 15 install -y --no-install-recommends --download-only "$@"; }
fetch "$@" || { echo "Trying again"; fetch "$@"; }
get 20 install -y --no-install-recommends "$@"
