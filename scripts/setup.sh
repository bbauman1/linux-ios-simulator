#!/bin/bash
# Builds everything the simulator needs into .sim/, from source. Run it through `./tapsim setup`.
# Running it again only rebuilds the parts whose sources changed.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD; sim=$root/.sim; logs=$sim/logs; stamps=$sim/stamps
mkdir -p "$logs" "$stamps"
. /etc/os-release
[ "${VERSION_ID:-}" = 24.04 ] || echo "Warning: this is only tested on Ubuntu 24.04"

packages=(ffmpeg poppler-utils librsvg2-bin clang cmake lld ninja-build generate-ninja pkg-config git curl rsync python3 binutils
  libheif1 libheif-plugin-libde265 libheif-plugin-aomdec libheif-plugin-x265 libheif-plugin-aomenc
  libharfbuzz-dev libicu-dev libfreetype-dev libpng-dev libjpeg-turbo8-dev libwebp-dev libexpat1-dev zlib1g-dev
  libcurl4-openssl-dev libxml2-dev libncurses-dev libsqlite3-dev libstdc++-13-dev libedit2 python3-pil
  hyphen-en-us autoconf automake build-essential libffi-dev libgnutls28-dev libxslt1-dev libssl-dev tzdata uuid-dev
  fonts-inter fonts-jetbrains-mono fonts-liberation fonts-dejavu-core fonts-noto-color-emoji fonts-noto-core fonts-noto-cjk)
[ -z "${SIM_QUICK_BUILD:-}" ] || packages+=(ccache)  # see below
if ! dpkg -s "${packages[@]}" > /dev/null 2>&1; then
  echo "Installing Ubuntu packages"
  scripts/install-packages.sh "${packages[@]}" > "$logs/packages.log" 2>&1 || { tail -20 "$logs/packages.log"; exit 1; }
fi
# A download that stands still for a minute ends with an error, instead of holding everything up.
export GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=60
node -e 'const [a, b] = process.versions.node.split("."); process.exit(a > 22 || (a == 22 && b >= 18) ? 0 : 1)' 2> /dev/null \
  || { echo "Node.js 22.18 or later is needed. See https://nodejs.org/en/download"; exit 1; }

# For merge.py, which only needs to know whether everything builds and starts: modules without optimizing, and
# C files that were compiled before from a cache.
if [ -n "${SIM_QUICK_BUILD:-}" ]; then
  export SWIFT_OPT=-Onone CCACHE_MAXSIZE=2G
  for l in C CXX OBJC OBJCXX; do export CMAKE_${l}_COMPILER_LAUNCHER=ccache; done
fi

# part <name> "<source folders>" <function>: runs the function unless these sources were built before.
part() {
  local name=$1 sources=$2 build=$3 now start=$SECONDS
  now=$( { declare -f "$build"; git ls-files -co --exclude-standard -- $sources | sort | while read -r f; do [ ! -f "$f" ] || sha256sum "$f"; done
    # Everything else depends on the compiler, which must not depend on itself.
    [ "$name" = swift ] || { cat "$stamps/swift"; echo -n "${SIM_QUICK_BUILD:+quick}"; }; } | sha256sum)
  if [ "$(cat "$stamps/$name" 2> /dev/null)" = "$now" ]; then return; fi
  # A build that is stopped halfway must not pass for the one before it.
  rm -f "$stamps/$name"
  # Not inside an `if`, where bash would ignore set -e.
  set +e; ( set -e; "$build" ) > "$logs/$name.log" 2>&1; local status=$?; set -e
  if [ $status = 0 ]; then
    echo "$now" > "$stamps/$name"
    echo "Built $name in $((SECONDS - start)) s"
  else
    echo "Could not build $name. The end of $logs/$name.log:"; tail -25 "$logs/$name.log" | cut -c1-200
    # The end is often only warnings, as several files are compiled at once. These go last, because the merge test passes on the end.
    local errors; errors=$(grep -E 'error: |did not build|undefined (reference|symbol)' "$logs/$name.log" | grep -v '^ *|' | awk '!seen[$0]++' | head -12 | cut -c1-250) || true
    [ -z "$errors" ] || printf 'The first errors in it:\n%s\n' "$errors"
    return 1
  fi
}
finish() { local failed=0 job; for job in "$@"; do wait "$job" || failed=1; done; [ $failed = 0 ] || exit 1; }

