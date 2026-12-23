#!/usr/bin/env bash
# T093 (K647): the write gate, the Bash gate and the Stop gate find the card from any directory at or below the card
# worktree's root (a subdirectory, a submodule, a repository or a worktree inside it), judge a relative path from the
# shell's directory, and stay inactive where no card governs the directory. A stub gitleaks checks where the scan before
# a commit runs (CI has no gitleaks); the real one runs where it is on PATH. The trigger words are assembled at run
# time; this file holds none of them, and it stays ASCII (the check marks and the lock sign are octal escapes).
# Run: bash tests/subdir_gate_tests.sh
set -u
unset DELIXCREW_FEEDBACK_DIR DELIXCREW_TRIAGE_DIR
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; S="$ROOT/plugins/delixcrew/scripts"; FAIL=0
G=gi; G="${G}t"; PU=pu; PU="${PU}sh"; CO=com; CO="${CO}mit"; R=rem; R="${R}ote"
OK=$'\342\234\224'; NO=$'\342\234\230'; LOCK=$(printf '\360\237\224\220')
T="$(cd "$(mktemp -d)" && pwd -P)"; M="$T/m"; W="$M/.claude/worktrees/x"; Y="$M/.claude/worktrees/y"; P="$T/p"
GC="$G -c user.name=t -c user.email=t@t -c ${CO}.gpgsign=false -c core.hooksPath=/dev/null -c protocol.file.allow=always"
CARD="docs/delix/tasks/T093-x.md"; OTHER="docs/delix/tasks/T094-y.md"
VALID='{"protected_paths": ["scripts/x.py", "auth/**"], "test_paths": ["tests/**"], "test_command": "pwd -P > .delix/ran"}'
PUSHMSG="an implementer session ${PU}es only its own card branch"
PROT="is a protected path"
SHELLW="the command writes to a protected path"
OUTSIDE="is outside the worktree ($W)"
DOCS="is the card or under docs/delix"
TEST="cannot be modified (no test weakening)"
SECRET="found a secret in the staged changes"
mkrepo(){ # <dir>: one commit on main with delix.json, the card (Tier 3, approved) and some files
  mkdir -p "$1/docs/delix/tasks" "$1/scripts" "$1/tests" "$1/web/deep" "$1/src" "$1/auth" && $G -C "$1" init -q && $G -C "$1" symbolic-ref HEAD refs/heads/main
  printf '%s' "$VALID" > "$1/docs/delix/delix.json"
  printf '# T093\n\n| id | tier |\n|---|---|\n| T093 | 3 |\n\n**%s Approved:** 2026-12-12 t\n\n## Files\n- Modify: `auth/a.txt`, `tests/b_tests.sh`\n\n## Steps\n1. none\n' "$LOCK" > "$1/$CARD"
  for f in scripts/x.py auth/a.txt auth/b.txt tests/a_tests.sh tests/b_tests.sh web/deep/w.txt src/free.py; do echo x > "$1/$f"; done
  $G -C "$1" add -A && $GC -C "$1" "$CO" -q -m init; }
mark(){ mkdir -p "$1/.delix"; echo "${2:-$CARD}" > "$1/.delix/card"; }
# Fixtures by direct calls, never through a hook: M is a main checkout; W its card worktree, with a submodule (sm), a
# plain repository (repo), a bare one (bare) and a worktree (wt) inside; Y a worktree without a card; P a main checkout
# that is itself the card worktree, with the submodule and a worktree (wt) inside
mkrepo "$T/lib"; mkrepo "$M"; $GC -C "$M" submodule --quiet add "$T/lib" sm >/dev/null 2>&1; $GC -C "$M" "$CO" -q -m sm
$G init -q --bare "$T/o.${G}"; $G -C "$T/o.${G}" symbolic-ref HEAD refs/heads/main  # not the machine's init.defaultBranch
$G -C "$M" "$R" add origin "$T/o.${G}"; $GC -C "$M" "$PU" -q origin main 2>/dev/null; $G -C "$M" "$R" set-head origin main >/dev/null
$GC clone -q "$T/o.${G}" "$P" 2>/dev/null; $GC -C "$P" submodule --quiet update --init >/dev/null 2>&1; $GC -C "$P" worktree add -q -b claude/p "$P/wt" 2>/dev/null
for d in "$M" "$P"; do echo ".delix/" >> "$d/.$G/info/exclude"; done
$GC -C "$M" worktree add -q -b claude/t1 "$W" 2>/dev/null; $GC -C "$M" worktree add -q -b claude/y "$Y" 2>/dev/null
$GC -C "$W" submodule --quiet update --init >/dev/null 2>&1
$G init -q "$W/repo"; $G init -q --bare "$W/bare"; $GC -C "$W" worktree add -q -b claude/t2 "$W/wt" 2>/dev/null
mark "$W"; mark "$P"; ln -s "$W" "$T/link"; ln -s "$W/web" "$T/weblink"

