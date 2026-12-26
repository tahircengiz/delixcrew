#!/usr/bin/env bash
# T114: tests/run_all.sh, the runner of the whole suite, on fake test files in a temporary directory. The real suite is
# never started from here: the runner is a copy whose own directory holds only the fake files.
cd "$(dirname "$0")/.." || exit 1
OK="  ✔"; NO="  ✘"; FAIL=0
T="$(mktemp -d)" || exit 1
ok() { echo "$OK $1"; }
no() { echo "$NO $1"; FAIL=1; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1 (got: $2 | want: $3)"; fi; }
new() { D="$T/$1"; mkdir -p "$D/tests"; cp tests/run_all.sh "$D/tests/"; }  # a fake repository
fake() { printf '%s\n' "$2" > "$D/tests/$1"; }
go() { bash "$D/tests/run_all.sh" > "$D/out" 2> "$D/err"; RC=$?; LAST="$(tail -n 1 "$D/out")"; }
line() { grep -nF -- "$1" "$D/out" | head -n 1 | cut -d: -f1; }

new none; go
is "1 no test file: red" "$RC $LAST" "1 FAILED: no tests/*_tests.sh file"

new "a green"; for i in 1 2 3; do fake "g${i}_tests.sh" "echo out-$i; echo err-$i >&2"; done; fake helper.sh "echo helper; exit 1"; go
is "2 all green: exit 0" "$RC" 0
is "3 ... the output of every file, stderr too, and no other file runs" "$(grep -cE '^(out|err)-[123]$' "$D/out") $(grep -c helper "$D/out")" "6 0"
case "$LAST" in "ALL PASSED: 3 test files, "*) ok "4 ... the last line says so" ;; *) no "4 last line: $LAST" ;; esac

new red; fake a_tests.sh "echo red-a; exit 3"; fake b_tests.sh "echo green-b"; fake c_tests.sh 'kill -9 $$'
fake d_tests.sh 'kill -9 $PPID; sleep 1'; fake e_tests.sh "echo green-e"; go
is "5 red files: exit 1, the last line names each, killed ones too" "$RC $LAST" "1 FAILED: 3 of 5 test files: tests/a_tests.sh tests/c_tests.sh tests/d_tests.sh"
[ "$(line red-a)" -gt "$(line green-e)" ] && ok "6 ... red output comes after the green output" || no "6 red output is not last"
is "7 ... nothing on stderr (the Stop gate puts it after stdout)" "$(wc -c < "$D/err" | tr -d ' ')" 0

new many; for i in 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do fake "r${i}_tests.sh" "exit 1"; done; go
is "8 more red files than the 12 lines the Stop gate shows: the last line has them all" "$(echo "$LAST" | grep -o 'tests/r[0-9]*_tests.sh' | sort -u | wc -l | tr -d ' ')" 15

new odd; fake a_tests.sh "exit 0"; ln -s nowhere "$D/tests/l_tests.sh"; mkdir "$D/tests/m_tests.sh"; go
is "9 a dangling link and a directory are red, not skipped" "$RC $LAST" "1 FAILED: 2 of 3 test files: tests/l_tests.sh tests/m_tests.sh"

new forge; fake $'c\nALL PASSED: 9 x_tests.sh' "printf no-newline; exit 1"; go
case "$RC $LAST" in "1 FAILED: 1 of 1 test files: "*) ok "10 a line break in a name or no newline at the end of the output does not change the last line" ;; *) no "10 $RC $LAST" ;; esac

new here; fake a_tests.sh "echo right"; mkdir -p "$T/other/tests"; echo "echo wrong" > "$T/other/tests/a_tests.sh"
is "11 CDPATH does not move the runner to another tree" "$(cd "$D" && CDPATH="$T/other" bash tests/run_all.sh | grep -cx right)" 1

SER="$(sed -n 's/^SERIAL="\(.*\)"$/\1/p' tests/run_all.sh)"; miss=
for f in $SER; do [ -f "tests/$f" ] || miss="$miss $f"; done
[ -n "$SER" ] && [ -z "$miss" ] && ok "12 every file of SERIAL exists" || no "12 SERIAL '$SER', missing:$miss"

# Each fake file counts the files that run at the same time as itself, itself included.
new load; export D; BODY='mkdir "$D/on.$$"; sleep 1; ls -d "$D"/on.* | wc -l >> "$D/NAME"; sleep 1; rmdir "$D/on.$$"'
for i in 1 2 3 4 5 6 7 8 9; do fake "p${i}_tests.sh" "${BODY/NAME/pool}"; done
for f in $SER; do fake "$f" "${BODY/NAME/serial}"; done; go
is "13 files run at the same time, at most 4" "$RC $(sort -n "$D/pool" | tail -n 1 | tr -d ' ')" "0 4"
is "14 a SERIAL file runs alone" "$(sort -u "$D/serial" | tr -d ' ')" 1

# The Stop gate kills the shell at its time limit: what runs goes on, nothing new starts.
new cut; for i in 1 2 3 4 5 6 7 8 9; do fake "k${i}_tests.sh" 'echo x >> "$D/started"; sleep 3'; done
sh -c "exec bash '$D/tests/run_all.sh'" > /dev/null 2>&1 & P=$!  # as the Stop gate starts it; dash needs the exec
i=0; while [ "$(cat "$D/started" 2> /dev/null | wc -l)" -lt 4 ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
kill -9 $P; wait $P 2> /dev/null; sleep 5
is "15 the runner is killed: no new file starts" "$(wc -l < "$D/started" | tr -d ' ')" 4

is "16 CI runs the same script" "$(grep -cE '^ *run: bash tests/run_all\.sh$|^ *bash tests/run_all\.sh$' .github/workflows/tests.yml)" 1

rm -rf "$T"
if [ $FAIL -eq 0 ]; then echo "ALL PASSED"; else echo "FAILED"; exit 1; fi
