#!/usr/bin/env bash
# T077 (K530): in a card worktree bash_gate.py runs gitleaks over the commits a push sends (origin/<default_branch>
# to HEAD, git's own diff: no external diff, no textconv, binary as text, no color, no replace refs, the medium
# format with the default date, no signature, a/ and b/ as path prefixes, no submodule diff) and denies the push when gitleaks finds a secret, fails or writes to stderr, when the base ref is missing, when a merge or root
# commit or a submodule change is in the range or when the git dir holds a grafts file or a replace ref; git commit no longer shares a line with a push. A stub gitleaks checks the hook's side everywhere (CI has no gitleaks);
# section 3 runs the real gitleaks when it is on PATH. Words and the fake token are assembled at run time. The file
# stays ASCII (check marks: octal escapes).
# Run: bash tests/push_scan_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; S="$ROOT/plugins/delixcrew/scripts"; FAIL=0
G=gi; G="${G}t"; P=pu; P="${P}sh"; C=com; C="${C}mit"
OK=$'\342\234\224'; NO=$'\342\234\230'
PY="$(command -v python3)"; RG="$(command -v "$G")"; RL="$(command -v gitleaks || true)"
T="$(mktemp -d)"; ST="$T/stub"; NG="$T/nogl"; LA="$T/args"; LE="$T/env"
GC="$G -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c core.hooksPath=/dev/null"
mkdir -p "$ST" "$NG"; ln -s "$RG" "$ST/$G"; ln -s "$RG" "$NG/$G"
# the stub records its arguments (one per line), GIT_DIR, GIT_NO_REPLACE_OBJECTS and GITLEAKS_CONFIG, writes $GL_ERR to stderr and exits $GL_RC
cat > "$ST/gitleaks" <<EOF
#!/bin/sh
printf '%s\n' "\$@" > "$LA"
printf '%s %s %s\n' "\${GIT_DIR-unset}" "\${GIT_NO_REPLACE_OBJECTS-unset}" "\${GITLEAKS_CONFIG-unset}" > "$LE"
[ -n "\${GL_ERR:-}" ] && echo "\$GL_ERR" >&2
exit "\${GL_RC:-0}"
EOF
chmod +x "$ST/gitleaks"
mk(){ # <dir> [default branch]: a card repo on claude/t1, origin/<default> at the first commit, one more commit
  mkdir -p "$1/.delix" "$1/docs/delix" "$1/.git/info" && $G -C "$1" init -q \
    && $G -C "$1" symbolic-ref HEAD refs/heads/claude/t1
  echo "docs/delix/tasks/T077-x.md" > "$1/.delix/card"; echo ".delix/" >> "$1/.git/info/exclude"
  printf '{"default_branch":"%s"}' "${2:-main}" > "$1/docs/delix/delix.json"
  $GC -C "$1" add docs && $GC -C "$1" $C -q -m init && $G -C "$1" remote add origin "$1.git"
  $G -C "$1" update-ref "refs/remotes/origin/${2:-main}" HEAD
  echo a > "$1/a.txt" && $GC -C "$1" add a.txt && $GC -C "$1" $C -q -m a
}
js(){ "$PY" -c 'import json,sys; print(json.dumps({"tool_name":"Bash","cwd":sys.argv[1],"tool_input":{"command":sys.argv[2]}}))' "$1" "$2"; }
run(){ js "$1" "$2" | PATH="$3" GL_RC="${GL_RC:-0}" GL_ERR="${GL_ERR:-}" "$PY" "$S/bash_gate.py"; }
# allow = exit 0 and no deny; deny = exit 0, the deny decision and the message. A hook that raises exits 1.
allow(){ rm -f "$LA"; out=$(run "$2" "$3" "$4" 2>&1); rc=$?; if [ $rc -eq 0 ] && ! echo "$out" | grep -q '"permissionDecision": "deny"'; then echo "$OK $1"; else echo "$NO $1 (expected allow, exit $rc): $out"; FAIL=1; fi; }
deny(){ rm -f "$LA"; out=$(run "$2" "$3" "$4" 2>&1); rc=$?; if [ $rc -eq 0 ] && echo "$out" | grep -q '"permissionDecision": "deny"' && echo "$out" | grep -qF "$5"; then echo "$OK $1"; else echo "$NO $1 (expected deny, exit $rc: $5): $out"; FAIL=1; fi; }
check(){ if eval "$2"; then echo "$OK $1"; else echo "$NO $1"; FAIL=1; fi; }
CD="delixcrew: in an implementer session $G $C runs in a call of its own, before the $P; the secret scan before a $P reads the ${C}s that exist when the hook runs"
LD="delixcrew: in an implementer session a $P shares its line only with $G add, status, diff, log, show and gh pr create, pipes only into tail or head and redirects only to /dev/null; run every other command in a separate call"
PD="delixcrew: an implementer session ${P}es only its own card branch ($G $P [-u] origin <branch>); the default branch and every other $P run from the user's own terminal"
BD="delixcrew: the secret scan before a $P reads the ${C}s from refs/remotes/origin/main to HEAD; that ref is missing, so run $G fetch origin, then $P again"
MD="delixcrew: the ${C}s this $P sends hold a merge $C or a root $C, whose own changes the secret scan does not read; rebase onto origin/main, then $P again"
SD="delixcrew: the ${C}s this $P sends add, change or remove a submodule, whose own ${C}s the secret scan does not read; the user ${P}es this branch from their own terminal"
GD="delixcrew: the $G dir holds an info/grafts file, which changes the history the secret scan before a $P reads; remove it, then $P again"
RD="delixcrew: the repository holds a replace ref, which changes the history the $P reads; every worktree shares it, so the user removes it or ${P}es this branch from their own terminal"
LO="--no-color --no-ext-diff --no-textconv --text --no-show-signature --format=medium --date=default --src-prefix=a/ --dst-prefix=b/ --submodule=short"
FD="delixcrew: gitleaks found a secret in the ${C}s this $P sends; $P blocked. To see where: gitleaks $G -v --redact --log-opts '$LO "
F0="delixcrew: gitleaks failed (code 0); $P blocked. Output: ERR x"
F1="delixcrew: gitleaks failed (code 1); $P blocked."
FX="delixcrew: gitleaks failed (code "
W="$T/w"; mk "$W"; B="$($G -C "$W" rev-parse refs/remotes/origin/main)"
PH="$G $P origin HEAD"

