#!/bin/bash
# Gets the Swift compiler that knows Objective-C, for apps that contain Objective-C, and writes <.sim folder>/objc/toolchain.json.
# simbuild runs it when a build needs that compiler. Setup doesn't, because it is large. Once all is there it only checks that.
#   scripts/get-objc-compiler.sh [--only-compiler] [.sim folder]
# With --only-compiler it stops before the frameworks and writes no toolchain.json. Status 3 means that the download failed.
# In the ready-made tapsim it comes with UIKit, SwiftUI and the other frameworks compiled for it. In the repo they are compiled here.
# TAPSIM_OBJC_COMPILER=<sim-swift-x86_64.tar.xz, or tapsim-objc-linux-x86_64.tar.zst for the ready-made one> uses a file instead of downloading.
set -euo pipefail
only=; [ "${1:-}" != --only-compiler ] || { only=1; shift; }
root=$(cd "$(dirname "$0")/.." && pwd); sim=$(realpath "${1:-$root/.sim}"); to=$sim/objc; logs=$sim/logs
# Each tapsim uses the compiler that it was tested with, so the version is fixed here.
version='compiler-4' sha256='ed5a7af9d9ceadb15ad3cbc75f3fd5138b6ebc8c7dc306f6a6a6217b7d421c42'
file=sim-swift-x86_64.tar.xz
say() { echo "$*" >&2; }

[ "$(uname -s) $(uname -m)" = 'Linux x86_64' ] || {
  say "The compiler for Objective-C runs only on Linux machines with an Intel or AMD processor so far, and this one is $(uname -s) $(uname -m)."
  say "Apps that are all Swift work without it."; exit 1; }
mkdir -p "$to" "$logs"
exec 9> "$to/lock"; flock 9  # two builds at once

local=${TAPSIM_OBJC_COMPILER:-} releases=https://github.com/${TAPSIM_REPO:-bbauman1/tapsim}/releases/download
work=; trap '[ -z "$work" ] || rm -rf "$work"' EXIT
fetch() { # url, file
  say "Downloading the compiler for Objective-C, 100 to 200 MB. This happens once"
  curl -fsSL --retry 3 "$1" -o "$2" || { say "Could not download $1"; return 1; }
}
check() { [ "$(sha256sum < "$1" | cut -d' ' -f1)" = "$2" ] || { say "The download is damaged. Try again"; exit 1; }; }

