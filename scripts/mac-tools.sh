#!/usr/bin/env bash
# Stand-ins for the command line tools of a Mac with Xcode, for the scripts with which apps build libraries in C and C++.
# They run the computer's own compiler and leave out what only Apple's understands, so the result is a library for Linux.
# usage: mac-tools.sh FOLDER     Makes FOLDER/bin, for the front of PATH, and FOLDER/Developer, which xcode-select -p names.
set -euo pipefail
mkdir -p "$1"; to=$(cd "$1" && pwd); dev=$to/Developer; tools=$dev/Toolchains/XcodeDefault.xctoolchain/usr/bin
mkdir -p "$to/bin" "$tools" "$dev/usr/bin"
for p in iPhoneOS iPhoneSimulator MacOSX; do mkdir -p "$dev/Platforms/$p.platform/Developer/SDKs/$p.sdk/usr"; done
tool() { cat > "$to/bin/$1.new"; chmod +x "$to/bin/$1.new"; mv "$to/bin/$1.new" "$to/bin/$1"; ln -sfn "$to/bin/$1" "$tools/$1"; }

tool clang <<'T'
#!/usr/bin/env bash
words=(-fPIC) here=$(dirname "$(readlink -f "$0")") name=$(basename "$0") skip=
for w in "$@"; do
  if [ "$skip" ]; then skip=; continue; fi
  case $w in
    -arch|-isysroot|-target|-framework|-weak_framework|-install_name|-current_version|-compatibility_version|-syslibroot) skip=1;;
    --target=*apple*|-m*-version-min=*|-fembed-bitcode*|-stdlib=libc++|-F*|-Wl,-search_paths_first|-Wl,-headerpad*|-Wl,-dead_strip*|-Wl,-syslibroot*|-headerpad*|-single_module|-fapplication-extension) ;;
    -dynamiclib|-bundle) words+=(-shared);;
    *) words+=("$w");;
  esac
done
PATH=${PATH//$here:/}; PATH=${PATH//$(dirname "$0"):/}
case $name in *++|*++-*) exec clang++ "${words[@]}";; *) exec clang "${words[@]}";; esac
T
for n in clang++ cc c++ gcc g++; do ln -sfn clang "$to/bin/$n"; ln -sfn "$to/bin/clang" "$tools/$n"; done

# Files that tell CMake about Apple's compiler are left out, so that it builds for this computer.
tool cmake <<'T'
#!/usr/bin/env bash
words=() here=$(dirname "$(readlink -f "$0")")
for w in "$@"; do
  case $w in -DCMAKE_TOOLCHAIN_FILE=*|-DCMAKE_OSX_*|-DCMAKE_SYSTEM_NAME=*|-DCMAKE_SYSTEM_PROCESSOR=*|-DCMAKE_C_COMPILER=*|-DCMAKE_CXX_COMPILER=*) ;; *) words+=("$w");; esac
done
own=$PATH; while p=$(PATH=$own command -v cmake) && [ "$(readlink -f "$p")" = "$(readlink -f "$0")" ]; do own=${own//$(dirname "$p"):/}; done
# SVT-AV1's copies in apps for iOS often have the ARM parts only.
case " ${words[*]} " in *" --build "*) ;; *) grep -qs COMPILE_C_ONLY "${words[-1]}/CMakeLists.txt" && words=(-DCOMPILE_C_ONLY=ON "${words[@]}");; esac
CC=$here/clang CXX=$here/clang++ exec "$p" "${words[@]}"
T

tool xcode-select <<T
#!/bin/sh
echo '$dev'
T

tool xcrun <<T
#!/usr/bin/env bash
sdk=MacOSX
while [ \$# -gt 0 ]; do
  case \$1 in
    --sdk|-sdk) case \$2 in iphonesimulator*) sdk=iPhoneSimulator;; iphoneos*) sdk=iPhoneOS;; esac; shift 2;;
    --show-sdk-path|-show-sdk-path) echo '$dev'/Platforms/\$sdk.platform/Developer/SDKs/\$sdk.sdk; exit;;
    --show-sdk-platform-path) echo '$dev'/Platforms/\$sdk.platform; exit;;
    --show-sdk-version) echo 27.2; exit;;
    --find|-find|-f) [ -e '$to/bin'/"\$2" ] && echo '$to/bin'/"\$2" || command -v "\$2"; exit;;
    --toolchain) shift 2;;
    -r|--run|-v|--verbose|-n|--no-cache|-l|--log) shift;;
    *) break;;
  esac
