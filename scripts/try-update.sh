#!/bin/bash
# Checks that installing again keeps what apps saved. Needs an installed tapsim and TAPSIM_PACKAGE, the package to install over it.
set -euo pipefail
home=${TAPSIM_HOME:-$HOME/.tapsim}
folder="$home/.sim/apps/try-update/Data/an app/Documents"; mkdir -p "$folder"; echo kept > "$folder/a note.txt"
# Only an app's own Data folder counts. The packages that were downloaded to build it can have folders of that name too.
saved() { (cd "$home/.sim/apps" && find ./*/Data -type f | sort); }
before=$(saved)
bash "$(dirname "$0")/../install.sh" > /dev/null
[ "$(cat "$folder/a note.txt")" = kept ] && [ "$(saved)" = "$before" ] \
  || { echo "The update lost what apps had saved. Before and after:"; diff <(echo "$before") <(saved) | head -20; exit 1; }
rm -r "$home/.sim/apps/try-update"
echo "An update keeps what apps saved"
