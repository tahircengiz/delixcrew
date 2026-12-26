# T114 🔐 — The test suite runs at most 4 files at a time; CI installs a pinned gitleaks

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T114 | S | 3 | devops | 72 | open |

**🔐 Approved:** 2026-12-26 tahircengiz

> 🔐 Tier 3: `.github/workflows/tests.yml` is a protected path (`.github/**`). The maintainer approved the card in chat,
> with the gitleaks step (K812-K815). `docs/delix/delix.json` is protected too and is **not** in this card.

**Goal (1 sentence):** one script, `tests/run_all.sh`, runs every `tests/*_tests.sh` with at most 4 at a time, so that
the suite ends well inside the Stop gate's 540 s, and CI runs the same script with a real gitleaks.

**Spec:** none; O2 of `docs/research/reports/2026-12-26-context-mode-dersleri.md` (§4, §11), intake I085 (I050, I086 are
related). The registered lead does not change.

**Done when:** `bash tests/run_all.sh` is green on the Mac and in CI; one red file gives exit 1 and its name on the last
line; the CI log has no line that says a real gitleaks check was skipped.

## Files (base: main `37597fe`; `tests.yml` is the same as in `6966c55`)
- Create: `tests/run_all.sh`
- Create: `tests/run_all_tests.sh`
- Modify 🔐: `.github/workflows/tests.yml` (lines 20-23, the step "All tests (tests/*_tests.sh)", and one new step before it)

## Interfaces
- Produced: `bash tests/run_all.sh` (no argument, no environment setting) → exit 0 and a last line
  `ALL PASSED: <n> test files, <s> s`, or exit 1 and a last line `FAILED: <k> of <n> test files: <every red path>`.
- Consumed, as is: every `tests/*_tests.sh` (exit code = verdict); `stop_gate.py:172` (it shows the last 12 lines of
  stdout + stderr of a red command).

## Decisions
- **D1 · A shell loop with `jobs -rp`, not `xargs -P` and not `wait -n`.** bash 3.2 has no `wait -n`. The Stop gate kills
  only the shell at its limit: `xargs` would go on to start every remaining file in the background; the loop dies with
  the shell and leaves at most 4 files running (check 15 starts it through `sh -c`, as the gate does). The command needs
  `exec`: on Ubuntu 24.04 `sh` is dash, which runs `bash X` as a child, so a killed `sh` leaves the runner alive (K817).
- **D2 · 4 jobs**, fixed. No option and no variable: a setting could switch the gate's behaviour from outside.
- **D3 · Four files run alone at the end:** `sanitize_tests.sh`, `site_tests.sh` (the checks with a fixed number of
  seconds that T101 left, its K735), `stop_rerun_tests.sh` (a gate with a 4 s budget) and `git_timeout_tests.sh` (git
  limits cut to a fifth). They cost about 50 s. The
  `timing_lib.py` files compare with a baseline of the same attempt and stay in the pool.
- **D4 · No retry of a red file.** A retry would hide the flaky test that I050 and I086 are about.
- **D5 · Every file runs even after a red one** (the old loop stopped at the first), so one run names every red file.
- **D6 · As strict as the old loop:** a dangling link or a directory that matches the pattern is red, not skipped
  (check 9); a file name or an output without a last newline cannot change the last line (check 10); `CDPATH` cannot
  move the runner (check 11).
