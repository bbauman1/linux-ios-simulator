#!/bin/bash
# Installs tapsim, an iOS simulator for Linux, from a ready-made package.
#   curl -fsSL https://github.com/bbauman1/tapsim/releases/latest/download/install.sh | bash
# TAPSIM_HOME is the folder to install to (~/.tapsim), and TAPSIM_PACKAGE a package that is already downloaded.
set -euo pipefail
repo=${TAPSIM_REPO:-bbauman1/tapsim}
download() {  # file, to: from the latest release
  curl -fsSL --retry 3 --connect-timeout 30 --speed-limit 1000 --speed-time 60 "https://github.com/$repo/releases/latest/download/$1" -o "$2" && return
  echo "Could not download $1 from the latest release of github.com/$repo" >&2; return 1
}
# What apps saved lies inside the old install. The new one gets it before the old one goes, so stopping halfway loses nothing.
keep_data() {  # old install, new install
  local data to session file
  # Apps in sessions of any name, but only those that this install runs
  for file in "${SIMVIEW_HOME:-$1/.sim/sessions}"/*.json; do
    grep -qsF "$1/.sim/" "$file" || continue
    session=$(basename "$file" .json); "$1/tapsim" stop --session "$session" > /dev/null 2>&1 || true
  done
  for data in "$1"/.sim/apps/*/Data; do
    [ -d "$data" ] || continue
    to=$2${data#"$1"}; mkdir -p "$(dirname "$to")"
    # Links take no time and no space. Not every disk has them.
    cp -al "$data" "$to" 2> /dev/null || { rm -rf "$to"; cp -a "$data" "$to"; } || { echo "Could not keep what your apps saved in $data. Nothing was changed"; return 1; }
  done
}
main() {
  local home=${TAPSIM_HOME:-$HOME/.tapsim} name=tapsim-linux-x86_64.tar.zst start=$SECONDS missing=() package job= sudo= work bin
  [ "$(uname -sm)" = "Linux x86_64" ] || { echo "tapsim needs Linux on x86_64. This is $(uname -sm)"; exit 1; }
  . /etc/os-release
  [ "${ID:-} ${VERSION_ID:-}" = "ubuntu 24.04" ] || echo "Warning: tapsim is only tested on Ubuntu 24.04"
  node -e 'const [a, b] = process.versions.node.split("."); process.exit(a > 22 || (a == 22 && b >= 18) ? 0 : 1)' 2> /dev/null \
    || { echo "Node.js 22.18 or later is needed. See https://nodejs.org/en/download"; exit 1; }
  if [ -e "$home" ] && [ ! -f "$home/VERSION" ]; then echo "$home exists and is not a tapsim install. Set TAPSIM_HOME to another folder"; exit 1; fi

  mkdir -p "$(dirname "$home")"
  work=$(mktemp -d "$home.new-XXXXXX"); trap "[ -e '$home' ] || [ ! -e '$work/old' ] || mv '$work/old' '$home'; rm -rf '$work'" EXIT
  package=${TAPSIM_PACKAGE:-$work/$name}
  if [ -z "${TAPSIM_PACKAGE:-}" ]; then
    echo "Downloading tapsim"
    download "$name.sha256" "$work/sum" || exit 1
    download "$name" "$package" & job=$!
  fi

  local packages=(ca-certificates curl git rsync python3 binutils ninja-build libc6-dev libstdc++-13-dev zlib1g-dev libsqlite3-dev ffmpeg poppler-utils librsvg2-bin
    libheif1 libheif-plugin-libde265 libheif-plugin-aomdec libheif-plugin-x265 libheif-plugin-aomenc
    libharfbuzz0b libharfbuzz-subset0 libicu74 libfreetype6 libpng16-16t64 libjpeg-turbo8 libwebp7 libwebpdemux2 libwebpmux3 libexpat1 libcurl4t64
    libxml2 libxslt1.1 libgnutls30t64 libffi8 libncurses6 tzdata hyphen-en-us
    fonts-inter fonts-jetbrains-mono fonts-liberation fonts-dejavu-core fonts-noto-color-emoji fonts-noto-core)
  for p in "${packages[@]}"; do dpkg -s "$p" > /dev/null 2>&1 || missing+=("$p"); done
  if [ ${#missing[@]} -gt 0 ]; then
    echo "Installing ${#missing[@]} Ubuntu packages: ${missing[*]}"
    [ "$(id -u)" = 0 ] || sudo=sudo
    # A mirror that stands still ends with an error. The time limits are inside sudo, because only root can end what root started.
    local get=($sudo timeout -k 10 15m env DEBIAN_FRONTEND=noninteractive apt-get -q -o Acquire::Retries=3 -o Acquire::http::Timeout=30 -o Acquire::https::Timeout=30 -o DPkg::Lock::Timeout=300)
    local install=("${get[@]}" install -y --no-install-recommends "${missing[@]}")
    # The package lists are often there already, and fetching them again takes a while.
    "${install[@]}" > "$work/apt.log" 2>&1 || { "${get[@]}" update && "${install[@]}"; } > "$work/apt.log" 2>&1 \
      || { tail -20 "$work/apt.log"; echo "Could not install the Ubuntu packages"; exit 1; }
  fi

  if [ -n "$job" ]; then
    wait "$job" || exit 1
    [ "$(sha256sum < "$package" | cut -d' ' -f1)" = "$(cut -d' ' -f1 "$work/sum")" ] || { echo "The download is damaged. Try again"; exit 1; }
  fi
  echo "Unpacking"
  # Node can read zstd, which not every machine has a command for.
  node -e '
    const zlib = require("zlib"), window = { params: { [zlib.constants.ZSTD_d_windowLogMax]: 27 } };
    require("stream").pipeline(require("fs").createReadStream(process.argv[1]), zlib.createZstdDecompress(window), process.stdout,
      (error) => { if (error) { console.error(error.message); process.exit(1); } });' "$package" | tar -xf - -C "$work"
  if [ -e "$home" ]; then keep_data "$home" "$work/tapsim" || exit 1; mv "$home" "$work/old"; fi
  mv "$work/tapsim" "$home"
  "$home/scripts/write-toolchain.sh" "$home/.sim"

  bin=/usr/local/bin; [ -w "$bin" ] || bin=$HOME/.local/bin
  mkdir -p "$bin"; ln -sfn "$home/tapsim" "$bin/tapsim"
  echo "Installed tapsim $(cat "$home/VERSION") in $((SECONDS - start)) s"
  [[ :$PATH: == *":$bin:"* ]] || echo "Add $bin to your PATH to use the tapsim command"
  echo "Next, in the folder of your Xcode project: tapsim run --background, and then tapsim screenshot"
}
main
