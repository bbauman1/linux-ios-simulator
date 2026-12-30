#!/bin/bash
# Builds XcodeGen, which writes an Xcode project from a project.yml, into <.sim folder>/xcodegen. tapsim runs it for apps that
# come without a project. It takes a minute or two, once. Ready-made packages have it.
#   scripts/get-xcodegen.sh <.sim folder>
set -euo pipefail
sim=$(realpath "$1"); to=$sim/xcodegen version=2.49.1 commit=9a5e725b6f576216344d5d8f90e3ecab26672501
[ "$(cat "$to/.version" 2> /dev/null)" = $version ] && exit
echo "This app describes its project in a project.yml. Building XcodeGen $version, which reads it. This happens once" >&2
mkdir -p "$sim/logs"; exec 9> "$sim/xcodegen.lock"; flock 9
[ "$(cat "$to/.version" 2> /dev/null)" = $version ] && exit
work=$(mktemp -d "$sim/xcodegen.XXXXXX"); trap 'rm -rf "$work"' EXIT
{ git clone -q --depth 1 --branch $version https://github.com/yonaskolb/XcodeGen "$work/source" &&
    [ "$(git -C "$work/source" rev-parse HEAD)" = $commit ] &&
    PATH=$sim/swift/usr/bin:$PATH swift build -c release --product xcodegen --package-path "$work/source"; } > "$sim/logs/xcodegen.log" 2>&1 ||
  { tail -20 "$sim/logs/xcodegen.log" >&2; echo "XcodeGen could not be built. All output: $sim/logs/xcodegen.log" >&2; exit 1; }
# It looks for its presets beside itself. The link to them that SwiftPM makes leads nowhere.
mkdir "$work/new"; cp "$work/source/.build/release/xcodegen" "$work/new/"; cp -r "$work/source/SettingPresets" "$work/new/"
[ -f "$work/new/SettingPresets/base.yml" ] || { echo "XcodeGen has no presets" >&2; exit 1; }
strip "$work/new/xcodegen" 2> /dev/null || true
echo $version > "$work/new/.version"
rm -rf "$to"; mv "$work/new" "$to"
