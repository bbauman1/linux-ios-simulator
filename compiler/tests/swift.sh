#!/usr/bin/env bash
# Runs the Swift tests: usage SWIFTC=path SWIFT_LIB=dir-with-libswiftCore tests/swift.sh OVERLAY_DIR
# OVERLAY_DIR comes from overlay/build.sh.
set -euo pipefail
ov=$(realpath "$1"); cd "$(dirname "$0")"; G=${GNUSTEP_PREFIX:-/opt/openswift/gnustep}; O=$(mktemp -d); trap 'rm -rf "$O" 2> /dev/null || { sleep 2; rm -rf "$O"; }' EXIT  # a browser can take a moment to stop writing
mapfile -t F < "$ov/flags"; export LD_LIBRARY_PATH=$SWIFT_LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
quiet() { "$@" > "$O/log" 2>&1 || { grep -E "error|undefined" "$O/log"; exit 1; }; }
# Three at a time; the results are printed in order.
one() { local t=$1; shift; { "$SWIFTC" "${F[@]}" -O "$@" "$t.swift" -o "$O/$t" > "$O/$t.log" 2>&1 && "$O/$t" > "$O/$t.out" 2>&1; } || echo "$t" >> "$O/failed"; }
names=(interop_basic interop_foundation interop_apps interop_files interop_subclasses interop_predicates interop_names interop_text interop_corefoundation interop_units interop_protocols interop_generic_parents interop_delegates interop_threads interop_numbers interop_words interop_decimals interop_suites interop_watching)
whole=(interop_sessions interop_first_use interop_async interop_dispatch interop_memory interop_values interop_main_loop interop_messages)
for t in "${names[@]}" "${whole[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-3}" ]; do wait -n || true; done
  case " ${whole[*]} " in *" $t "*) one "$t" -parse-as-library & ;; *) one "$t" & ;; esac
done
wait
for t in "${names[@]}" "${whole[@]}"; do echo "== $t"; grep -E "error|undefined" "$O/$t.log" || true; cat "$O/$t.out" 2>/dev/null || true; done
[ ! -e "$O/failed" ] || { echo "FAIL $(tr '\n' ' ' < "$O/failed")"; exit 1; }
if [ -n "${UIKIT_LIB:-}" ]; then
  libs=$UIKIT_LIB:${RENDERING:-}/lib:${SYMBOLS:-}/lib
  for t in interop_structs interop_spaces interop_ui_threads; do
    echo "== $t"
    quiet "$SWIFTC" "${F[@]}" -O $t.swift -L "$UIKIT_LIB" -lUIKit -Xlinker -rpath-link -Xlinker "$libs:$ov/lib:$G/lib" -o "$O/uikit"; LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/uikit"
  done
fi
echo "== many network requests"
quiet "$SWIFTC" "${F[@]}" -O requests/main.swift -o "$O/requests"
quiet "$SWIFTC" "${F[@]}" -swift-version 5 requests/protocols.swift -o "$O/protocols"
quiet "$SWIFTC" "${F[@]}" -swift-version 5 -typecheck optionals.swift && echo "ok   optional members"
quiet "$SWIFTC" "${F[@]}" -I "$ov/darwin/include" macho.swift -o "$O/macho" && "$O/macho"
python3 -I requests/server.py > "$O/port" & server=$!
for _ in $(seq 50); do [ -s "$O/port" ] && break; sleep 0.1; done
"$O/requests" "$(cat "$O/port")" || { kill $server; exit 1; }
"$O/protocols" "$(cat "$O/port")" || { kill $server; exit 1; }
kill $server
echo "== mixed Swift and Objective-C"
C=("$SWIFTC" "${F[@]}" -module-name Mixed -parse-as-library -import-objc-header mixed/Legacy.h)
quiet "${C[@]}" -emit-module -emit-module-path "$O/Mixed.swiftmodule" -emit-objc-header -emit-objc-header-path "$O/Mixed-Swift.h" mixed/Main.swift
quiet "${C[@]}" -c mixed/Main.swift -o "$O/Main.o"
quiet clang -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NONFRAGILE_ABI=1 -D_NATIVE_OBJC_EXCEPTIONS -fobjc-runtime=gnustep-2.0 \
  -fblocks -fobjc-arc -fexceptions -fobjc-exceptions -fconstant-string-class=NSConstantString -I. -Imixed -I"$O" -I"$G/include" -c mixed/Legacy.m -o "$O/Legacy.o"
