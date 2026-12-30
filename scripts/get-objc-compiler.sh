#!/bin/bash
# Gets the Swift compiler that knows Objective-C, for apps that contain Objective-C, and writes <.sim folder>/objc/toolchain.json.
# simbuild runs it when a build needs that compiler. Setup doesn't, because it is large. Once all is there it only checks that.
#   scripts/get-objc-compiler.sh [--only-compiler] [.sim folder]
# With --only-compiler it stops before the frameworks and writes no toolchain.json.
# TAPSIM_OBJC_COMPILER=<sim-swift-x86_64.tar.xz> uses a file instead of downloading.
set -euo pipefail
only=; [ "${1:-}" != --only-compiler ] || { only=1; shift; }
root=$(cd "$(dirname "$0")/.." && pwd); sim=$(realpath "${1:-$root/.sim}"); to=$sim/objc; logs=$sim/logs
# Each tapsim uses the compiler that it was tested with, so the version is fixed here. Empty until the first one is published.
version='' sha256=''
file=sim-swift-x86_64.tar.xz
say() { echo "$*" >&2; }

[ "$(uname -s) $(uname -m)" = 'Linux x86_64' ] || {
  say "The compiler for Objective-C runs only on Linux machines with an Intel or AMD processor so far, and this one is $(uname -s) $(uname -m)."
  say "Apps that are all Swift work without it."; exit 1; }
mkdir -p "$to" "$logs"
exec 9> "$to/lock"; flock 9  # two builds at once

if [ -n "${TAPSIM_OBJC_COMPILER:-}" ]; then
  want=$(sha256sum < "$TAPSIM_OBJC_COMPILER" | cut -d' ' -f1)
else
  want=$sha256
fi
have=$(cat "$to/sim-swift/.archive" 2> /dev/null || true)
if [ -z "$want" ] && [ -z "$have" ]; then
  say "The compiler for Objective-C can't be downloaded yet. Apps that are all Swift work without it."; exit 1
fi

work=; trap '[ -z "$work" ] || rm -rf "$work"' EXIT
if [ -n "$want" ] && [ "$have" != "$want" ]; then
  work=$(mktemp -d "$to/new.XXXXXX"); package=${TAPSIM_OBJC_COMPILER:-$work/$file}
  if [ -z "${TAPSIM_OBJC_COMPILER:-}" ]; then
    say "Downloading the compiler for Objective-C, about 100 MB. This happens once"
    curl -fsSL --retry 3 "https://github.com/bbauman1/tapsim/releases/download/$version/$file" -o "$package" ||
      { say "Could not download the compiler for Objective-C"; exit 1; }
    [ "$(sha256sum < "$package" | cut -d' ' -f1)" = "$want" ] || { say "The download is damaged. Try again"; exit 1; }
  fi
  say "Unpacking the compiler for Objective-C"
  tar -C "$work" -xf "$package"
  echo "$want" > "$work/sim-swift/.archive"
  # Moved into place whole, so that nothing half done stays when this is stopped.
  rm -rf "$to/sim-swift" "$to/modules.stamp"; mv "$work/sim-swift" "$to/sim-swift"
fi
S=$to/sim-swift

if ! "$S/setup.sh" > "$logs/objc-setup.log" 2>&1; then
  say "Installing Ubuntu packages"
  sudo=; [ "$(id -u)" = 0 ] || sudo=sudo
  { $sudo apt-get update -q && $sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends clang lld libicu74 libxml2 \
      libxslt1.1 libgnutls30t64 libcurl4t64 libavahi-client3 libffi8 libzstd1 libuuid1 libgmp10 libsqlite3-dev; } > "$logs/objc-packages.log" 2>&1 ||
    { tail -20 "$logs/objc-packages.log" >&2; exit 1; }
  "$S/setup.sh" > "$logs/objc-setup.log" 2>&1 || { cat "$logs/objc-setup.log" >&2; exit 1; }
fi

[ -z "$only" ] || exit 0