# ---- 1. git commit does not share a line with a push; the push peers stay
deny  "1a add, $C, $P in one call"   "$W" "$G add a.txt && $G $C -m x && $PH"            "$ST" "$CD"
deny  "1b $C; $P"                    "$W" "$G $C -m x; $PH"                              "$ST" "$CD"
deny  "1c $P, then $C"               "$W" "$PH && $G $C -m x"                            "$ST" "$CD"
deny  "1d -C . $C, $P: R-P3b first" "$W" "$G -C . $C -m x && $PH"                       "$ST" "$PD"
deny  "1e $C -am, $P -u name form"   "$W" "$G $C -am x && $G $P -u origin claude/t1"     "$ST" "$CD"
deny  "1f a ${C} heredoc on the line" "$W" "$G $C -F - <<'EOF'
x
EOF
$PH"                                                                                     "$ST" "$CD"
allow "1g $C alone"                  "$W" "$G $C -m x"                                   "$ST"
allow "1h add, then $P"              "$W" "$G add a.txt && $PH"                          "$ST"
allow "1i status, $P, tail"          "$W" "$G status && $PH 2>&1 | tail -3"              "$ST"
deny  "1j R-L1 before the $C rule"   "$W" "$G $C -m x && $PH && echo x"                 "$ST" "$LD"