- **D7 · gitleaks in CI:** version 8.30.1 (the one on the lead's Mac), SHA-256 as GitHub reports it for the release
  asset. A download, checksum or version that is wrong stops the job. No action is added. The tests are not changed:
  without gitleaks they still skip on a contributor's machine.

## Measured (lead's Mac, 11 cores, clean copy of `6966c55`, 2026-12-26)
Other sessions ran tests at the same time in every run; no quiet run was possible.

| run | how | s | load average (highest) | red |
|---|---|---|---|---|
| 1 | 39 files, 4 jobs, nothing serial | 165 | 9.2 (10.3) | none |
| 2 | same | 200 | 12.2 (16.9) | none |
| 3 | same | 231 | 15.5 (17.8) | none |
| 4 | same | 178 | 12.7 (16.6) | none |
| 5 | same | 186 | 9.3 (11.1) | none |
| 6 | the runner of this card, 40 files; two other sessions ran the suite with 3-4 jobs each | 381 | 11.0 at the start, 14.4 at the end | none |
| 7 | the runner of this card | 250 | 14.4 at the start, 9.1 at the end | none |
| 8 | the runner of this card | 270 | 13.4 (17.8) | none |

- Serial runs recorded earlier: 392-561 s. Serial and parallel were not measured on the same day.
- Slowest `sanitize_tests.sh` probe in runs 1-5: 0.074 s against its 0.5 s limit.
- 15 mutations of the runner are each red in `tests/run_all_tests.sh`; the unchanged copy is green.
- Not measured: 6 jobs, a quiet machine, Linux and CI (time, and the real gitleaks cases).

## Steps
1. Create `tests/run_all_tests.sh` with the text below; run it, see **red** (no `tests/run_all.sh` yet).
2. Create `tests/run_all.sh` with the text below; run the test again: only check 16 is red.
3. Edit `.github/workflows/tests.yml` as below; run the test again: green.
4. Run `bash tests/run_all.sh` once. Commit `T114: <what>`, push the card branch, open a PR with "How I tested".
5. Your own Stop gate still runs the old serial loop from `delix.json`; it can pass its 540 s limit. Before you end the
   turn, save the output of `bash tests/run_all.sh` in `.delix/evidence/run_all.txt`. If the only failure of the gate is
   `timeout`, write `BLOCKED: Stop gate timeout, old serial command` and the PR number in `.delix/report.md` and stop: no
   retry, no edit of `delix.json`. The lead then judges by CI and that file.

**`tests/run_all.sh`**
```bash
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
```

**`tests/run_all_tests.sh`**
```bash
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
```

**`.github/workflows/tests.yml`**: replace lines 20-23 of `6966c55` (from `- name: All tests (tests/*_tests.sh)` to the
`run: for t in …` line) with the text below; every other line stays byte for byte.
```yaml
      - name: Install gitleaks (pinned)
        # without it the tests skip their real gitleaks cases and stay green; here a failed install stops the job
        run: |
          curl -fsSL --retry 3 -o "$RUNNER_TEMP/gitleaks.tar.gz" https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz
          echo "551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb  $RUNNER_TEMP/gitleaks.tar.gz" | sha256sum -c -
          mkdir "$RUNNER_TEMP/gitleaks"
          tar -xzf "$RUNNER_TEMP/gitleaks.tar.gz" -C "$RUNNER_TEMP/gitleaks" gitleaks
          echo "$RUNNER_TEMP/gitleaks" >> "$GITHUB_PATH"
      - name: All tests (tests/*_tests.sh)
        run: |
          test "$(gitleaks version)" = 8.30.1
          bash tests/run_all_tests.sh  # on its own first: the runner is not the only witness of its own test
          bash tests/run_all.sh
```

## Verification command → expected output
- `bash tests/run_all_tests.sh` → 16 `✔`, `ALL PASSED`, about 25 s.
- `bash tests/run_all.sh` → exit 0 (read the exit code, not only the text), last line `ALL PASSED: 40 test files, <s> s` (39 files today and the new one; T113 or T115
  may add more).
- `git diff --name-only origin/main...HEAD` → the three paths of Files.
- CI: green; the log has no `real gitleaks: skipped` and no `gitleaks not installed` line (`grep -F`). If a real gitleaks
  case is red on Linux, stop with `NEEDS_CONTEXT`; do not change the test.

**App flow:** `none: test runner and CI only; the project has no verify-app skill`

## Review Focus
- A red, killed or never-started file can never come out green; the output of a file is never lost.
- `test_command` changes in no file here. The runner decides the verdict of the whole suite; the approval covers the
  command text, not this file (README, Stop gate approval). `test_paths` stops only the Write and Edit tools, so both
  runner files become protected paths after the merge, and until then any other card that touches them is a finding.
- The download step: fixed URL and digest, checked before it is unpacked; `permissions: contents: read` unchanged.

## Don'ts
- Untouchable: `docs/delix/delix.json`, `plugins/**`, every existing file under `tests/`, `CHANGELOG.md`, `STATUS.md`.
- No limit of an existing test is loosened. If a test is red only in the parallel run, stop with `NEEDS_CONTEXT`.
- No new action, no other workflow file, no retry.

## After the merge (lead and maintainer, not the implementer)
1. Lead: `test_command` in `docs/delix/delix.json` becomes `exec bash tests/run_all.sh` (K817), and the same
   commit adds `tests/run_all.sh` and `tests/run_all_tests.sh` to `protected_paths`. A separate PR; the maintainer says yes
   to both changes.
2. Maintainer, after step 1 is on main: pulls, then approves the new command list in their own terminal (README, Stop gate
   approval). One approval covers every worktree. Until then the gate runs nothing for a card with the new list and
   blocks once. Open card branches are rebased only after this approval; before that they keep the old, approved list.
3. Lead: I085 gets the measured times as evidence.
4. Lead: the comments "CI has no gitleaks" (`gate_followup_tests.sh:5`, `push_scan_tests.sh:5`, `subdir_gate_tests.sh:5`)
   are corrected by the next card that edits those files.

## Report contract
At the end, `.delix/report.md` (≤ 1–2K tokens): `DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED` · evidence (command,
output) · PR number · assumptions · remaining work. The CHANGELOG item goes into the report, not into the file.

## Review findings (filled by the lead)
- Before gate 1 (design): architect FIX (2 P1, 4 P2), security 🔐 HUMAN_APPROVAL (2 Medium, 2 Low). The lead reproduced
  the three runner findings and all are worked in; the corrected text was not read a second time.
- Implementer question (`41ac5b6`, CI red on check 15 only, 8 files started instead of 4): `sh -c "bash X"` keeps dash as the
  parent on Ubuntu 24.04. Lead: check 15 and the later `test_command` use `exec` (K817); the runner does not change.
- Round 1 (`8dbbf49`, PR #175): CI green, 40 files, 205 s; the real gitleaks cases ran on Linux for the first time, none
  skipped. The three files equal the lead's prototype byte for byte. The implementer's Stop gate ended in `timeout` with the
  old serial command, as step 5 expects. qa ACCEPT_WITH_NOTES, no P0-P2. security 🔐 HUMAN_APPROVAL for the protected path;
  one Low: the runner is not a protected path until "After the merge" step 1 (K814).
