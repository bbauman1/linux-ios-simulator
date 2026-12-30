#!/bin/bash
# Builds XcodeGen, for apps that come with a project.yml in place of an Xcode project. simbuild runs it when a build needs that.
#   scripts/get-xcodegen.sh [.sim folder]      prints the path of the program
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); sim=$(realpath "${1:-$root/.sim}"); to=$sim/xcodegen; logs=$sim/logs
version=2.49.1 commit=9a5e725b6f576216344d5d8f90e3ecab26672501
mkdir -p "$to" "$logs"
exec 9> "$to/lock"; flock 9  # two builds at once
program=$to/$version/xcodegen
if [ ! -x "$program" ]; then
  echo "Building XcodeGen $version, which makes Xcode projects from project.yml. This takes about two minutes and happens once" >&2
  [ ! -x "$sim/swift/usr/bin/swift" ] || export PATH="$sim/swift/usr/bin:$PATH"
  work=$(mktemp -d "$to/new.XXXXXX"); trap 'rm -rf "$work"' EXIT
  {
    git init -q "$work/source" && git -C "$work/source" fetch -q --depth 1 https://github.com/yonaskolb/XcodeGen "$commit" && git -C "$work/source" checkout -q FETCH_HEAD &&
    swift build --package-path "$work/source" -c release --product xcodegen --force-resolved-versions
  } > "$logs/xcodegen.log" 2>&1 || { tail -5 "$logs/xcodegen.log" >&2; echo "Could not build XcodeGen, see $logs/xcodegen.log" >&2; exit 1; }
  mkdir -p "$work/$version"
  cp "$work/source/.build/release/xcodegen" "$work/$version/"
  cp -r "$work/source/SettingPresets" "$work/$version/"; cp "$work/source/LICENSE" "$work/$version/"
  rm -rf "${to:?}/$version"; mv "$work/$version" "$to/$version"
fi
echo "$program"