if [ ! -e "$root/compiler/overlay/build-uikit.sh" ]; then
  # The ready-made tapsim. The package was built with exactly this version, whose name is also that of the release.
  release=$(cat "$root/VERSION"); file=tapsim-objc-linux-x86_64.tar.zst
  if [ "$(cat "$to/VERSION" 2> /dev/null)" != "$release" ]; then
    work=$(mktemp -d "$to/new.XXXXXX"); package=${local:-$work/$file}
    if [ -z "$local" ]; then
      curl -fsSL --retry 3 "$releases/$release/$file.sha256" -o "$work/sum" || {
        newest=$(curl -s -o /dev/null -w '%{redirect_url}' "${releases%/download}/latest/download/install.sh" | sed 's|/install.sh$||; s|.*/||') || newest=
        if [ "$newest" = "$release" ]; then
          say "This is the newest tapsim, $release, and it was released without the compiler for Objective-C. A later release may have it again. Until then, only apps that are all Swift work."; exit 1
        fi
        say "The release $release of tapsim has no compiler for Objective-C, or is no longer there. Install the newest tapsim, which builds your apps anew, and try again:"
        say "  curl -fsSL https://github.com/${TAPSIM_REPO:-bbauman1/tapsim}/releases/latest/download/install.sh | bash"
        say "Apps that are all Swift work without it."; exit 1; }
      fetch "$releases/$release/$file" "$package" || exit 1
      check "$package" "$(cut -d' ' -f1 "$work/sum")"
    fi
    say "Unpacking the compiler for Objective-C"
    # Node can read zstd, which not every machine has a command for.
    node -e '
      const zlib = require("zlib"), window = { params: { [zlib.constants.ZSTD_d_windowLogMax]: 27 } };
      require("stream").pipeline(require("fs").createReadStream(process.argv[1]), zlib.createZstdDecompress(window), process.stdout,
        (error) => { if (error) { console.error(error.message); process.exit(1); } });' "$package" | tar -xf - -C "$work"
    [ "$(cat "$work/objc/VERSION")" = "$release" ] || { say "This package is for tapsim $(cat "$work/objc/VERSION"), and this is $release"; exit 1; }
    # VERSION goes last, so that nothing half done counts when this is stopped.
    rm -rf "$to/VERSION" "$to/sim-swift" "$to"/{frameworks,licenses,changes,THIRD_PARTY.md,toolchain.json,ProtocolReferences.o}
    mv "$work/objc/VERSION" "$work/version"; mv "$work"/objc/* "$to/"; mv "$work/version" "$to/VERSION"
  fi
else
  want=$sha256; [ -z "$local" ] || want=$(sha256sum < "$local" | cut -d' ' -f1)
  have=$(cat "$to/sim-swift/.archive" 2> /dev/null || true)
  if [ -n "$want" ] && [ "$have" != "$want" ]; then
    work=$(mktemp -d "$to/new.XXXXXX"); package=${local:-$work/$file}
    [ -n "$local" ] || { fetch "$releases/$version/$file" "$package" || exit 3; check "$package" "$want"; }
    say "Unpacking the compiler for Objective-C"
    tar -C "$work" -xf "$package"
    echo "$want" > "$work/sim-swift/.archive"
    # Moved into place whole, so that nothing half done stays when this is stopped.
    rm -rf "$to/sim-swift" "$to/modules.stamp" "$to/modules.parts" "$to/ProtocolReferences.o"; mv "$work/sim-swift" "$to/sim-swift"
  fi
fi
S=$to/sim-swift

# Swift for Linux has a module of its own named Runtime, for backtraces. Apple's has none, and packages name theirs so (CombineCocoa).
rm -rf "$S"/usr/lib/swift/linux/Runtime.swiftmodule

if ! "$S/setup.sh" > "$logs/objc-setup.log" 2>&1; then
  say "Installing Ubuntu packages"
  "$root/scripts/install-packages.sh" clang lld libicu74 libxml2 \
      libxslt1.1 libgnutls30t64 libcurl4t64 libavahi-client3 libffi8 libzstd1 libuuid1 libgmp10 libsqlite3-dev > "$logs/objc-packages.log" 2>&1 ||
    { tail -20 "$logs/objc-packages.log" >&2; exit 1; }
  "$S/setup.sh" > "$logs/objc-setup.log" 2>&1 || { cat "$logs/objc-setup.log" >&2; exit 1; }
fi

# Every Swift object names the libraries it needs, and this compiler's driver hands all those names to the linker, which opens a library once
# for each name. An app with thousands of files hits Linux's limit of 65,530 mapped files that way ("Cannot allocate memory"). So each name
# stays once. simbuild does the same for stock Swift, whose driver can be told to use another tool.
rm -f "$S/usr/bin/swift-autolink-extract"
cat > "$S/usr/bin/swift-autolink-extract" <<'X'
#!/usr/bin/env bash
(exec -a swift-autolink-extract "$(dirname "$(readlink -f "$0")")/swift-frontend" "$@") || exit
words=("$@"); [[ $# != 1 || $1 != @* ]] || mapfile -t words < <(xargs printf '%s\n' < "${1#@}")  # A very long list comes in a file.
for ((i = 0; i + 1 < ${#words[@]}; i++)); do [ "${words[i]}" != -o ] || out=${words[i + 1]}; done
[ -z "${out:-}" ] || { awk '!/^-l/ || !seen[$0]++' "$out" > "$out.once" && mv "$out.once" "$out"; }
X
chmod +x "$S/usr/bin/swift-autolink-extract"

[ -z "$only" ] || exit 0

# What writes the report when an app crashes. The compiler has none, and stock Swift's works without its libraries.
report=$sim/swift/usr/libexec/swift/linux/swift-backtrace-static
[ ! -e "$report" ] || { mkdir -p "$S/usr/libexec/swift/linux"; ln -sfnr "$report" "$S/usr/libexec/swift/linux/swift-backtrace"; }

# The folder with UIKit also holds stock Swift's libraries, some under names that are used here too. So it isn't searched itself.
[ -d "$sim/build/uikit/lib" ] && uikit=$sim/build/uikit/lib || uikit=$sim/modules/uikit
core=libUIKitCore.so; [ -e "$uikit/$core" ] || core=libUIKit.so
mkdir -p "$to/uikit"; ln -sfn "$uikit/$core" "$to/uikit/$core"; [ $core = libUIKit.so ] || ln -sfn $core "$to/uikit/libUIKit.so"

# Foundation comes with the compiler, but the repo's version of it can be newer. UIKit, SwiftUI and the other modules have to be compiled by the compiler that uses them, and match the libraries in .sim.
if [ -e "$root/compiler/overlay/build-uikit.sh" ]; then
  now=$( (cd "$root" && find uikit/include uikit/src uikit-bridge swiftui/Sources frameworks compiler/overlay objc-frameworks xcode-build/runtime/os \( -name .build -o -name Tests -o -name __pycache__ \) -prune -o -type f -printf '%p %s %T@\n' | sort
    cat "$S/.archive") | sha256sum)
  if [ "$(cat "$to/modules.stamp" 2> /dev/null)" != "$now" ]; then
    # modules.parts holds the sources' stamp and the parts that are done, so a run that was stopped goes on from there
    if [ "$(head -1 "$to/modules.parts" 2> /dev/null)" = "$now" ]; then
      say "Going on with compiling the frameworks for it. Done already: $(tail -n +2 "$to/modules.parts" | paste -sd " " -)"
    else
      say "Compiling Foundation, UIKit, SwiftUI and the other frameworks for it, 10 to 15 minutes on four cores. This happens again only when they change"
      echo "$now" > "$to/modules.parts"
    fi
    rm -f "$to/toolchain.json" "$to/modules.stamp"
    export SWIFTC=$S/bin/swiftc GNUSTEP_PREFIX=$S/gnustep UIKIT_LIB=$to/uikit RENDERING=$sim/render SYMBOLS=$sim/symbols
    export ICU_INCLUDE=$sim/swift/usr/lib/swift
    headers=(libegl-dev libgles-dev libicu-dev libssl-dev)
    dpkg -s "${headers[@]}" > /dev/null 2>&1 || {
      "$root/scripts/install-packages.sh" "${headers[@]}" > "$logs/objc-packages.log" 2>&1 ||
        { tail -20 "$logs/objc-packages.log" >&2; exit 1; }; }
    build() {
      case $1 in
        foundation) "$root/compiler/overlay/build.sh" "$S/overlay";;
        # The versions of Apple's frameworks that Objective-C code calls
        objective-c) cmake --fresh -S "$root/objc-frameworks" -B "$to/frameworks" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER="$(command -v clang)" -DCMAKE_CXX_COMPILER="$(command -v clang++)" -DCMAKE_OBJC_COMPILER="$(command -v clang)" \
            -DGNUSTEP_PREFIX="$S/gnustep" -DSIMRENDER_LIBRARY="$sim/render/lib/libsimrender.so" -DOBJC_WEBKIT=OFF -DOBJC_METAL=OFF &&
          cmake --build "$to/frameworks" -j "$(nproc)" --target MediaFrameworks CommonCrypto CoreText;;
        frameworks) "$root/compiler/overlay/build-frameworks.py" "$S/overlay";;
        # For libraries that work only on Apple's systems, such as Firebase Analytics
        *) "$root/compiler/overlay/build-$1.sh" "$S/overlay";;
      esac > "$logs/objc-$1.log" 2>&1
    }
    # frameworks/ is last and long. The Objective-C part needs nothing from the others.
    build objective-c & other=$!
    for part in foundation uikit coredata swiftui frameworks stand-ins objective-c; do
      if [ $part != objective-c ] && grep -qx $part "$to/modules.parts"; then continue; fi
      start=$SECONDS
      if ! { [ $part = objective-c ] && wait $other || { [ $part != objective-c ] && build $part; }; }; then
        # Most apps can do without one of the many frameworks.
        [[ $part = frameworks || $part = stand-ins ]] && say "Some $part could not be compiled: $(sed -n "s/^FAILED \([^ ]*\).*/\1/p" "$logs/objc-$part.log" | paste -sd " " -). See $logs/objc-$part.log" ||
          { say "Could not compile them. The end of $logs/objc-$part.log:"; tail -25 "$logs/objc-$part.log" >&2; kill $other 2> /dev/null || true; exit 1; }
      fi
      say "Built $part in $((SECONDS - start)) s"; echo $part >> "$to/modules.parts"
    done
    echo "$now" > "$to/modules.stamp"; rm "$to/modules.parts"
  fi
