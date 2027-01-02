#!/bin/bash
# Builds and runs the tests against a folder that build.sh made. usage: scripts/test.sh <lib folder> [name ...]
# MusicTests, ChartsTests and WidgetsTests also need SWIFTUI=<output of swiftui/scripts/build-module.sh> and build-overlays.sh to have run.
# Each file in Tests is a program on its own. It exits with 1 if a check fails.
set -uo pipefail
lib=$(realpath "$1"); shift
here=$(cd "$(dirname "$0")/.." && pwd); work=$(mktemp -d); trap 'rm -r "$work"' EXIT
export TAPSIM_METALC="$here/../objc-frameworks/metal/metalc"; TAPSIM_CLANG=$(dirname "$(command -v swiftc)")/clang; export TAPSIM_CLANG   # MetalTests compiles shaders
export SIM_MUSIC=deny   # MusicTests has nobody to ask
export lib here work
one() {
  mkdir -p "$work/$1/home"
  local shared=("$here"/Tests/Support/*.swift)
  local more=(-swift-version 6); [ -z "${FOUNDATION:-}" ] || more+=(-plugin-path "$FOUNDATION/plugins"); [ "$1" != DarwinTests ] || more=(-swift-version 5 -I "$lib/darwin/include" -I "$lib/darwin/os" -L "$lib/darwin/os" -Xlinker -rpath -Xlinker "$lib/darwin/os" "$lib/shadow/FoundationShadow.swift")  # as simbuild does for apps
  [ "$1" != OwnNamesTests ] || { more=(-swift-version 5 -Xfrontend -import-module -Xfrontend FoundationAdditions "$here/modules/shadow/FoundationShadow.swift"); shared=(); }
  [ "$1" != OwnImportsTests ] || { more=(-swift-version 6 -enable-upcoming-feature MemberImportVisibility -Xfrontend -import-module -Xfrontend FoundationAdditions); shared=(); }
  [ "$1" != QueueOverrideTests ] || { more=(-swift-version 5 -D OVERRIDES_ADD_OPERATION "$here/modules/shadow/FoundationShadow.swift"); shared=(); }
  [ "$1" = DarwinTests ] || more+=(-I "$lib/darwin/os" -L "$lib/darwin/os" -Xlinker -rpath -Xlinker "$lib/darwin/os")  # MetricKit brings os along
  [ "$1" != MainActorModelTests ] || more+=(-default-isolation MainActor)
  if [ "$1" = MusicTests ] || [ "$1" = ChartsTests ] || [ "$1" = WidgetsTests ]; then [ "${SWIFTUI:-}" ] || { echo "SWIFTUI is not set: leaving out $1"; return 0; }; more=(-swift-version 5 -Xfrontend -enable-cross-import-overlays -I "$SWIFTUI" -L "$SWIFTUI" -Xlinker -rpath -Xlinker "$SWIFTUI"); fi
  [ "$1" != FilterTests ] || more+=("$here/Tests/Shared/FilterExamples.swift")
  swiftc ${more[@]+"${more[@]}"} -parse-as-library -plugin-path "$lib/plugins" -I "$lib" -L "$lib" -Xlinker -rpath -Xlinker "$lib" ${shared[@]+"${shared[@]}"} "$here/Tests/$1.swift" -o "$work/$1/test" &&
    (cd "$here/Tests" && HOME="$work/$1/home" CFFIXED_USER_HOME="$work/$1/home" timeout 60 "$work/$1/test") || { echo "FAILED $1"; return 1; }
}
export -f one
failed=0
[ $# -gt 0 ] || python3 "$here/scripts/check-twice-declared.py" "$lib" || { echo "FAILED check-twice-declared"; failed=1; }
names=("$@"); [ $# -gt 0 ] || names=($(cd "$here/Tests" && ls *.swift | sed 's/\.swift$//'))
printf '%s\n' "${names[@]}" | xargs -P "$(nproc)" -I{} bash -c 'one {} 2>&1' || failed=1
exit $failed
