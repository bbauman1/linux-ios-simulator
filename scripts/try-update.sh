#!/bin/bash
# Checks that installing again keeps what apps saved. Needs an installed tapsim and TAPSIM_PACKAGE, the package to install over it.
set -euo pipefail
home=${TAPSIM_HOME:-$HOME/.tapsim}
folder="$home/.sim/apps/try-update/Data/an app/Documents"; mkdir -p "$folder"; echo kept > "$folder/a note.txt"
before=$(cd "$home/.sim/apps" && find . -path './*/Data/*' -type f | sort)
bash "$(dirname "$0")/../install.sh" > /dev/null
[ "$(cat "$folder/a note.txt")" = kept ] && [ "$(cd "$home/.sim/apps" && find . -path './*/Data/*' -type f | sort)" = "$before" ] \
  || { echo "The update lost what apps had saved"; exit 1; }
rm -r "$home/.sim/apps/try-update"
echo "An update keeps what apps saved"
