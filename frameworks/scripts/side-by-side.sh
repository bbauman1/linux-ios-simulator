# For scripts that build many modules: source this, then `start <name> <command...>` for each one, in the old order, and `finish_all`.
# Every module builds in the background, a few at a time, as soon as the ones that it imports are done.
# Needs $PWD/Sources/<name>/*.swift. The first failure stops the script.
marks=$(mktemp -d); started=" "
# One line in the pipe for each module that may build now
mkfifo "$marks/pipe"; exec {slot}<>"$marks/pipe"; seq "$(nproc)" >&$slot
start() {
  local name=$1 needs=() other; shift
  for other in $(grep -hoE '^ *(@[A-Za-z_]+(\([a-z]+\))? +)*((public|internal|private) +)?import +((struct|class|enum|func|protocol|typealias|let|var) +)?[A-Za-z0-9_]+' Sources/"$name"/*.swift | awk '{print $NF}' | sort -u); do
    [[ "$started" != *" $other "* ]] || needs+=("$other")
  done
  started+="$name "
  (
    trap - EXIT
    for other in "${needs[@]}"; do
      while [ ! -f "$marks/$other.done" ]; do [ ! -f "$marks/failed" ] || exit 1; sleep 0.05; done
    done
    read -r -u $slot
    [ ! -f "$marks/failed" ] || { echo >&$slot; exit 1; }
    # Not `if "$@"`: that would switch off `set -e` in the command
    set +e; (set -e; "$@"); status=$?
    if [ $status = 0 ]; then touch "$marks/$name.done"; else echo "$(basename "$0"): $name failed" >&2; touch "$marks/failed"; fi
    echo >&$slot; exit $status
  ) &
}
finish_all() {
  wait
  local bad=0; [ ! -f "$marks/failed" ] || bad=1
  exec {slot}>&-; rm -r "$marks"
  return $bad
}