# UIKit, SwiftUI and the other modules have to be compiled by the compiler that uses them, and match the libraries in .sim.
if [ -e "$root/compiler/overlay/build-uikit.sh" ]; then
  now=$( (cd "$root" && find uikit/include uikit-bridge swiftui/Sources frameworks compiler/overlay \( -name .build -o -name Tests \) -prune -o -type f -printf '%p %s %T@\n' | sort
    cat "$S/.archive") | sha256sum)
  if [ "$(cat "$to/modules.stamp" 2> /dev/null)" != "$now" ]; then
    say "Compiling UIKit, SwiftUI and the other frameworks for it. This happens again only when they change"
    rm -f "$to/toolchain.json" "$to/modules.stamp"
    export SWIFTC=$S/bin/swiftc GNUSTEP_PREFIX=$S/gnustep UIKIT_LIB=$sim/build/uikit/lib RENDERING=$sim/render SYMBOLS=$sim/symbols
    for part in uikit.sh coredata.sh swiftui.sh frameworks.py; do
      start=$SECONDS
      if ! "$root/compiler/overlay/build-$part" "$S/overlay" > "$logs/objc-${part%.*}.log" 2>&1; then
        # Most apps can do without one of the many frameworks.
        [ "$part" = frameworks.py ] && say "Some frameworks could not be compiled, see $logs/objc-frameworks.log" ||
          { say "Could not compile them. The end of $logs/objc-${part%.*}.log:"; tail -25 "$logs/objc-${part%.*}.log" >&2; exit 1; }
      fi
      say "Built ${part%.*} in $((SECONDS - start)) s"
    done
    echo "$now" > "$to/modules.stamp"
  fi
fi

[ -d "$sim/build/uikit/lib" ] && uikit=$sim/build/uikit/lib || uikit=$sim/modules/uikit
python3 -I - "$sim" "$S" "$uikit" > "$to/toolchain.new" <<'P'
import json, sys
sim, s, uikit = sys.argv[1:]
stock = json.load(open(sim + '/toolchain.json'))
defines = ['-DGNUSTEP', '-DGNUSTEP_BASE_LIBRARY=1', '-DGNUSTEP_RUNTIME=1', '-D_NONFRAGILE_ABI=1', '-D_NATIVE_OBJC_EXCEPTIONS', '-fobjc-runtime=gnustep-2.0', '-fblocks']
libraries = [s + '/overlay/lib', uikit, sim + '/render/lib', sim + '/symbols/lib', s + '/gnustep/lib']
out = {k: stock[k] for k in ('hostSwift', 'hostSwiftc', 'metalCompiler') if k in stock} | {
    'linuxPackages': ['swift-atomics', 'swift-log', 'swift-nio', 'swift-numerics', 'swift-system'],
    'swiftc': s + '/bin/swiftc', 'objcInterop': True, 'nativePlatformConditions': True,
    'swiftFlags': ['-D', 'TAPSIM', '-D', 'SIM_OBJC_RUNTIME', '-Xfrontend', '-enable-objc-interop', '-Xfrontend', '-simulate-ios',
                   '-Xfrontend', '-enable-cross-import-overlays', *(w for d in [*defines, '-Wno-nullability-completeness'] for w in ('-Xcc', d))],
    'objcFlags': [*defines, '-fexceptions', '-fobjc-exceptions', '-fconstant-string-class=NSConstantString'],
    'moduleSearchPaths': [s + '/overlay/include', s + '/overlay/essentials'], 'headerSearchPaths': [s + '/overlay/include', s + '/overlay/essentials'],
    'librarySearchPaths': libraries, 'runtimeLibraryPaths': [s + '/usr/lib/swift/linux', *libraries],
    'linkFlags': ['-use-ld=lld', '-lswiftFoundationEssentials', '-lswiftFoundationInternationalization', '-lswiftDispatch', '-lUIKit', '-lgnustep-base', '-lobjc'],
    'modulePathsWhenImported': {m: [s + '/overlay/darwin/include'] for m in ('Darwin', 'MachO')},
    'environment': {k: v for k, v in stock.get('environment', {}).items() if k != 'SWIFTUI_HOST'}}
json.dump(out, sys.stdout, indent=2)
P
cmp -s "$to/toolchain.new" "$to/toolchain.json" && rm "$to/toolchain.new" || mv "$to/toolchain.new" "$to/toolchain.json"
