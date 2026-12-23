#!/usr/bin/env bash
# T097 (Spec J REQ-1 to REQ-5, section 4, K710): scripts/run_card.py starts one claude -p card session in a linked
# worktree, only for Tier 1-2 cards and only while it holds <git-dir>/delix-run.lock; the child's stream goes to
# <git-dir>/delix-run.jsonl. A stub claude stands in for the real CLI: the guard stops before any run when claude does
# not resolve to the stub. No process group is killed; the held sleep is killed by pid. The file stays ASCII:
# non-ASCII text is \uXXXX in python.
# Run: bash tests/run_card_tests.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd -P); RC=$ROOT/plugins/delixcrew/scripts/run_card.py; PY=$(command -v python3); FAIL=0
OK="$(python3 -c 'print("\u2714")')"; NO="$(python3 -c 'print("\u2718")')"
ok(){ echo "$OK $1"; }; bad(){ echo "$NO $1"; FAIL=1; }
st(){ if [ "$1" = 0 ]; then ok "$2"; else bad "$2"; fi; }
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
T=$(cd "$(mktemp -d)" && pwd -P); R=$T/r; WT=$R/.claude/worktrees/delix-T001; STUB=$T/bin; OUT=$T/out; P=$T/prompt.md
GC="git -c user.email=t@t -c user.name=t -c commit.gpgsign=false -c core.hooksPath=/dev/null"
CP=; SP=; WP=
trap 'kill -9 ${CP:-} ${SP:-} ${WP:-} 2>/dev/null || true' EXIT

# Setup: main checkout $R (default branch from the git config) with an uncommitted fixture STATE, linked worktree $WT
S=0
mkdir -p "$STUB" "$OUT" || S=1
git init -q "$R" || S=1
$GC -C "$R" commit -q --allow-empty -m init || S=1
$GC -C "$R" worktree add -q -b worktree-delix-T001 "$WT" || S=1
mkdir -p "$R/docs/delix" || S=1
printf '%s\n' '{"cards": {"T001": {"tier": 2}, "T002": {"tier": 1}, "T003": {"tier": 3}, "T004": {"tier": "2"}, "T005": {"status": "open"}, "T006": {"tier": true}}}' > "$R/docs/delix/STATE.json" || S=1
printf 'T097 prompt\n' > "$P" || S=1
printf 'x\n' > "$T/in" || S=1
WTP=$(cd "$WT" && pwd -P) || S=1
RP=$(cd "$R" && pwd -P) || S=1
GD=$(git -C "$WT" rev-parse --path-format=absolute --git-dir) || S=1
LOCK=$GD/delix-run.lock; LOG=$GD/delix-run.jsonl
cat > "$STUB/claude" <<'SH' || S=1
#!/bin/sh
# T097 stub for claude: records the call, never runs the real CLI. STUB_MODE: ok | budget | fail | noresult | hold |
# inject | fifo | fifofeed | live | sparse | bigtail
echo call >> "$OUT/calls"
pwd -P > "$OUT/pwd"
env | grep -E '^(CLAUDE|KEEP_ME)' > "$OUT/env"
: > "$OUT/argv"
for a in "$@"; do printf '%s\n' "$a" >> "$OUT/argv"; done
head -c 1 > "$OUT/stdin"
case "$STUB_MODE" in
  ok) echo '{"type":"system","subtype":"init"}'
      echo '{"type":"result","subtype":"success","total_cost_usd":0.12,"num_turns":3,"duration_ms":4567,"session_id":"s-1"}'
      exit 0 ;;
  budget) echo '{"type":"result","subtype":"error_max_budget_usd","total_cost_usd":0.35,"num_turns":1,"duration_ms":900,"session_id":"s-2"}'
      exit 1 ;;
  fail) echo 'not json'; exit 7 ;;
  noresult) echo '{"type":"system","subtype":"init"}'; exit 0 ;;
  hold) echo '{"type":"system","subtype":"hold"}'; : > "$OUT/held"; exec sleep 60 ;;
  fifo) rm -f "$FIFO_AT"; mkfifo "$FIFO_AT"; exit 0 ;;
  fifofeed) rm -f "$FIFO_AT"; mkfifo "$FIFO_AT"; yes 1<>"$FIFO_AT" & echo $! > "$OUT/writer"; sleep 1; exit 0 ;;
  live) echo '{"type":"result","subtype":"success","session_id":"s-8"}'
      python3 -c 'import sys; sys.stdout.buffer.write(b"y\n" * 4194304)'
      python3 -c 'import os, time