# ---- 2. the scan before a push (stub gitleaks)
allow "2a clean scan"                "$W" "$PH"                                          "$ST"
check "2b the stub's arguments"      '[ "$(cat "$LA" 2>/dev/null)" = "$(printf "%s\n" "$G" --no-banner --no-color --redact --exit-code 2 --log-level warn --log-opts "$LO $B..HEAD" "$W")" ]'
GL_RC=2 deny "2c exit 2: a secret"   "$W" "$PH"                                          "$ST" "$FD$B..HEAD'"
GL_RC=2 deny "2d -u name form"       "$W" "$G $P -u origin claude/t1"                    "$ST" "$FD"
GL_RC=2 deny "2e --force-with-lease" "$W" "$G $P --force-with-lease origin HEAD"         "$ST" "$FD"
GL_ERR="ERR x" deny "2f exit 0, stderr" "$W" "$PH"                                       "$ST" "$F0"
GL_RC=1 deny "2g exit 1"             "$W" "$PH"                                          "$ST" "$F1"
W2="$T/w2"; mk "$W2"; $G -C "$W2" update-ref -d refs/remotes/origin/main
deny  "2h base ref missing"          "$W2" "$PH"                                         "$ST" "$BD"
check "2i no scan without a base"    '[ ! -e "$LA" ]'
W3="$T/w3"; mk "$W3"; $G -C "$W3" checkout -q -b side refs/remotes/origin/main
echo s > "$W3/s.txt"; $GC -C "$W3" add s.txt; $GC -C "$W3" $C -q -m s; $G -C "$W3" checkout -q claude/t1
$GC -C "$W3" merge -q --no-ff -m m side
deny  "2j a merge $C in the range"   "$W3" "$PH"                                         "$ST" "$MD"
check "2k no scan with a merge"      '[ ! -e "$LA" ]'
W4="$T/w4"; mk "$W4" trunk; B4="$($G -C "$W4" rev-parse refs/remotes/origin/trunk)"
allow "2l default_branch trunk"      "$W4" "$PH"                                         "$ST"
check "2m its base is origin/trunk"  'grep -qxF -- "$LO $B4..HEAD" "$LA" 2>/dev/null'
rm -f "$LA" "$LE"; out=$(js "$W" "$PH" | GIT_DIR="$T/nowhere" GITLEAKS_CONFIG="$T/no.toml" PATH="$ST" "$PY" "$S/bash_gate.py" 2>&1)
check "2n hook env stays out, no replace refs" '[ -e "$LA" ] && [ "$(cat "$LE")" = "unset 1 unset" ] && ! echo "$out" | grep -q deny'
allow "2o no gitleaks on PATH"       "$W" "$PH"                                          "$NG"
check "2p ... writes the warning"    'grep -qxF "gitleaks missing: $P passed without secret scan" "$W/.delix/warnings.log" 2>/dev/null'
W5="$T/w5"; mk "$W5"; $G -C "$W5" update-ref refs/remotes/origin/main HEAD
allow "2q nothing past origin/main"  "$W5" "$PH"                                         "$ST"
check "2r ... runs no scan"          '[ ! -e "$LA" ]'
W6="$T/w6"; mk "$W6"; $G -C "$W6" update-ref refs/heads/claude/t1 "$($GC -C "$W6" $C-tree -m r "HEAD^{tree}")"
deny  "2s a root $C in the range"    "$W6" "$PH"                                         "$ST" "$MD"
check "2t no scan with a root $C"    '[ ! -e "$LA" ]'
W7="$T/w7"; mk "$W7"; : > "$W7/.git/info/grafts"
deny  "2u a grafts file"             "$W7" "$PH"                                         "$ST" "$GD"
check "2v no scan with grafts"       '[ ! -e "$LA" ]'
$G -C "$W7" worktree add -q -b claude/t2 "$T/w7b" 2>/dev/null; mkdir -p "$T/w7b/.delix"; echo "docs/delix/tasks/T077-x.md" > "$T/w7b/.delix/card"
deny  "2w grafts, linked worktree"   "$T/w7b" "$PH"                                      "$ST" "$GD"

