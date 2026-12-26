#!/usr/bin/env bash
# Runs every tests/*_tests.sh, at most JOBS at a time, then the files of SERIAL one by one: they compare a wall time
# with a fixed number of seconds. Prints each file's whole output, the red files last; the last line names every red
# file, because the Stop gate shows only the last 12 lines. All output goes to stdout: the Stop gate puts stderr after
# it. No xargs and no `wait -n` (bash 3.2): when the Stop gate kills this shell, at most JOBS files run on.
exec 2>&1
unset CDPATH
cd "$(dirname "$0")/.." || exit 1
JOBS=4
SERIAL=" git_timeout_tests.sh sanitize_tests.sh site_tests.sh stop_rerun_tests.sh "
O="$(mktemp -d)" || exit 1
one() {  # a file that is killed before its line is written has no .rc and counts as red
  local s=$SECONDS rc
  bash "$1" > "$O/${1##*/}.out" 2>&1 < /dev/null; rc=$?
  echo "$rc $((SECONDS - s))" > "$O/${1##*/}.rc"
}
all=(); last=(); red=(); n=0
for t in tests/*_tests.sh; do
  [ -e "$t" ] || [ -L "$t" ] || continue  # no match; a dangling link or a directory runs and is red
  n=$((n + 1))
  case "$SERIAL" in *" ${t##*/} "*) last+=("$t"); continue ;; esac
  all+=("$t")
  while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do sleep 0.1; done
  one "$t" &
done
wait
[ $n -gt 0 ] || { echo "FAILED: no tests/*_tests.sh file"; exit 1; }
for t in ${last[@]+"${last[@]}"}; do one "$t"; done
show() { echo "== $1: exit ${rc:-none}, ${sec:-?} s"; cat "$O/${1##*/}.out"; echo; }
result() { rc=; sec=; read -r rc sec 2> /dev/null < "$O/${1##*/}.rc"; }
for t in ${all[@]+"${all[@]}"} ${last[@]+"${last[@]}"}; do
  result "$t"
  if [ "$rc" = 0 ]; then show "$t"; else red+=("$t"); fi
done
for t in ${red[@]+"${red[@]}"}; do result "$t"; show "$t"; done
rm -rf "$O"
[ ${#red[@]} -eq 0 ] || { echo "FAILED: ${#red[@]} of $n test files:$(printf ' %q' "${red[@]}")"; exit 1; }
echo "ALL PASSED: $n test files, $SECONDS s"
