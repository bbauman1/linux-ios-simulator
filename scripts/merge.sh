#!/bin/bash
# Merges the current branch into main through a pull request, once it passes the test together with main and
# everything else that is waiting. See merge.py for how:   scripts/merge.sh "<title>" <file with the description>
exec python3 "$(dirname "$0")/merge.py" "$@"