renderer() {
  rendering/scripts/build-skia.sh "$sim/skia"
  cmake --fresh -G Ninja -S rendering -B "$sim/build/rendering" -DSKIA_DIR="$sim/skia" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_CXX_COMPILER=/usr/bin/clang++
  ninja -C "$sim/build/rendering"
  mkdir -p "$sim/render/lib"; rm -rf "$sim/render/include"
  cp -r rendering/include "$sim/render/include"
  install -m 755 "$sim/build/rendering/libsimrender.so" "$sim/render/lib/"
}
icons() {
  cmake --fresh -G Ninja -S symbols -B "$sim/build/symbols" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=/usr/bin/clang
  ninja -C "$sim/build/symbols"
  mkdir -p "$sim/symbols/lib"; rm -rf "$sim/symbols/include"
  cp -r symbols/include "$sim/symbols/include"
  install -m 755 "$sim/build/symbols/libsimsymbols.so" "$sim/symbols/lib/"
}
viewer() {
  mkdir -p "$sim/render/lib"
  /usr/bin/clang -O2 -Wall -fPIC -shared -o "$sim/render/lib/libsimdate.so" viewer/clock/simdate.c
  cd viewer && npm ci --no-audit --no-fund
}
swift_toolchain() { python3 -I scripts/fetch-swift.py "$sim/swift" && "$sim/swift/usr/bin/swift" --version; }
simbuild() {
  swift build --package-path xcode-build --scratch-path "$sim/build/simbuild" -c release --product simbuild
}
# A folder of modules is replaced as a whole, so nothing stale stays behind. Apps built with the old one would crash.
# Built apps no longer fit new modules. What they saved stays.
replace() { [ ! -d "$sim/apps" ] || find "$sim/apps" -mindepth 2 -maxdepth 2 ! -name Data -exec rm -rf {} +; rm -rf "$sim/modules/$1"; mkdir -p "$sim/modules"; mv "$sim/modules/.new-$1" "$sim/modules/$1"; }
swiftui() {
  rm -rf "$sim/modules/.new-swiftui"
  SIMRENDER_DIR=$sim/render SIMSYMBOLS_DIR=$sim/symbols SIMFRAMEWORKS_DIR=$sim/modules/frameworks swiftui/scripts/build-module.sh "$sim/modules/.new-swiftui"
  replace swiftui
}
os_modules() { rm -rf "$sim/modules/.new-os"; xcode-build/runtime/os/build.sh "$sim/modules/.new-os"; replace os; }
frameworks() {
  rm -rf "$sim/modules/.new-frameworks"
  SIMRENDER_DIR=$sim/render frameworks/scripts/build.sh "$sim/modules/.new-frameworks"
  replace frameworks
}
# One library of Swift's Foundation, changed so that apps start in US English and follow -AppleLocale and -AppleLanguages.
foundation() { frameworks/scripts/build-foundation.sh "$sim/foundation"; }
# The Objective-C runtime and Foundation under UIKit.
objc_runtime() {
  apt-get() { :; }; export -f apt-get  # the packages it wants are in the list above
  PREFIX=$sim/gnustep SRC=$sim/build/gnustep/src BUILD=$sim/build/gnustep/build bash uikit/scripts/setup-runtime.sh
}
uikit() {
  rm -rf "$sim/build/uikit"  # leftovers of an older layout can break the build
  SWIFT_USR=$sim/swift/usr GNUSTEP=$sim/gnustep FRAMEWORKS=$sim/modules/frameworks RENDERING=$sim/render SYMBOLS=$sim/symbols \
    SWIFTUI=$sim/modules/swiftui SIMLINK_DIR=$root/viewer/link uikit-bridge/scripts/build.sh "$sim/build/uikit"
  rm -rf "$sim/modules/.new-uikit"; mkdir -p "$sim/modules"
  cp -r "$sim/build/uikit/lib" "$sim/modules/.new-uikit"
  install -m 755 "$sim/build/uikit/simrewrite" "$sim/modules/.new-uikit/"
  cp "$sim/build/uikit/selectors.json" "$sim/modules/.new-uikit/"
  replace uikit
}

# Compiled Swift modules only work with the compiler that made them, so it comes first.
part swift scripts/fetch-swift.py swift_toolchain
part renderer "rendering objc-frameworks/metal" renderer & a=$!
part icons symbols icons & b=$!
part viewer "viewer/package.json viewer/package-lock.json viewer/clock" viewer & c=$!
part objc-runtime uikit/scripts/setup-runtime.sh objc_runtime & d=$!
finish $a $b $c $d
export PATH=$sim/swift/usr/bin:$PATH
part os xcode-build/runtime/os os_modules & a=$!
part frameworks "frameworks rendering/include objc-frameworks/src/MetalDraw.cpp objc-frameworks/src/MetalDraw.h objc-frameworks/src/MetalBlocks.cpp objc-frameworks/src/MetalBlocks.h objc-frameworks/src/third_party objc-frameworks/metal" frameworks & b=$!
part simbuild "xcode-build/Sources xcode-build/Package.swift xcode-build/Package.resolved" simbuild & c=$!
part foundation "frameworks/patches frameworks/scripts/build-foundation.sh" foundation & d=$!
finish $a $b $c $d
under_swiftui="frameworks objc-frameworks/src/MetalDraw.cpp objc-frameworks/src/MetalDraw.h objc-frameworks/src/MetalBlocks.cpp objc-frameworks/src/MetalBlocks.h objc-frameworks/src/third_party objc-frameworks/metal rendering/include symbols/include viewer/link swiftui"
part swiftui "$under_swiftui" swiftui & a=$!
finish $a
part uikit "$under_swiftui uikit/include uikit/src uikit/CMakeLists.txt uikit-bridge" uikit & a=$!
finish $a

scripts/write-toolchain.sh "$sim"
echo "Ready. Try: ./tapsim run test-apps/03-contacts-swiftui"