fi

python3 -I - "$sim" "$S" "$to/uikit" "$root/objc-frameworks/include" > "$to/toolchain.new" <<'P'
import json, os, subprocess, sys
sim, s, uikit, headers = sys.argv[1:]
more = sim + '/objc/frameworks'
extra = os.path.isdir(headers) and os.path.isdir(more)
stand_ins = [l for l in ('FirebaseAnalytics', 'FirebaseCrashlytics', 'GoogleCast') if os.path.exists(s + f'/overlay/lib/lib{l}.so')]
# Written in Swift, for code in Objective-C too. Swift code links them by importing them.
shared = [l for l in ('swiftIOSurface', 'swiftMetal', 'swiftCoreVideo', 'swiftCoreImage', 'swiftSpriteKit', 'swiftSceneKit', 'swiftMetalPerformanceShaders', 'swift_Metal_UIKit', 'swiftMetalKit', 'swiftModelIO', 'swiftAudioToolbox', 'swiftAccelerate', 'swiftSimDarwin', 'swiftGameKit', 'swiftCoreMotion', 'swift_StoreKit_UIKit') if os.path.exists(s + f'/overlay/lib/lib{l}.so')]
stock = json.load(open(sim + '/toolchain.json'))
defines = ['-DGNUSTEP', '-DGNUSTEP_BASE_LIBRARY=1', '-DGNUSTEP_RUNTIME=1', '-D_NONFRAGILE_ABI=1', '-D_NATIVE_OBJC_EXCEPTIONS', '-fobjc-runtime=gnustep-2.0', '-fblocks']
# M_PI and usleep are there on iOS whatever the project's C standard is. Here -std=c99 would hide them.
defines += ['-D_DEFAULT_SOURCE']
# As Apple's clang, which knows them before any header is read. Swift reads C headers of packages that only ask for them.
platform = [f'-DTARGET_OS_{n}={v}' for v, names in ((1, 'IPHONE IOS SIMULATOR'), (0, 'OSX TV WATCH VISION MACCATALYST')) for n in names.split()]
# SIMFoundation.h has these as well, but modules made from an app's headers are read without it.
defines += [f'-DNS_{n}_IOS(...)=' for n in ('AVAILABLE', 'CLASS_AVAILABLE', 'ENUM_AVAILABLE', 'DEPRECATED', 'EXTENSION_UNAVAILABLE')]
libraries = [s + '/overlay/lib', uikit, sim + '/render/lib', sim + '/symbols/lib', s + '/gnustep/lib', *([more] if extra else [])]
frontend = s + '/usr/bin/swift-frontend'
# -sil-verify-none: unlike stock Swift, our compiler checks its own work, and stops at optional properties with an init accessor, as
# @ObservableState makes them. Stock Swift builds the same code, and the program is right.
versions = subprocess.run(['grep', '-qF', 'simulate-ios-version', frontend]).returncode == 0  # compiler-1 and compiler-2 lack the option
out = {k: stock[k] for k in ('hostSwift', 'hostSwiftc', 'metalCompiler', 'compiledLibrarySupport') if k in stock} | {
    'linuxPackages': ['console-kit', 'swift-atomics', 'swift-log', 'swift-nio', 'swift-numerics', 'swift-system'],
    'swiftc': s + '/bin/swiftc', 'sourceRewriter': [sim + '/modules/uikit/simrewrite', '--only-casts'], 'objcInterop': True, 'implicitImports': ['_CombineNames', 'Security'], 'nativePlatformConditions': True, 'simulatesIOSVersion': versions,
    'swiftFlags': ['-D', 'TAPSIM', '-D', 'SIM_OBJC_RUNTIME', '-Xfrontend', '-enable-objc-interop', '-Xfrontend', '-disable-ast-verifier', '-Xfrontend', '-sil-verify-none', '-Xfrontend', '-disable-round-trip-debug-types', '-Xfrontend', '-simulate-ios',
                   '-Xfrontend', '-enable-cross-import-overlays', '-plugin-path', sim + '/modules/uikit/plugins',  # macros that are newer than the compiler's package
                   *(w for d in [*defines, '-Wno-nullability-completeness', '-Wno-ambiguous-macro', *platform, '-D__nonnull(x)='] for w in ('-Xcc', d))],
    # For plain C and C++. F_GETOWN changes nothing and answers 0, as in SIMFoundation.h: Realm gives up when F_FULLFSYNC is refused. Apple's headers declare strdup and the like also with -std=c11.
    'clangFlags': ['-DF_FULLFSYNC=F_GETOWN', '-DF_BARRIERFSYNC=F_GETOWN', '-D_DEFAULT_SOURCE', '-fblocks'],
    # What an Objective-C exception's type starts with, by its name on Apple's systems. Crash reporters compare with it.
    'objcFlags': [*defines, '-Dobjc_ehtype_vtable=_ZTVN7gnustep7libobjc22__objc_class_type_infoE', '-fexceptions', '-fobjc-exceptions', '-Wno-error=int-conversion', '-Wno-c++11-narrowing',  # pthread_t is a pointer on Apple's systems and a number here, so a 0 for it can be narrowed
                  '-fconstant-string-class=NSConstantString',
                  *(['-include', headers + '/SIMFoundation.h'] if extra else [])],
    'moduleSearchPaths': [s + '/overlay/include', s + '/overlay/essentials'], 'headerSearchPaths': [s + '/overlay/include', s + '/overlay/essentials', s + '/overlay/stand-ins/include', *([headers] if extra else [])],
    'librarySearchPaths': libraries, 'runtimeLibraryPaths': [s + '/usr/lib/swift/linux', *libraries],
    'linkFlags': ['-use-ld=lld', '-lswiftFoundationEssentials', '-lswiftFoundationInternationalization', '-lswiftDispatch', '-ldispatch', '-lm', '-lUIKit',
                  # Loaded only by what calls them
                  *(['-Xlinker', '--as-needed', *('-l' + l for l in ('CoreFoundation', 'ImageIO', 'MediaFrameworks', 'CommonCrypto', 'CoreText')), *('-l' + l for l in stand_ins + shared), '-Xlinker', '--no-as-needed'] if extra else []),
                  '-lgnustep-base', '-lobjc'],
    'modulePathsWhenImported': {m: [s + '/overlay/darwin/include'] for m in ('Darwin', 'MachO')} | {l: [s + '/overlay/stand-ins/include'] for l in stand_ins},
    'environment': {k: v for k, v in stock.get('environment', {}).items() if k != 'SWIFTUI_HOST'}}
json.dump(out, sys.stdout, indent=2)
P
cmp -s "$to/toolchain.new" "$to/toolchain.json" && rm "$to/toolchain.new" || mv "$to/toolchain.new" "$to/toolchain.json"