quiet "$SWIFTC" "${F[@]}" "$O/Main.o" "$O/Legacy.o" -o "$O/mixed"; "$O/mixed"
echo "== Objective-C classes with a superclass in Swift"
quiet "$SWIFTC" "${F[@]}" -O -parse-as-library -emit-library -emit-module -module-name Family -emit-module-path "$O/Family.swiftmodule" -emit-objc-header-path "$O/Family-Swift.h" heirs/Elder.swift -o "$O/libFamily.so"
printf 'module Family {\n  header "Family-Swift.h"\n  export *\n}\n' > "$O/module.modulemap"
S='-DSWIFT_CLASS(name)=__attribute__((objc_runtime_name(name)))'   # The generated header forbids subclasses.
quiet clang -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NONFRAGILE_ABI=1 -D_NATIVE_OBJC_EXCEPTIONS -fobjc-runtime=gnustep-2.0 -fblocks -fobjc-arc -fPIC \
  -fexceptions -fobjc-exceptions -fconstant-string-class=NSConstantString "$S" '-DSWIFT_CLASS_NAMED(name)=' -Iheirs -I"$O" -I"$G/include" -c heirs/Kid.m -o "$O/Kid.o"
quiet "$SWIFTC" "${F[@]}" -O -I "$O" -Xcc "$S" -Xcc '-DSWIFT_CLASS_NAMED(name)=' -import-objc-header heirs/Kid.h heirs/main.swift "$O/Kid.o" -L "$O" -lFamily -o "$O/heirs"
LD_LIBRARY_PATH=$O:$LD_LIBRARY_PATH "$O/heirs"
# A library that showed this name would take the place of another library's class.
if nm -D "$O/libFamily.so" | grep -E "_OBJC_(REF_)?CLASS_Quiet"; then echo "FAIL a class without a name for Objective-C shows its short name"; exit 1; fi
echo "== names that iOS versions take away"
mkdir "$O/versions"; V=(-Xfrontend -simulate-ios -Xfrontend -simulate-ios-version -Xfrontend)
quiet "$SWIFTC" "${F[@]}" "${V[@]}" 13.0 -parse-as-library -emit-library -emit-module -module-name Older versions/Older.swift -emit-module-path "$O/versions/Older.swiftmodule" -o "$O/versions/libOlder.so"
quiet "$SWIFTC" "${F[@]}" "${V[@]}" 17.0 -parse-as-library -emit-library -emit-module -module-name Newer versions/Newer.swift -emit-module-path "$O/versions/Newer.swiftmodule" -o "$O/versions/libNewer.so"
M=("$SWIFTC" "${F[@]}" -swift-version 6 -Xfrontend -import-module -Xfrontend ObjectiveC -I "$O/versions" -L "$O/versions" -lOlder -lNewer versions/main.swift -o "$O/versions/main")
quiet "${M[@]}" "${V[@]}" 17.0; LD_LIBRARY_PATH=$O/versions:$LD_LIBRARY_PATH "$O/versions/main"
if "${M[@]}" "${V[@]}" 16.4 > "$O/log" 2>&1 || ! grep -q "'Bindable' is ambiguous" "$O/log"; then echo "FAIL the name must still be there on iOS 16"; exit 1; fi
echo "== Objective-C with modules"
quiet clang -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NONFRAGILE_ABI=1 -D_NATIVE_OBJC_EXCEPTIONS -fobjc-runtime=gnustep-2.0 -fblocks -fobjc-arc \
  -fexceptions -fobjc-exceptions -fmodules -fmodules-cache-path="$O/modules" -I"$ov/include" -I"$ov/essentials" modules.m -o "$O/modules-test" -L"$ov/lib" -lswiftFoundation -L"$G/lib" -Wl,-rpath,"$ov/lib:$G/lib:$(dirname "$SWIFTC")/../usr/lib/swift/linux" -Wl,--allow-shlib-undefined -ldispatch -lgnustep-base -lobjc
"$O/modules-test"
echo "== a separately built framework, then a newer version of it"
for v in 1 2; do
  mkdir "$O/kit$v"; quiet "$SWIFTC" "${F[@]}" -DV$v -O -swift-version 5 -parse-as-library -enable-library-evolution -emit-library -emit-module -module-name Kit -Xlinker -soname=libKit.so \
    -emit-module-path "$O/kit$v/Kit.swiftmodule" -emit-module-interface-path "$O/kit$v/Kit.swiftinterface" -o "$O/kit$v/libKit.so" framework/Kit.swift