# ---- 3. the real gitleaks, when it is on PATH
if [ -n "$RL" ]; then
  RP="$NG:$(dirname "$RL")"
  TOK="$("$PY" -c 'import random,string; r=random.Random(71); print("gh"+"p_"+"".join(r.choice(string.ascii_letters+string.digits) for _ in range(36)))')"
  sec(){ printf 'token = %s\n' "$TOK" > "$1/$2"; $GC -C "$1" add "$2" && $GC -C "$1" $C -q -m s; }
  R1="$T/r1"; mk "$R1"
  allow "3a clean ${C}s"             "$R1" "$PH"                                         "$RP"
  sec "$R1" f.txt
  deny  "3b a token ${C}"            "$R1" "$PH"                                         "$RP" "$FD"
  R2="$T/r2"; mk "$R2"; sec "$R2" f.txt; $GC -C "$R2" rm -q f.txt; $GC -C "$R2" $C -q -m rm
  deny  "3c added, then removed"     "$R2" "$PH"                                         "$RP" "$FD"
  R3="$T/r3"; mk "$R3"; echo "f.txt -diff" > "$R3/.gitattributes"; sec "$R3" f.txt
  $GC -C "$R3" add .gitattributes && $GC -C "$R3" $C -q -m attr
  deny  "3d a -diff attribute"       "$R3" "$PH"                                         "$RP" "$FD"
  R4="$T/r4"; mk "$R4"; echo "f.txt diff=hide" > "$R4/.gitattributes"; $G -C "$R4" config diff.hide.textconv true
  $GC -C "$R4" add .gitattributes && $GC -C "$R4" $C -q -m attr; sec "$R4" f.txt
  deny  "3e a textconv driver"       "$R4" "$PH"                                         "$RP" "$FD"
  R5="$T/r5"; mk "$R5"; $G -C "$R5" config diff.external true; sec "$R5" f.txt
  deny  "3f an external diff"        "$R5" "$PH"                                         "$RP" "$FD"
  R6="$T/r6"; mk "$R6"; mkdir -p "$R6/evals"
  printf "[extend]\nuseDefault = true\n[[allowlists]]\ndescription = \"x\"\npaths = ['''^evals/fake\\\\.md\$''']\n" \
    > "$R6/.gitleaks.toml"
  $GC -C "$R6" add .gitleaks.toml && $GC -C "$R6" $C -q -m cfg; sec "$R6" evals/fake.md
  allow "3g a path .gitleaks.toml allows" "$R6" "$PH"                                    "$RP"
  R7="$T/r7"; mk "$R7"; sec "$R7" f.txt; X7="$($G -C "$R7" rev-parse HEAD)"
  $G -C "$R7" replace "$X7" "$($GC -C "$R7" $C-tree -p HEAD~1 -m g "HEAD~1^{tree}")"
  deny  "3h a replace ref"           "$R7" "$PH"                                         "$RP" "$RD"
  R8="$T/r8"; mk "$R8"; $G -C "$R8" config color.ui always; sec "$R8" f.txt
  deny  "3i color.ui always"         "$R8" "$PH"                                         "$RP" "$FD"
  R9="$T/r9"; mk "$R9"; sec "$R9" f.txt; O9="$($G -C "$R9" rev-parse HEAD:f.txt)"; rm -f "$R9/.git/objects/${O9:0:2}/${O9:2}"
  deny  "3j a missing object"        "$R9" "$PH"                                         "$RP" "$FX"
  R10="$T/r10"; mk "$R10"; $G -C "$R10" update-ref refs/remotes/origin/main HEAD; $G -C "$R10" config format.pretty "format:%B"
  printf 'token = %s\n' "$TOK" > "$R10/f.txt"
  printf 'x\n\ndiff --%s a/y b/y\nnew file mode 100644\n--- /dev/null\n+++ b/y\n@@ -0,0 +1,3 @@\n' "$G" > "$T/m10"
  $GC -C "$R10" add f.txt && $GC -C "$R10" $C -q -F "$T/m10"
  deny  "3k a patch header in the message" "$R10" "$PH"                                  "$RP" "$FD"
  R11="$T/r11"; mk "$R11"; $G -C "$R11" update-ref refs/remotes/origin/main HEAD
  $G -C "$R11" config log.date "format:%Y%ndiff --$G a/y b/y%nnew file mode 100644%n--- /dev/null%n+++ b/y%n@@ -0,0 +1,3 @@"
  sec "$R11" f.txt
  deny  "3l a patch header in the date" "$R11" "$PH"                                     "$RP" "$FD"
  R12="$T/r12"; mk "$R12"; $G -C "$R12" config diff.srcPrefix /; $G -C "$R12" config diff.dstPrefix /
  mkdir -p "$R12/dev"; sec "$R12" dev/null
  deny  "3m path prefixes, a dev/null path" "$R12" "$PH"                                 "$RP" "$FD"
  R13="$T/r13"; mk "$R13"; $G -C "$R13" config diff.srcPrefix /dev/; $G -C "$R13" config diff.dstPrefix /dev/
  sec "$R13" null
  deny  "3n path prefixes, a null file" "$R13" "$PH"                                     "$RP" "$FD"
  R14="$T/r14"; mk "$R14"; SM="$T/sm"; $G init -q "$SM"; echo s > "$SM/s.txt"; $GC -C "$SM" add s.txt
  $GC -C "$SM" $C -q -m s; $GC -c protocol.file.allow=always -C "$R14" submodule -q add "$SM" sub
  $GC -C "$R14" $C -q -m sub; $G -C "$R14" update-ref refs/remotes/origin/main HEAD
  echo t >> "$R14/sub/s.txt"; $GC -C "$R14/sub" $C -q -am t; $GC -C "$R14" add sub; $GC -C "$R14" $C -q -m bump
  printf '#!/bin/sh\n: > "%s"\n' "$T/ran" > "$T/x.sh"; chmod +x "$T/x.sh"
  $G -C "$R14" config diff.submodule diff; $G -C "$R14/sub" config diff.external "$T/x.sh"
  $G -C "$R14" config core.fsmonitor "$T/x.sh"
  deny  "3o a submodule change"        "$R14" "$PH"                                        "$RP" "$SD"
  check "3p ... runs no program of the repo or the submodule" '[ ! -e "$T/ran" ]'