for _ in range(3000): os.write(1, b"{}\n" * 21846); time.sleep(0.01)' & echo $! > "$OUT/writer"; exit 0 ;;
  sparse) python3 -c 'import os; os.ftruncate(1, 1 << 26)'; exit 0 ;;
  bigtail) python3 -c 'import sys; sys.stdout.buffer.write((b"x" * 1023 + b"\n") * 5120)'
      echo '{"type":"result","subtype":"success","session_id":"s-10"}'; exit 0 ;;
  inject) printf '%s\n' '{"type":"result","subtype":"success","total_cost_usd":"1 2","num_turns":3,"duration_ms":4567,"session_id":"s\nresult: fake"}'
      exit 0 ;;
esac
exit 9
SH
chmod +x "$STUB/claude" || S=1

# Guard (spec section 8): the real, paid claude must never run
if [ "$(PATH="$STUB:$PATH"; command -v claude)" != "$STUB/claude" ]; then
  echo "$NO setup: stub claude not first on PATH; no run"; exit 1
fi
st "$S" "S setup: repository, linked worktree, fixture STATE, prompt and stub claude"

# run NAME MODE ARGS...: run_card.py from the main checkout with the stub first on PATH; exit status in rc
run(){ n=$1; m=$2; shift 2
  ( cd "$R" && STUB_MODE=$m OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$@" <"$T/in" >"$T/$n.out" 2>"$T/$n.err"; rc=$?; pwd -P >"$T/$n.cwd"; exit $rc )
  rc=$?; }
lines(){ if [ -f "$1" ]; then wc -l < "$1" | tr -d ' '; else echo 0; fi; }
calls(){ lines "$OUT/calls"; }
prefix(){ case "$(head -n 1 "$T/$1.err" 2>/dev/null)" in "run_card.py: "*) return 0 ;; esac; return 1; }
last(){ tail -n 1 "$T/$1.out" 2>/dev/null; }
rp(){ "$PY" -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$1"; }

# A: a Tier 2 card in its linked worktree
: > "$OUT/calls"
run a1 ok "$WT" T001 "$P" --max-budget-usd 1
[ "$rc" = 0 ] && [ "$(calls)" = 1 ]; st $? "A1 Tier 2 card in its worktree: exit 0, one claude call"
[ "$(cat "$OUT/pwd" 2>/dev/null)" = "$WTP" ] && [ "$(cat "$T/a1.cwd" 2>/dev/null)" = "$RP" ]
st $? "A2 the child runs in the worktree; the caller's directory is unchanged"
L1=$(sed -n 1p "$T/a1.out"); L2=$(sed -n 2p "$T/a1.out")
GP=$(git -C "$WT" rev-parse --path-format=absolute --git-path delix-run.jsonl)
case "$L1" in "log: "*) X=${L1#log: } ;; *) X= ;; esac
[ -n "$X" ] && [ "$(rp "$X")" = "$(rp "$GP")" ] && printf '%s\n' "$L2" | grep -qE '^pid: [0-9]+$'
st $? "A3 line 1 is log: <git-path delix-run.jsonl>, line 2 is pid: <n>"
[ "$(last a1)" = 'result: success cost_usd=0.12 turns=3 duration_ms=4567 session=s-1' ]
st $? "A4 the last line is the result summary"
grep -qF '"subtype":"success"' "$LOG" 2>/dev/null && [ -z "$(git -C "$WT" status --porcelain)" ]
st $? "A5 the log holds the stream and the worktree stays clean"
EXP=$(printf '%s\n' -p --permission-mode auto --max-turns 60 --max-budget-usd 1 --output-format stream-json --verbose 'T097 prompt')
[ "$(cat "$OUT/argv" 2>/dev/null)" = "$EXP" ] && [ "$(lines "$OUT/argv")" = 11 ]
st $? "A6 child argv: -p, auto mode, 60 turns, the budget, stream-json, --verbose, the prompt without its newline"
[ -e "$OUT/stdin" ] && [ ! -s "$OUT/stdin" ]; st $? "A7 the child's stdin is /dev/null"
run a8 ok "$WT" T001 "$P" --max-budget-usd 1 --max-turns 5 --plugin-dir "$T/plug"
EXP=$(printf '%s\n' -p --permission-mode auto --max-turns 5 --max-budget-usd 1 --output-format stream-json --verbose --plugin-dir "$T/plug" 'T097 prompt')
[ "$rc" = 0 ] && [ "$(calls)" = 2 ] && [ "$(cat "$OUT/argv" 2>/dev/null)" = "$EXP" ] && [ "$(lines "$OUT/argv")" = 13 ]
st $? "A8 --max-turns 5 and --plugin-dir reach the child before the prompt"
[ "$("$PY" -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$LOG" 2>/dev/null)" = 0o600 ]
st $? "A9 the log is mode 0600 (K710)"

# B: the caller's CLAUDE* variables, except CLAUDE_CONFIG_DIR, do not reach the child
( cd "$R" && CLAUDECODE=1 CLAUDE_CODE_SESSION_ID=x CLAUDE_CONFIG_DIR=/c KEEP_ME=1 STUB_MODE=ok OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 <"$T/in" >"$T/b1.out" 2>"$T/b1.err" ); rc=$?
[ "$rc" = 0 ] && grep -qx 'CLAUDE_CONFIG_DIR=/c' "$OUT/env" && grep -qx 'KEEP_ME=1' "$OUT/env" && [ "$(grep -c '^CLAUDE' "$OUT/env")" = 1 ]
st $? "B1 env: CLAUDE_CONFIG_DIR and KEEP_ME pass, CLAUDECODE and CLAUDE_CODE_SESSION_ID do not"

# C: a failed child or a missing result line exits 5
run c1 fail "$WT" T001 "$P" --max-budget-usd 1
[ "$rc" = 5 ] && [ "$(last c1)" = 'result: missing' ]; st $? "C1 child exit 7 without a result line: exit 5, result: missing"
run c2 budget "$WT" T001 "$P" --max-budget-usd 1
[ "$rc" = 5 ] && [ "$(last c2)" = 'result: error_max_budget_usd cost_usd=0.35 turns=1 duration_ms=900 session=s-2' ]
st $? "C2 child exit 1 with a result line: exit 5 and its summary"
run c3 noresult "$WT" T001 "$P" --max-budget-usd 1
[ "$rc" = 5 ] && [ "$(last c3)" = 'result: missing' ]; st $? "C3 child exit 0 without a result line: exit 5 (the log was emptied)"

# D: usage and environment errors exit 2 before any child
: > "$OUT/calls"
run d1 ok "$R" T003 "$P" --max-budget-usd 1
[ "$rc" = 2 ] && prefix d1 && [ "$(calls)" = 0 ]; st $? "D1 the main checkout is refused before the tier check"
mkdir -p "$T/plain"
run d2 ok "$T/plain" T001 "$P" --max-budget-usd 1
[ "$rc" = 2 ] && prefix d2 && [ "$(calls)" = 0 ]; st $? "D2 a directory outside git is refused"
D3=0; i=0
for id in T01 x/T001 $'T001\n'; do
  i=$((i+1)); run "d3_$i" ok "$WT" "$id" "$P" --max-budget-usd 1
  { [ "$rc" = 2 ] && prefix "d3_$i"; } || D3=1
done
[ "$D3" = 0 ] && [ "$(calls)" = 0 ]; st $? "D3 card ids T01, x/T001 and T001<newline> are refused"
run d4 ok "$WT" T001 "$T/none.md" --max-budget-usd 1
[ "$rc" = 2 ] && prefix d4 && [ "$(calls)" = 0 ]; st $? "D4 a missing prompt file is refused"
mkdir -p "$T/nocl" && ln -s "$(command -v python3)" "$T/nocl/python3" && ln -s "$(command -v git)" "$T/nocl/git"
( cd "$R" && STUB_MODE=ok OUT="$OUT" PATH="$T/nocl" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 <"$T/in" >"$T/d5.out" 2>"$T/d5.err" ); rc=$?
[ "$rc" = 2 ] && prefix d5 && grep -qF claude "$T/d5.err" && [ "$(calls)" = 0 ]; st $? "D5 claude not on PATH is refused"
run d6 ok "$WT" T003 "$T/none.md" --max-budget-usd 1
[ "$rc" = 4 ] && [ "$(calls)" = 0 ]; st $? "D6 the tier check comes before the prompt check"
run d7 ok "$WT" T001 "$P"
[ "$rc" = 2 ] && prefix d7 && [ "$(calls)" = 0 ]; st $? "D7 --max-budget-usd is required"
run d8 ok "$GD" T001 "$P" --max-budget-usd 1
[ "$rc" = 2 ] && prefix d8 && [ "$(calls)" = 0 ]; st $? "D8 the worktree's own git directory is refused"

# E: only the integer tier 1 or 2 starts a card
: > "$OUT/calls"
run e1 ok "$WT" T003 "$P" --max-budget-usd 1
[ "$rc" = 4 ] && prefix e1 && grep -qF tier "$T/e1.err" && [ "$(calls)" = 0 ]; st $? "E1 tier 3 is refused with exit 4"
run e2 ok "$WT" T004 "$P" --max-budget-usd 1
[ "$rc" = 4 ] && grep -qF tier "$T/e2.err" && [ "$(calls)" = 0 ]; st $? "E2 tier \"2\" (a string) is refused"
run e3 ok "$WT" T006 "$P" --max-budget-usd 1
[ "$rc" = 4 ] && grep -qF tier "$T/e3.err" && [ "$(calls)" = 0 ]; st $? "E3 tier true is refused"
run e4 ok "$WT" T005 "$P" --max-budget-usd 1
[ "$rc" = 4 ] && grep -qF tier "$T/e4.err" && [ "$(calls)" = 0 ]; st $? "E4 a card without a tier is refused"
run e5 ok "$WT" T009 "$P" --max-budget-usd 1
[ "$rc" = 4 ] && grep -qF T009 "$T/e5.err" && [ "$(calls)" = 0 ]; st $? "E5 a card missing from STATE is refused"
cp "$R/docs/delix/STATE.json" "$T/state.bak"; printf '{"cards": ' > "$R/docs/delix/STATE.json"
run e6 ok "$WT" T001 "$P" --max-budget-usd 1
cp "$T/state.bak" "$R/docs/delix/STATE.json"
[ "$rc" = 4 ] && grep -qF STATE.json "$T/e6.err" && [ "$(calls)" = 0 ]; st $? "E6 an unreadable STATE.json is refused"
run e7 ok "$WT" T002 "$P" --max-budget-usd 1
[ "$rc" = 0 ] && [ "$(calls)" = 1 ]; st $? "E7 tier 1 starts"

# F: one card session per worktree; the child holds the lock (pass_fds) and stays in the caller's process group
: > "$OUT/calls"; rm -f "$OUT/held"
cd "$R" || bad "F cd to the main checkout"
STUB_MODE=hold OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 >"$T/oh" 2>"$T/eh" & SP=$!
i=0
while [ $i -lt 100 ]; do
  grep -q '^pid: ' "$T/oh" 2>/dev/null && [ -e "$OUT/held" ] && break
  sleep 0.1; i=$((i+1))
done
CP=$(sed -n 's/^pid: \([0-9][0-9]*\)$/\1/p' "$T/oh" 2>/dev/null | head -n 1)
[ -n "$CP" ] && [ -e "$OUT/held" ]; st $? "F1 a held run prints pid: and its child is running"
if [ -n "$CP" ] && [ -n "$SP" ]; then
  G1=$(ps -o pgid= -p "$CP" | tr -d ' '); G2=$(ps -o pgid= -p "$SP" | tr -d ' ')
  [ -n "$G1" ] && [ "$G1" = "$G2" ]; st $? "F2 the child is in the script's process group"
else bad "F2 the child is in the script's process group (skipped: no CP or SP)"; fi
run f3 ok "$WT" T001 "$P" --max-budget-usd 1
[ "$rc" = 3 ] && [ "$(calls)" = 1 ]; st $? "F3 a second run on the same worktree exits 3 without a call"
grep -qF "$LOCK" "$T/f3.err" && grep -qF "lsof $LOCK" "$T/f3.err"; st $? "F4 the refusal names the lock and lsof <lock>"
grep -qF '"subtype":"hold"' "$LOG" 2>/dev/null; st $? "F5 the exit 3 path leaves the log alone"
run f6 ok "$WT" T001 "$T/none.md" --max-budget-usd 1
[ "$rc" = 2 ] && [ "$(calls)" = 1 ]; st $? "F6 the prompt check comes before the lock"
if [ -n "$CP" ] && [ -n "$SP" ]; then
  kill -9 "$SP" 2>/dev/null; wait "$SP" 2>/dev/null
  kill -0 "$CP" 2>/dev/null; ALIVE=$?
  run f7 ok "$WT" T001 "$P" --max-budget-usd 1
  [ "$ALIVE" = 0 ] && [ "$rc" = 3 ]; st $? "F7 the script killed alone: its child still holds the lock"
else bad "F7 the script killed alone: its child still holds the lock (skipped: no CP or SP)"; fi
if [ -n "$CP" ] && [ -n "$SP" ]; then
  kill -9 "$CP" 2>/dev/null; i=0
  while [ $i -lt 50 ] && kill -0 "$CP" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  run f8 ok "$WT" T001 "$P" --max-budget-usd 1
  [ "$rc" = 0 ]; st $? "F8 with the child killed too, the next run starts"
else bad "F8 with the child killed too, the next run starts (skipped: no CP or SP)"; fi
CP=; SP=

# G: K710, a symlink at the log or the lock stops the run; summary values outside the allowlist print ?
: > "$OUT/calls"
rm -f "$LOG"; printf 'keep\n' > "$T/victim"; ln -s "$T/victim" "$LOG"
run g1 ok "$WT" T001 "$P" --max-budget-usd 1
rm -f "$LOG"
[ "$rc" = 2 ] && prefix g1 && grep -qF delix-run.jsonl "$T/g1.err" && [ "$(cat "$T/victim")" = keep ] && [ "$(calls)" = 0 ]
st $? "G1 a symlink at the log: exit 2, the target is untouched, no call"
: > "$OUT/calls"
rm -f "$LOCK"; printf 'keep\n' > "$T/victim2"; ln -s "$T/victim2" "$LOCK"
run g2 ok "$WT" T001 "$P" --max-budget-usd 1
rm -f "$LOCK"
[ "$rc" = 2 ] && prefix g2 && grep -qF delix-run.lock "$T/g2.err" && [ "$(cat "$T/victim2")" = keep ] && [ "$(calls)" = 0 ]
st $? "G2 a symlink at the lock: exit 2, the target is untouched, no call"
run g3 inject "$WT" T001 "$P" --max-budget-usd 1
[ "$rc" = 0 ] && [ "$(last g3)" = 'result: success cost_usd=? turns=3 duration_ms=4567 session=?' ] && [ "$(grep -c '^result:' "$T/g3.out")" = 1 ]
st $? "G3 a value outside [A-Za-z0-9_.:+-]{1,100} prints ? and adds no line"
: > "$OUT/calls"
rm -f "$LOG"; printf 'keep\n' > "$T/victim3"; ln "$T/victim3" "$LOG"
run g4 ok "$WT" T001 "$P" --max-budget-usd 1
rm -f "$LOG"
[ "$rc" = 2 ] && prefix g4 && grep -qF delix-run.jsonl "$T/g4.err" && [ "$(cat "$T/victim3")" = keep ] && [ "$(calls)" = 0 ]
st $? "G4 a hard link at the log: exit 2, the other file is untouched, no call (K717)"
yes old | head -n 500 > "$LOG"; chmod 644 "$LOG"
run g5 ok "$WT" T001 "$P" --max-budget-usd 1
[ "$rc" = 0 ] && [ "$("$PY" -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$LOG" 2>/dev/null)" = 0o600 ] && ! grep -q '^old$' "$LOG"
st $? "G5 a log left at 0644 is emptied and set to 0600 (K717)"
: > "$OUT/calls"
STUB_MODE=fifo FIFO_AT="$LOG" OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 <"$T/in" >"$T/g6.out" 2>"$T/g6.err" & SP=$!
i=0
while [ $i -lt 100 ] && kill -0 "$SP" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
if kill -0 "$SP" 2>/dev/null; then kill -9 "$SP" 2>/dev/null; wait "$SP" 2>/dev/null; rc=hung
else wait "$SP"; rc=$?; fi
SP=; rm -f "$LOG"
[ "$rc" = 5 ] && [ "$(last g6)" = 'result: missing' ] && [ "$(calls)" = 1 ]
st $? "G6 a FIFO put at the log during the run: exit 5 within 10 s, result: missing (K721)"
: > "$OUT/calls"; rm -f "$OUT/writer"
STUB_MODE=fifofeed FIFO_AT="$LOG" OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 <"$T/in" >"$T/g7.out" 2>"$T/g7.err" & SP=$!
i=0
while [ $i -lt 100 ] && kill -0 "$SP" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
if kill -0 "$SP" 2>/dev/null; then kill -9 "$SP" 2>/dev/null; wait "$SP" 2>/dev/null; rc=hung
else wait "$SP"; rc=$?; fi
WP=$(cat "$OUT/writer" 2>/dev/null); [ -n "$WP" ] && kill -9 "$WP" 2>/dev/null
SP=; WP=; rm -f "$LOG"
[ "$rc" = 5 ] && [ "$(last g7)" = 'result: missing' ] && [ "$(calls)" = 1 ]
st $? "G7 a FIFO that a writer keeps full: exit 5 within 10 s, result: missing (K721)"
# bgrun NAME MODE: run_card.py for T001 in the background; rc is its exit status, or "hung" when it is still running
# after 10 s (then it is killed by its pid) (K723)
bgrun(){ STUB_MODE=$2 OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 \
    <"$T/in" >"$T/$1.out" 2>"$T/$1.err" & SP=$!
  i=0
  while [ $i -lt 100 ] && kill -0 "$SP" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  if kill -0 "$SP" 2>/dev/null; then kill -9 "$SP" 2>/dev/null; wait "$SP" 2>/dev/null; rc=hung
  else wait "$SP"; rc=$?; fi
  SP=; }
: > "$OUT/calls"; rm -f "$OUT/writer"
bgrun g8 live
WP=$(cat "$OUT/writer" 2>/dev/null); [ -n "$WP" ] && kill -9 "$WP" 2>/dev/null
i=0; while [ -n "$WP" ] && [ $i -lt 50 ] && kill -0 "$WP" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
WP=; rm -f "$LOG"
[ "$rc" = 5 ] && [ "$(last g8)" = 'result: missing' ] && [ "$(calls)" = 1 ]
st $? "G8 a process that writes to the log after the child ends: exit 5 within 10 s, result: missing (K723)"
: > "$OUT/calls"
bgrun g9 sparse
rm -f "$LOG"
[ "$rc" = 5 ] && [ "$(last g9)" = 'result: missing' ] && [ "$(calls)" = 1 ]
st $? "G9 a 64 MiB log with no line break: exit 5 within 10 s, result: missing (K723)"
run g10 bigtail "$WT" T001 "$P" --max-budget-usd 1
rm -f "$LOG"
[ "$rc" = 0 ] && [ "$(last g10)" = 'result: success cost_usd=null turns=null duration_ms=null session=s-10' ]
st $? "G10 a result line after 5 MiB of other lines is still read: exit 0 and its summary (K723)"

if [ "$FAIL" = 0 ]; then echo "ALL PASSED"; else echo "FAILED"; exit 1; fi