done
mkdir "$O/interface"; cp "$O/kit1/Kit.swiftinterface" "$O/interface/" # what a shipped framework has
quiet "$SWIFTC" "${F[@]}" -O -I "$O/interface" -L "$O/kit1" -lKit -module-name main framework/main.swift -o "$O/uses-kit"
for v in 1 2; do LD_LIBRARY_PATH=$O/kit$v:$LD_LIBRARY_PATH "$O/uses-kit"; done
if [ -e "$ov/include/CoreData.swiftmodule" ] && [ -d ../../frameworks/Tests ]; then
  echo "== Core Data with @NSManaged"
  python3 -I coredata.py ../../frameworks/Tests/CoreDataTests.swift "$O/CoreDataTests.swift"
  quiet "$SWIFTC" "${F[@]}" -swift-version 5 -parse-as-library "$O/CoreDataTests.swift" ../../frameworks/Tests/Support/Check.swift -o "$O/coredata"
  mkdir "$O/home"; (cd ../../frameworks/Tests; HOME=$O/home "$O/coredata")
  quiet "$SWIFTC" "${F[@]}" -O -swift-version 5 interop_coredata_threads.swift -o "$O/cdthreads"; "$O/cdthreads"
fi
if [ -e "$ov/include/CoreData/CoreData.h" ]; then
  echo "== Core Data from Objective-C"
  quiet clang -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NONFRAGILE_ABI=1 -D_NATIVE_OBJC_EXCEPTIONS -fobjc-runtime=gnustep-2.0 -fblocks -fobjc-arc \
    -fexceptions -fobjc-exceptions -fmodules -fmodules-cache-path="$O/modules" -Wno-nullability-completeness -I"$ov/include" -I"$ov/essentials" -c coredata/Notes.m -o "$O/Notes.o"
  quiet "$SWIFTC" "${F[@]}" -swift-version 5 -Xcc -Wno-nullability-completeness -I coredata coredata/main.swift "$O/Notes.o" -o "$O/notes"
  mkdir -p "$O/home"; HOME=$O/home "$O/notes"