done
PATH='$to/bin':\$PATH exec "\$@"
T

# The Mac's sh is bash, and its tar opens zip files too.
tool sh <<'T'
#!/bin/bash
exec /bin/bash "$@"
T
tool tar <<'T'
#!/usr/bin/env bash
file= place=. next=
for w in "$@"; do
  if [ "$next" ]; then place=$w; next=; elif [ "$w" = -C ] || [ "$w" = --directory ]; then next=1; elif [ -f "$w" ]; then file=$w; fi
done
if [ "$file" ] && [ "$(head -c 2 "$file")" = PK ]; then exec python3 -I -m zipfile -e "$file" "$place"; fi
exec "$([ -x /usr/bin/tar ] && echo /usr/bin/tar || echo /bin/tar)" "$@"
T
tool libtool <<'T'
#!/usr/bin/env bash
# Apple's libtool -static -o LIBRARY FILES, where the files may be libraries too
[ "${1:-}" = -static ] || { PATH=${PATH//$(dirname "$(readlink -f "$0")"):/} exec libtool "$@"; }
out= files=(); shift
while [ $# -gt 0 ]; do
  case $1 in -o) out=$2; shift;; -no_warning_for_no_symbols|-D) ;; -filelist) mapfile -t -O "${#files[@]}" files < "$2"; shift;; *) files+=("$1");; esac; shift
done
rm -f "$out"
{ echo "create $out"; for f in "${files[@]}"; do case $f in *.a) echo "addlib $f";; *) echo "addmod $f";; esac; done; echo save; echo end; } | ar -M
T
tool lipo <<'T'
#!/usr/bin/env bash
# There is one architecture: whatever is put together or taken apart is the first file.
file= out= next=
for w in "$@"; do
  case $next in out) out=$w; next=; continue;; skip) next=; continue;; esac
  case $w in -output|-o) next=out;; -arch|-thin|-extract|-verify_arch) next=skip;; -info|-archs) echo x86_64; exit;; -*) ;; *) [ "$file" ] || file=$w;; esac
done
[ -z "$out" ] || cp -f "$file" "$out"
T
# The names that programs hold have an underscore in front on a Mac, and -m describes each in words.
tool nm <<'T'
#!/usr/bin/env bash
words=() long=
for w in "$@"; do case $w in -m) long=1;; -arch) ;; *) words+=("$w");; esac; done
PATH=${PATH//$(dirname "$(readlink -f "$0")"):/} nm "${words[@]}" | awk -v long="$long" '
  BEGIN { split("T (__TEXT,__text) D (__DATA,__data) B (__DATA,__bss) C (__DATA,__common) R (__TEXT,__const) S (__DATA,__bss) G (__DATA,__data)", w, " "); for (i = 1; i in w; i += 2) place[w[i]] = w[i + 1] }
  NF < 2 || /:$/ { print; next }
  { name = "_" $NF; kind = $(NF - 1); sub(/@.*/, "", name)
    if (!long) { $NF = name; if (NF == 2) printf "%17s", ""; print; next }
    if (kind == "U" || kind == "w") { printf "%17s(undefined) external %s\n", "", name; next }
    up = toupper(kind); print $1, (up in place ? place[up] : "(__DATA,__other)"), (kind == up ? "external" : "non-external"), name }'
exit "${PIPESTATUS[0]}"
T
for n in install_name_tool codesign dsymutil; do printf '#!/bin/sh\nexit 0\n' | tool $n; done
tool sysctl <<'T'
#!/usr/bin/env bash
case "$*" in *cpu*) nproc;; *) PATH=${PATH//$(dirname "$(readlink -f "$0")"):/} exec sysctl "$@";; esac
T