hj(){ # <tool> <cwd> <path or command> [content]
  python3 -c 'import json, sys
tool, cwd, path = sys.argv[1:4]
ti = {"command": path} if tool == "Bash" else {"file_path": path}
if len(sys.argv) > 4:
    ti["content"] = sys.argv[4]
print(json.dumps({"tool_name": tool, "cwd": cwd, "tool_input": ti}))' "$@"; }
run(){ OUT=$(cd "$W" && printf '%s\n' "$2" | python3 "$S/$1" 2>"$T/err"); RC=$?; ERR=$(cat "$T/err"); }  # started in W, as a session is
ok(){ echo "$OK $1"; }
ko(){ echo "$NO $1: $2"; FAIL=1; }
isdeny(){ printf '%s' "$OUT" | grep -qF '"permissionDecision": "deny"'; }
clean(){ ! printf '%s' "$ERR" | grep -qF Traceback; }
allow(){ run "$2" "$3"; if [ $RC -eq 0 ] && ! isdeny && clean; then ok "$1"; else ko "$1" "expected allow, exit $RC: $OUT $ERR"; fi; }
deny(){ run "$2" "$3"; if [ $RC -eq 0 ] && isdeny && printf '%s' "$OUT" | grep -qF -- "$4" && clean; then ok "$1"; else ko "$1" "expected deny ($4), exit $RC: $OUT $ERR"; fi; }
quiet(){ run "$2" "$3"; if [ $RC -eq 0 ] && [ -z "$OUT$ERR" ]; then ok "$1"; else ko "$1" "expected no output, exit $RC: $OUT $ERR"; fi; }
check(){ if [ "$2" = "$3" ]; then ok "$1"; else ko "$1" "expected '$3', got '$2'"; fi; }
sends(){ hj Bash "$1" "$G $PU origin main"; }
saves(){ hj Bash "$1" "$G $CO -m x"; }

echo "== D: every directory of the card worktree is under the gates"
for d in "" /web /web/deep /sm /repo /wt /wt/web; do
  deny "D1 <root>$d: $PU to main" bash_gate.py "$(sends "$W$d")" "$PUSHMSG"
  deny "D2 <root>$d: a protected path outside Files" write_gate.py "$(hj Write "$W$d" "$W/auth/b.txt" y)" "$PROT"
  allow "D3 <root>$d: a protected path, listed and approved" write_gate.py "$(hj Write "$W$d" "$W/auth/a.txt" y)"
done
deny "D4 a symlink to a subdirectory" bash_gate.py "$(sends "$T/weblink")" "$PUSHMSG"
mark "$W/web"; deny "D5 a .delix/card in a subdirectory is not a root" bash_gate.py "$(sends "$W/web")" "$PUSHMSG"; rm -r "$W/web/.delix"
mark "$W/sm"; $G -C "$W/sm" add -f .delix/card
deny "D6 a card that came with a submodule does not hide the worktree's" bash_gate.py "$(sends "$W/sm")" "$PUSHMSG"
$G -C "$W/sm" rm -rqf --cached .delix; rm -r "$W/sm/.delix"
for d in web sm; do deny "D7 a main checkout that is the card worktree: $d" write_gate.py "$(hj Write "$P/$d" "$P/auth/b.txt" y)" "$PROT"; done

echo "== P: a relative path counts from the shell's directory"
deny "P1 ../auth/b.txt" write_gate.py "$(hj Write "$W/web" ../auth/b.txt y)" "$PROT"
allow "P2 ../auth/a.txt, listed and approved" write_gate.py "$(hj Write "$W/web" ../auth/a.txt y)"
allow "P3 the same through a symlink to the root" write_gate.py "$(hj Write "$T/link/web" "$T/link/auth/a.txt" y)"
allow "P4 auth/b.txt is web/auth/b.txt there" write_gate.py "$(hj Write "$W/web" auth/b.txt y)"
deny "P5 ../../out.txt leaves the worktree" write_gate.py "$(hj Write "$W/web" ../../out.txt y)" "$OUTSIDE"
deny "P6 an existing test file" write_gate.py "$(hj Write "$W/web" ../tests/a_tests.sh y)" "$TEST"
allow "P7 an existing test file in Files" write_gate.py "$(hj Write "$W/web" ../tests/b_tests.sh y)"
deny "P8 the card" write_gate.py "$(hj Write "$W/web" "../$CARD" y)" "$DOCS"
deny "P9 the marker, another card" write_gate.py "$(hj Write "$W/web" ../.delix/card "$OTHER")" "names T093"
allow "P10 the marker, the same card" write_gate.py "$(hj Write "$W/web" ../.delix/card "$CARD")"
deny "P11 shell redirect" bash_gate.py "$(hj Bash "$W/web" 'echo y > ../auth/b.txt')" "$SHELLW"
deny "P12 shell redirect after cd .." bash_gate.py "$(hj Bash "$W/web" 'cd .. && echo y > auth/b.txt')" "$SHELLW"
deny "P13 cp from a deeper directory" bash_gate.py "$(hj Bash "$W/web/deep" 'cp w.txt ../../auth/b.txt')" "$SHELLW"
allow "P14 shell redirect to a free file" bash_gate.py "$(hj Bash "$W/web" 'echo y > out.txt')"
deny "P15 shell redirect inside a protected directory" bash_gate.py "$(hj Bash "$W/auth" 'echo y > b.txt')" "$SHELLW"
allow "P16 ... a file descriptor is no target" bash_gate.py "$(hj Bash "$W/auth" 'ls 2>&1 | tail -1')"
allow "P17 ... nor is an option" bash_gate.py "$(hj Bash "$W/auth" "cp -r $T/lib $T/lib2")"

echo "== G: git commands act on the work tree the shell stands in"
for d in "$W/web" "$T/link/web"; do allow "G1 ${d#"$T"}: the own branch" bash_gate.py "$(hj Bash "$d" "$G $PU -u origin HEAD")"; done
for d in sm repo wt bare gone; do deny "G2 $d: not the card's branch" bash_gate.py "$(hj Bash "$W/$d" "$G $PU origin HEAD")" "$PUSHMSG"; done
$G -C "$W/repo" config alias.zz "$PU origin main"
deny "G3 an alias of the repository inside" bash_gate.py "$(hj Bash "$W/repo" "$G zz")" "$PUSHMSG"
$G -C "$W/repo" config core.worktree "$W"
deny "G4 a repository inside that names the root as its work tree" bash_gate.py "$(hj Bash "$W/repo" "$G $PU origin HEAD")" "$PUSHMSG"
$G -C "$W/repo" config --unset core.worktree
ST="$T/stub"; mkdir "$ST"; printf '#!/bin/sh\npwd -P >> "%s"\nexit 0\n' "$T/scans" > "$ST/gitleaks"; chmod +x "$ST/gitleaks"
scans(){ rm -f "$T/scans"; PATH="$ST:$PATH" run bash_gate.py "$(saves "$1")"; tr '\n' ' ' < "$T/scans" 2>/dev/null; }
check "G5 the scan before a $CO, at the root" "$(scans "$W")" "$W "
check "G6 from a subdirectory: the whole index" "$(scans "$W/web/deep")" "$W "
check "G7 from a submodule: both indexes" "$(scans "$W/sm")" "$W $W/sm "
PATH="$ST:$PATH" deny "G8 a directory git cannot name" bash_gate.py "$(saves "$W/bare")" "rev-parse failed; ${CO} blocked"
if command -v gitleaks >/dev/null 2>&1; then
  KEY=$(python3 -c 'import random
random.seed(7)
print("AK" + "IA" + "".join(random.choice("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567") for _ in range(16)))')
  echo "k = \"$KEY\"" > "$W/src/new.py"; $G -C "$W" add src/new.py
  for d in "" /web; do deny "G9 <root>$d: a fake key staged in src/" bash_gate.py "$(saves "$W$d")" "$SECRET"; done
  $G -C "$W" rm -q -f --cached src/new.py; rm "$W/src/new.py"
  allow "G10 nothing staged" bash_gate.py "$(saves "$W/web")"
else
  echo "- G9, G10 real gitleaks: skipped, not on PATH"
fi

echo "== S: the Stop gate works on the root"
cat > "$T/stop.py" <<'PY'
import os, runpy, sys
scripts, record = sys.argv[1:3]
sys.path.insert(0, scripts)
import common
common.trust_file = lambda: record
script = os.path.join(scripts, "stop_gate.py")
sys.argv = [script]
runpy.run_path(script, run_name="__main__")
PY
approve(){ # <repository> <checkout whose command list counts>: the only entry of the record
  python3 -c 'import json, os, sys
sys.path.insert(0, sys.argv[1])
import common
rec, repo, tree = sys.argv[2:5]
key = common.trust_key(repo, common.stop_commands(tree))
os.makedirs(os.path.dirname(rec), mode=0o700, exist_ok=True)
with open(os.open(rec, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
    json.dump({"version": 1, "entries": [{"git_common_dir": key[0], "sha256": key[1]}]}, f)' "$S" "$T/trust/trust.json" "$1" "$2"; }
stop(){ (cd "$W" && hj Stop "$1" x | python3 "$T/stop.py" "$S" "$T/trust/trust.json" >/dev/null 2>"$T/err"); RC=$?; ERR=$(cat "$T/err"); }
stop "$W/web"; check "S1 not approved: exit 2" "$RC" 2
check "S2 ... the command names the root" "$(printf '%s' "$ERR" | grep -cF "cd $W && python3")" 1
check "S3 ... the result file is at the root" "$(ls -d "$W/.delix/test-result.txt" "$W/web/.delix" 2>/dev/null)" "$W/.delix/test-result.txt"
approve "$W/repo" "$W"; stop "$W/repo"; check "S4 an approval of the repository inside does not count: exit 2" "$RC" 2
approve "$W" "$W"; stop "$W/web"; check "S5 approved: exit 0" "$RC" 0
check "S6 ... the commands ran at the root" "$(cat "$W/.delix/ran" 2>/dev/null)" "$W"
rm -r "$T/trust"; echo '# NEEDS_CONTEXT' > "$W/.delix/report.md"; stop "$W/web"
check "S7 the report at the root is read" "$RC$ERR" 0; rm "$W/.delix/report.md"

echo "== B: a broken delix.json blocks below the root too"
printf 'x' > "$W/docs/delix/delix.json"
deny "B1 Bash" bash_gate.py "$(hj Bash "$W/web" ls)" "this card worktree stays blocked"
allow "B2 the report under .delix" write_gate.py "$(hj Write "$W/web" ../.delix/report.md y)"
printf '%s' "$VALID" > "$W/docs/delix/delix.json"

echo "== N: no card, no gate"
quiet "N1 the main checkout, a subdirectory" bash_gate.py "$(sends "$M/web")"
quiet "N2 a worktree without a card" bash_gate.py "$(sends "$Y")"
quiet "N3 outside every repository" bash_gate.py "$(sends "$T")"
quiet "N4 a directory that does not exist" write_gate.py "$(hj Write "$T/none/x" a y)"
mark "$M" "$OTHER"
deny "N5 a card in the main checkout counts in its subdirectories" bash_gate.py "$(sends "$M/web")" "$PUSHMSG"
quiet "N6 a worktree inside does not take it" bash_gate.py "$(sends "$Y")"
quiet "N7 nor does a subdirectory there" write_gate.py "$(hj Write "$Y/web" ../auth/b.txt y)"
deny "N8 the card worktree keeps its own" write_gate.py "$(hj Write "$W/web" ../.delix/card "$OTHER")" "names T093"
rm -r "$M/.delix"
quiet "N9 known limit: a worktree inside P does not take P's card" bash_gate.py "$(sends "$P/wt")"
mkrepo "$T/s"; $G -C "$T/s" init -q --separate-git-dir "$T/s.${G}"; echo ".delix/" >> "$T/s.${G}/info/exclude"; mark "$T/s"
$GC -C "$T/s" worktree add -q -b claude/s "$T/s/wt" 2>/dev/null
deny "N10 a main checkout with a .$G file" bash_gate.py "$(sends "$T/s/web")" "$PUSHMSG"
quiet "N11 ... its card does not reach a worktree inside" bash_gate.py "$(sends "$T/s/wt")"
printf '{"cards": {"T093": {"file": "%s", "status": "accepted"}}}' "$CARD" > "$P/docs/delix/STATE.json"
$G -C "$P" add docs; $GC -C "$P" "$CO" -q -m done; $GC -C "$P" "$PU" -q origin main 2>/dev/null; $G -C "$M" fetch -q origin
for x in bash_gate.py write_gate.py stop_gate.py; do
  run $x "$(hj Write "$W/web" ../auth/b.txt y)"
  check "N12 $x: a finished card, one line on stderr" "$RC$OUT$(printf '%s\n' "$ERR" | grep -cF "names T093, which is accepted on origin/HEAD")" 01
done

rm -rf "$T"
[ $FAIL -eq 0 ] && echo "ALL PASSED" || echo "FAILED"
exit $FAIL