fi
# OBJC_FRAMEWORKS: where objc-frameworks/ was built
if [ -e "$ov/include/WebKit/WebKit.h" ] && [ -n "${UIKIT_LIB:-}" ] && [ -n "${OBJC_FRAMEWORKS:-}" ]; then
  echo "== Swift frameworks from Objective-C"
  C=(clang -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NONFRAGILE_ABI=1 -D_NATIVE_OBJC_EXCEPTIONS -fobjc-runtime=gnustep-2.0 -fblocks -fobjc-arc \
    -fexceptions -fobjc-exceptions -fconstant-string-class=NSConstantString -fmodules -fmodules-cache-path="$O/modules2" -Wno-nullability-completeness -include ../../objc-frameworks/include/SIMFoundation.h \
    -I"$ov/include" -I"$ov/essentials" -I../../objc-frameworks/include)
  quiet "${C[@]}" -c objc_frameworks.m -o "$O/objc_frameworks.o"; quiet "${C[@]}" -c web/Reader.m -o "$O/Reader.o"
  libs=$UIKIT_LIB:$OBJC_FRAMEWORKS:${RENDERING:-}/lib:${SYMBOLS:-}/lib; mkdir -p "$O/home"
  L=(-L "$UIKIT_LIB" -L "$OBJC_FRAMEWORKS" -lUIKit -lswiftUIKit -lswiftWebKit -lswiftCoreLocation -lswiftUserNotifications -lswiftImageIO -lswiftCoreSpotlight -lswiftAuthenticationServices -lswiftSafariServices -lswiftDeviceCheck -lswiftStoreKit -lswiftLocalAuthentication \
    -lswiftAVFoundation -lswiftCoreMedia -lCoreFoundation -lImageIO -lCoreText -lMediaFrameworks \
    -Xlinker --allow-shlib-undefined)
  quiet "$SWIFTC" "${F[@]}" "$O/objc_frameworks.o" "${L[@]}" -o "$O/objc_frameworks"
  quiet "${C[@]}" -c audio_toolbox.m -o "$O/audio_toolbox.o"; quiet "$SWIFTC" "${F[@]}" "$O/audio_toolbox.o" "${L[@]}" -lswiftAudioToolbox -ldispatch -lm -o "$O/audio_toolbox"
  quiet "${C[@]}" -c c_streams.m -o "$O/c_streams.o"; quiet "$SWIFTC" "${F[@]}" "$O/c_streams.o" "${L[@]}" -lswiftAudioToolbox -lswiftAccelerate -ldispatch -lm -o "$O/c_streams"
  quiet "$SWIFTC" "${F[@]}" -I ../../objc-frameworks/include -import-objc-header web/Reader.h web/main.swift "$O/Reader.o" "${L[@]}" -o "$O/web"
  HOME=$O/home LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/objc_frameworks"
  quiet "${C[@]}" -c mapkit.m -o "$O/mapkit.o"; quiet "$SWIFTC" "${F[@]}" "$O/mapkit.o" "${L[@]}" -lswiftMapKit -lswiftCoreLocation -lswiftUserNotifications -ldispatch -lm -o "$O/mapkit"
  HOME=$O/home SIM_NETWORK=none SIM_LOCATION=1,1 SIM_NOTIFICATIONS=allow LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/mapkit"
  quiet clang++ -std=gnu++17 -fblocks -include SIMAppleCxx.h -DF_FULLFSYNC=F_GETOWN -DF_BARRIERFSYNC=F_GETOWN -I../../objc-frameworks/include -I../../uikit/include -I"$ov/include" -I"$ov/essentials" -c apple_cxx.cpp -o "$O/apple_cxx.o"
  quiet "$SWIFTC" "${F[@]}" "$O/apple_cxx.o" "${L[@]}" -lstdc++ -o "$O/apple_cxx"
  LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/apple_cxx"
  # Objective-C++ of such a package gets both headers in front
  echo "#import <Foundation/Foundation.h>" | quiet clang++ "${C[@]:1}" -fno-modules -std=gnu++17 -x objective-c++ -include SIMAppleCxx.h -fsyntax-only -
  HOME=$O/home LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/audio_toolbox"
  HOME=$O/home LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/c_streams"
  HOME=$O/home LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/web"
  if [ -e "$ov/include/Metal/Metal.h" ]; then
    quiet "${C[@]}" -Wno-deprecated-declarations -fsyntax-only metal/Painter.m metal/Game.m  # with modules, as most apps are built
    quiet "${C[@]}" -fno-modules -Wno-deprecated-declarations -c metal/Painter.m -o "$O/Painter.o"
    quiet "${C[@]}" -fno-modules -Wno-deprecated-declarations -c metal/Game.m -o "$O/Game.o"
    quiet "$SWIFTC" "${F[@]}" -Xcc -I"$ov/include" -Xcc -I"$ov/essentials" -Xcc -I../../objc-frameworks/include -I metal metal/main.swift "$O/Painter.o" "$O/Game.o" \
      -L "$UIKIT_LIB" -L "$OBJC_FRAMEWORKS" -lUIKit -lMediaFrameworks -lCoreFoundation -lswiftMetalPerformanceShaders -lswiftCoreImage -lswiftSceneKit -lswiftSpriteKit -lswiftGameKit -Xlinker --allow-shlib-undefined -o "$O/metal"
    TAPSIM_METALC=$(realpath ../../objc-frameworks/metal/metalc) HOME=$O/home LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/metal"
  fi
  if [ -e "$ov/include/CoreMedia/CoreMediaTypes.h" ]; then  # a library whose header brings Core Media along
    quiet "${C[@]}" -fsyntax-only media/Frames.m
    quiet "${C[@]}" -fno-modules -c media/Frames.m -o "$O/Frames.o"
    quiet "$SWIFTC" "${F[@]}" -Xcc -I"$ov/include" -Xcc -I"$ov/essentials" -Xcc -I../../objc-frameworks/include -I media media/main.swift "$O/Frames.o" \
      -L "$UIKIT_LIB" -L "$OBJC_FRAMEWORKS" -lUIKit -lMediaFrameworks -lCoreFoundation -lswiftCoreMedia -lswiftCoreVideo -Xlinker --allow-shlib-undefined -o "$O/media"
    HOME=$O/home LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/media"
    echo "Objective-C and Swift share players"
    quiet "${C[@]}" -fno-modules -c players/Players.m -o "$O/Players.o"
    quiet "$SWIFTC" "${F[@]}" -Xcc -I"$ov/include" -Xcc -I"$ov/essentials" -Xcc -I../../objc-frameworks/include -I players players/main.swift ../../frameworks/Tests/Support/Ear.swift "$O/Players.o" \
      -L "$UIKIT_LIB" -L "$OBJC_FRAMEWORKS" -lUIKit -lMediaFrameworks -lCoreFoundation -lswiftAVFoundation -lswiftCoreMedia -lswiftCoreVideo -Xlinker --allow-shlib-undefined -o "$O/players"
    HOME=$O/home LD_LIBRARY_PATH=$libs:$LD_LIBRARY_PATH "$O/players"
  fi
fi
