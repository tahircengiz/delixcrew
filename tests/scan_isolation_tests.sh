#!/usr/bin/env bash
# The secret scan of feedback and triage text does not depend on the project it runs in: a project's gitleaks files,
# GITLEAKS_* variables and an inline allow comment change nothing. Run: bash tests/scan_isolation_tests.sh
# No network, no real gh, nothing is sent. Every case runs with a gitleaks stub that honours the same settings as
# gitleaks 8.30.1 and, when gitleaks is installed, with the real one. The fake token is made at run time, never printed.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; S="$ROOT/plugins/delixcrew/scripts"; FAIL=0
T="$(cd "$(mktemp -d)" && pwd -P)"
REAL="$(command -v gitleaks || true)"
for v in $(env | sed -n 's/^\(GITLEAKS_[A-Za-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
export DELIXCREW_FEEDBACK_DIR="$T/q" DELIXCREW_TRIAGE_DIR="$T/tri" HOME="$T/home" USER="alice-test" SIT="$T" TMPDIR="$T/tmp"
mkdir -p "$HOME" "$TMPDIR" "$T/stub" "$T/realbin" "$T/plain" "$T/loose" "$T/ignore"
ok(){ echo "✔ $1"; }; bad(){ echo "✘ $1"; FAIL=1; }
verdict(){ printf '%s\n' "$1" | grep '^VERDICT' || echo "no VERDICT"; }  # the only output line a failure prints

# --- stubs -------------------------------------------------------------------
cat > "$T/stub/gitleaks" <<'PY'
#!/usr/bin/env python3
import os, sys
text = sys.stdin.read()
with open(os.path.join(os.environ["SIT"], "gl.log"), "a") as f:
    f.write("%s|%d|%s\n" % (os.getcwd(), len(os.listdir(".")), ",".join(k for k in os.environ if k.startswith("GITLEAKS_"))))
if os.environ.get("GL_RC"):
    sys.exit(int(os.environ["GL_RC"]))
if os.path.exists(".gitleaks.toml") or os.path.exists(".gitleaksignore") or any(k.startswith("GITLEAKS_") for k in os.environ):
    sys.exit(0)
for line in text.splitlines():
    if "ghp_" in line and ("gitleaks:allow" not in line or "--ignore-gitleaks-allow" in sys.argv):
        print("RuleID:      github-pat"); sys.exit(2)
PY
cat > "$T/stub/gh" <<'PY'
#!/usr/bin/env python3
import json, sys
a = sys.argv[1:]
if a[:3] != ["issue", "view", "-R"] or "--json" not in a:
    sys.stderr.write("stub: unsupported\n"); sys.exit(1)
full = {"title": "Copy the marker", "body": "Body.", "state": "OPEN",
        "url": "https://github.com/tahircengiz/delixcrew/issues/17", "author": {"login": "someone-else"},
        "labels": [], "comments": []}
print(json.dumps({k: full[k] for k in a[a.index("--json") + 1].split(",")}))
PY
printf '#!/bin/sh\necho "9.9.9 (Claude Code)"\n' > "$T/stub/claude"
chmod +x "$T/stub/"*
[ -n "$REAL" ] && ln -s "$REAL" "$T/realbin/gitleaks"
BASE="$T/stub:$PATH"; export PATH="$BASE"

# --- projects ----------------------------------------------------------------
LOOSE="$(printf '[extend]\nuseDefault = true\n[[allowlists]]\ndescription = "all"\nregexes = [".*"]\n')"
printf '%s\n' "$LOOSE" > "$T/loose/.gitleaks.toml"; printf '%s\n' "$LOOSE" > "$T/loose.toml"
i=1; while [ $i -le 60 ]; do echo ":github-pat:$i"; i=$((i+1)); done > "$T/ignore/.gitleaksignore"

# --- drafts and triage records -----------------------------------------------
python3 "$S/feedback.py" enable >/dev/null || bad "setup: enable"
draft(){ # title, context kind (secret / allow / clean) -> F id
  python3 -c 'import json, random, string, sys
tok = "gh" + "p_" + "".join(random.choice(string.ascii_letters + string.digits) for _ in range(36))
ctx = {"secret": "value %s here" % tok, "allow": "value %s here gitleaks:allow" % tok, "clean": "nothing here"}[sys.argv[2]]
print(json.dumps({"kind": "bug", "component": "feedback", "title": sys.argv[1], "actual": "It hangs.",
                  "expected": "It returns.", "repro": ["run preview"], "context": ctx}))' "$1" "$2" \
    | (cd "$T/plain" && python3 "$S/feedback.py" add) | sed -n 's/^\(F[0-9]*\).*/\1/p'; }
record(){ # issue, kind (as above)
  python3 -c 'import hashlib, json, random, string, sys
tok = "gh" + "p_" + "".join(random.choice(string.ascii_letters + string.digits) for _ in range(36))
why = {"secret": "Later: %s here." % tok, "allow": "Later: %s here gitleaks:allow" % tok, "clean": "Later."}[sys.argv[1]]
print(json.dumps({"issue_sha": hashlib.sha256(b"Copy the marker\nBody.").hexdigest()[:12], "decision": "defer",
                  "reason": why}))' "$2" | (cd "$T/plain" && python3 "$S/triage.py" record "$1") >/dev/null 2>&1 \
    || bad "setup: record $1"; }
F_SECRET=$(draft "Preview hangs" secret); F_ALLOW=$(draft "List is empty" allow); F_CLEAN=$(draft "Drop is slow" clean)
[ -n "$F_SECRET" ] && [ -n "$F_ALLOW" ] && [ -n "$F_CLEAN" ] || bad "setup: drafts"
record 11 secret; record 12 allow; record 13 clean

# --- cases -------------------------------------------------------------------
tmp_empty(){ [ -z "$(ls -A "$TMPDIR")" ]; }
finds(){ # name, script, id, project dir
  local out rc; out=$(cd "$4" && python3 "$S/$2.py" preview "$3" 2>&1); rc=$?
  [ $rc -eq 4 ] && verdict "$out" | grep -qF "gitleaks (rule github-pat)" && ok "$W, $2: $1: finding, BLOCKED" \
    || bad "$W, $2: $1 (rc=$rc, $(verdict "$out"))"; }
clean(){ # script, id
  local out rc; out=$(cd "$T/plain" && python3 "$S/$1.py" preview "$2" 2>&1); rc=$?
  [ $rc -eq 0 ] && verdict "$out" | grep -q "CLEAN" && ok "$W, $1: text without a secret: CLEAN" \
    || bad "$W, $1: text without a secret (rc=$rc, $(verdict "$out"))"; }
suite(){ # W is the gitleaks in use
  local s id al cl
  for s in feedback triage; do
    if [ $s = feedback ]; then id=$F_SECRET al=$F_ALLOW cl=$F_CLEAN; else id=11 al=12 cl=13; fi
    finds "plain folder (control)" $s "$id" "$T/plain"
    clean $s "$cl"
    finds "loose .gitleaks.toml in the folder" $s "$id" "$T/loose"
    finds ".gitleaksignore in the folder" $s "$id" "$T/ignore"
    export GITLEAKS_CONFIG="$T/loose.toml"; finds "GITLEAKS_CONFIG" $s "$id" "$T/plain"; unset GITLEAKS_CONFIG
    export GITLEAKS_CONFIG_TOML="$LOOSE"; finds "GITLEAKS_CONFIG_TOML" $s "$id" "$T/plain"; unset GITLEAKS_CONFIG_TOML
    finds "inline allow comment" $s "$al" "$T/plain"
    tmp_empty && ok "$W, $s: no temporary folder left" || bad "$W, $s: temporary folder left"
  done; }

W="stub"; : > "$T/gl.log"; export GITLEAKS_LOG_LEVEL=debug
(cd "$T/loose" && python3 "$S/feedback.py" preview "$F_CLEAN" >/dev/null 2>&1); unset GITLEAKS_LOG_LEVEL
[ -s "$T/gl.log" ] && ! grep -vq '|0|$' "$T/gl.log" && ! grep -qF "$T/loose|" "$T/gl.log" \
  && ok "stub: gitleaks runs in an empty folder without GITLEAKS_*" || bad "stub: gitleaks' folder or environment"
suite

# --- fail-closed ---------------------------------------------------------------
for s in feedback triage; do
  [ $s = feedback ] && id=$F_CLEAN || id=13
  out=$(cd "$T/plain" && GL_RC=1 python3 "$S/$s.py" preview "$id" 2>&1); rc=$?
  [ $rc -eq 4 ] && verdict "$out" | grep -qF "gitleaks failed (rc 1)" && tmp_empty \
    && ok "$s: gitleaks fails: BLOCKED, no temporary folder left" || bad "$s: gitleaks fails (rc=$rc, $(verdict "$out"))"
done
# name, what subprocess.run raises, expected reason; in process, both scripts share feedback.gitleaks
raises(){
  out=$(cd "$T/plain" && python3 -c 'import os, subprocess, sys
sys.path.insert(0, sys.argv[1]); import feedback
def run(*a, **k):
    open(os.path.join(k["cwd"], "left"), "w").close()  # a file in the folder must not stop the cleanup
    raise eval(sys.argv[2])
feedback.subprocess.run = run
print(feedback.gitleaks("x"))' "$S" "$2" 2>&1 | tail -1)
  [ "$out" = "$3" ] && tmp_empty && ok "$1: \"$3\", no temporary folder left" || bad "$1 ($out)"; }
raises "gitleaks missing"      'FileNotFoundError()'                          "gitleaks not found"
raises "gitleaks times out"    'subprocess.TimeoutExpired("gitleaks", 30)'    "gitleaks failed (timeout)"
raises "gitleaks not runnable" 'PermissionError()'                            "gitleaks failed (not runnable)"
out=$(cd "$T/plain" && python3 -c 'import sys
sys.path.insert(0, sys.argv[1]); import feedback
def no(*a, **k): raise FileNotFoundError("no temporary folder")
feedback.tempfile.mkdtemp = no
print(feedback.gitleaks("x"))' "$S" 2>&1 | tail -1)
case "$out" in "gitleaks "*) ok "no temporary folder can be made: BLOCKED ($out)";; *) bad "no temporary folder can be made ($out)";; esac

# --- the real gitleaks: every setting once through feedback.gitleaks, then both scripts end to end ---------------
scan(){ # name, text kind (secret / allow), project dir
  local out; out=$(cd "$3" && python3 -c 'import random, string, sys
sys.path.insert(0, sys.argv[1]); import feedback
tok = "gh" + "p_" + "".join(random.choice(string.ascii_letters + string.digits) for _ in range(36))
print(feedback.gitleaks("value %s here%s" % (tok, " gitleaks:allow" if sys.argv[2] == "allow" else "")))' "$S" "$2" 2>&1 | tail -1)
  [ "$out" = "gitleaks (rule github-pat)" ] && ok "$W: $1: finding" || bad "$W: $1 ($out)"; }
if [ -n "$REAL" ]; then
  W="gitleaks $("$REAL" version 2>/dev/null)"; export PATH="$T/realbin:$BASE"
  scan "plain folder (control)" secret "$T/plain"
  scan ".gitleaksignore in the folder" secret "$T/ignore"
  export GITLEAKS_CONFIG="$T/loose.toml"; scan "GITLEAKS_CONFIG" secret "$T/plain"; unset GITLEAKS_CONFIG
  export GITLEAKS_CONFIG_TOML="$LOOSE"; scan "GITLEAKS_CONFIG_TOML" secret "$T/plain"; unset GITLEAKS_CONFIG_TOML
  scan "inline allow comment" allow "$T/plain"
  finds "loose .gitleaks.toml in the folder" feedback "$F_SECRET" "$T/loose"
  finds "loose .gitleaks.toml in the folder" triage 11 "$T/loose"
  clean feedback "$F_CLEAN"
  tmp_empty && ok "$W: no temporary folder left" || bad "$W: temporary folder left"
else echo "- gitleaks not installed: the cases ran with the stub only"; fi

rm -rf "$T"; [ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
