#!/usr/bin/env bash
# Compiles the test apps with our compiler and plays their flows, four at a time. Pictures land in OUT/<app>.
# usage: SWIFTC=path SWIFT_LIB=dir-with-libswiftCore UIKIT_LIB=dir RENDERING=dir SYMBOLS=dir [SIMBUILD=path] tests/apps.sh OVERLAY_DIR OUT [pattern]
# OVERLAY_DIR needs build-uikit.sh and build-swiftui.sh. Without SIMBUILD, apps have no asset catalogs.
set -euo pipefail
export OV=$(realpath "$1"); mkdir -p "$2"; export OUT=$(realpath "$2"); pattern=${3:-*}; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}
export TAPSIM_METALC=$(realpath "$(dirname "$0")/../../objc-frameworks/metal/metalc")
export APPS=$(realpath "$(dirname "$0")/../../test-apps") SWIFTC UIKIT_LIB SIMBUILD=${SIMBUILD:-}
export LIBS=$SWIFT_LIB:$OV/lib:$UIKIT_LIB:$RENDERING/lib:$SYMBOLS/lib:$G/lib
one() {
  local a=$1 app=$OUT/$1.app shots=$OUT/$1 F; rm -rf "$app" "$shots"; mkdir -p "$app/Resources" "$shots"
  mapfile -t F < "$OV/flags"
  find "$APPS/$a/Sources" -name '*.swift' -print0 | xargs -0 "$SWIFTC" "${F[@]}" -L "$UIKIT_LIB" -Xlinker -rpath-link -Xlinker "$LIBS" -lUIKit -module-name App -parse-as-library -o "$app/$a" > "$shots/build.log" 2>&1 ||
    { echo "FAIL $a doesn't build"; grep -m5 'error:' "$shots/build.log"; return 0; }
  find "$APPS/$a/Sources" -type f ! -name '*.swift' ! -path '*.xcassets/*' -exec cp {} "$app/Resources/" \;
  local catalog; catalog=$(find "$APPS/$a/Sources" -name '*.xcassets' | head -1)
  if [ "$catalog" ] && [ "$SIMBUILD" ]; then
    echo "{\"catalogs\":[\"$catalog\"]}" > "$shots/assets.json"; "$SIMBUILD" tool assets --spec "$shots/assets.json" --output "$app/Assets.simassets" > /dev/null
  fi
  local shaders; mapfile -t shaders < <(find "$APPS/$a/Sources" -name '*.metal')
  [ ${#shaders[@]} = 0 ] || TAPSIM_CLANG=$(command -v clang) "$TAPSIM_METALC" -o "$app/default.metallib" "${shaders[@]}" > "$shots/metal.log" 2>&1 || { echo "FAIL $a: its shaders don't compile, see $shots/metal.log"; return 0; }
  python3 -I - "$APPS/$a/flow.json" "$app/$a" "$shots" "$a" <<'P'
import json, os, subprocess, sys, tempfile
flow, program, out, name = sys.argv[1:]
script = json.load(open(flow)); bad, scenarios = [], script["scenarios"]
pad = script.get("devices", [""])[0].startswith("ipad"); device = {"SIM_DEVICE": "ipadpro11", "SIM_IOS": "18"} if pad else {"SIM_DEVICE": "iphone16"}
for i, s in enumerate(scenarios):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as home:
        for d in "Documents", "Library/Caches", "tmp": os.makedirs(f"{home}/{d}")
        env = dict(os.environ, LD_LIBRARY_PATH=os.environ["LIBS"], HOME=home, SIM_FLOW=flow, SIM_SCENARIO=str(i), SIM_OUT=out, SIM_SCHEME="light", SIM_LABEL=name, **device, **s.get("env", {}))
        with open(f"{out}/{i}.log", "wb") as log:
            try: code = subprocess.run([program, *s.get("args", [])], env=env, stdout=log, stderr=subprocess.STDOUT, timeout=100).returncode
            except subprocess.TimeoutExpired: code = "timeout"
        if code: bad.append(f"scenario {i}: exit {code}, see {out}/{i}.log")
print(("FAIL" if bad else "ok  "), name, f"{len(scenarios) - len(bad)}/{len(scenarios)}", *bad)
P
}
export -f one
mapfile -t F < "$OV/flags"; mkdir -p "$OUT/names"
"$SWIFTC" "${F[@]}" -Xfrontend -simulate-ios -swift-version 4 -parse-as-library -typecheck "$(dirname "$APPS")/compiler/tests/uikit_swift4.swift" > "$OUT/names/swift4.log" 2>&1 || { echo "FAIL old names in Swift 4"; grep -m5 error: "$OUT/names/swift4.log"; exit 1; }
"$SWIFTC" "${F[@]}" -Xfrontend -simulate-ios -L "$UIKIT_LIB" -Xlinker -rpath-link -Xlinker "$LIBS" -lUIKit "$(dirname "$APPS")/compiler/tests/uikit_names.swift" -o "$OUT/names/names" > "$OUT/names/build.log" 2>&1 ||
  { grep -m5 'error:' "$OUT/names/build.log"; exit 1; }
LD_LIBRARY_PATH=$LIBS "$OUT/names/names"
# Casts between UIFont and CTFont need the rewriter from setup. SIMREWRITE says where it is.
rewriter=${SIMREWRITE:-$(dirname "$APPS")/.sim/modules/uikit/simrewrite}
for t in library-names member-names; do
  source=$(realpath "$(dirname "$APPS")/uikit-bridge/Tests/$t.swift"); defined=()
  if grep -qsa only-casts "$rewriter"; then
    "$rewriter" --only-casts --output "$OUT/names" "$source"; source=$OUT/names$source; defined=(-D REWRITTEN)
  else echo "Casts between UIFont and CTFont aren't tested: no simrewrite, see SIMREWRITE"; fi
  "$SWIFTC" "${defined[@]}" -parse-as-library "${F[@]}" -Xfrontend -simulate-ios -L "$UIKIT_LIB" -Xlinker -rpath-link -Xlinker "$LIBS" -lUIKit "$source" -o "$OUT/names/$t" > "$OUT/names/$t.log" 2>&1 ||
    { grep -m5 'error:' "$OUT/names/$t.log"; exit 1; }
  LD_LIBRARY_PATH=$LIBS "$OUT/names/$t"
done
(cd "$APPS"; ls -d $pattern-uikit $pattern-swiftui) | xargs -P4 -I{} bash -c 'one {}' | tee "$OUT/results"
! grep -q FAIL "$OUT/results"