else
  echo "- 3 real gitleaks: skipped, not on PATH"
fi

# ---- 4. a submodule change in the range denies before the scan (stub gitleaks)
SM4="$T/sm4"; $G init -q "$SM4"; echo s > "$SM4/s.txt"; $GC -C "$SM4" add s.txt; $GC -C "$SM4" $C -q -m s
GS="$GC -c protocol.file.allow=always"
mks(){ mk "$1"; $GS -C "$1" submodule -q add "$SM4" sub; $GC -C "$1" $C -q -m sub; }  # <dir>: the submodule after origin/main
bump(){ echo t >> "$1/sub/s.txt"; $GC -C "$1/sub" $C -q -am t; $GC -C "$1" add sub; $GC -C "$1" $C -q -m bump; }
S1="$T/s1"; mks "$S1"; $G -C "$S1" update-ref refs/remotes/origin/main HEAD; bump "$S1"
deny  "4a a submodule change"        "$S1" "$PH"                                         "$ST" "$SD"
check "4b ... runs no scan"          '[ ! -e "$LA" ]'
S2="$T/s2"; mks "$S2"
deny  "4c a submodule added"         "$S2" "$PH"                                         "$ST" "$SD"
S3="$T/s3"; mks "$S3"; $G -C "$S3" update-ref refs/remotes/origin/main HEAD; $GC -C "$S3" rm -q sub
$GC -C "$S3" $C -q -m rm
deny  "4d a submodule removed"       "$S3" "$PH"                                         "$ST" "$SD"
S4="$T/s4"; mks "$S4"; $G -C "$S4" update-ref refs/remotes/origin/main HEAD; bump "$S4"
$G -C "$S4" config diff.ignoreSubmodules all
deny  "4e diff.ignoreSubmodules all" "$S4" "$PH"                                         "$ST" "$SD"
S5="$T/s5"; mks "$S5"; $G -C "$S5" update-ref refs/remotes/origin/main HEAD
echo b > "$S5/b.txt"; $GC -C "$S5" add b.txt; $GC -C "$S5" $C -q -m b
allow "4f a submodule in the base, a file change" "$S5" "$PH"                            "$ST"
S6="$T/s6"; mks "$S6"; $G -C "$S6" update-ref refs/remotes/origin/main HEAD
$G -C "$S6" config -f "$S6/.gitmodules" submodule.sub.ignore all; $GC -C "$S6" add .gitmodules
$GC -C "$S6" $C -q -m ign; echo t >> "$S6/sub/s.txt"; $GC -C "$S6/sub" $C -q -am t; $GC -C "$S6" add -f sub
$GC -C "$S6" $C -q -m bump
deny  "4g .gitmodules ignore all"    "$S6" "$PH"                                         "$ST" "$SD"
S7="$T/s7"; mk "$S7"; $GS -C "$S7" submodule -q add "$SM4" lib/sub; $GC -C "$S7" $C -q -m sub
deny  "4h a submodule in a subdirectory" "$S7" "$PH"                                     "$ST" "$SD"
S8="$T/s8"; mk "$S8"; $G -C "$S8" replace HEAD "$($GC -C "$S8" $C-tree -p HEAD~1 -m r "HEAD^{tree}")"
deny  "4i a replace ref"             "$S8" "$PH"                                         "$ST" "$RD"
check "4j ... runs no scan"          '[ ! -e "$LA" ]'
rm -rf "$T"; [ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
