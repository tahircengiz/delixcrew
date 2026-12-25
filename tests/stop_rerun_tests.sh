#!/usr/bin/env bash
# T095: a continued turn (stop_hook_active) does not skip the Stop gate. It runs again until the tests pass, at most
# three red runs in one turn; it skips the run only when the work tree is the one of the last green run. The approval
# record is a test record in the temp directory (K203). The file stays ASCII.
# Run: bash tests/stop_rerun_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
python3 - "$ROOT/plugins/delixcrew/scripts" <<'PY'
import json
import os
import resource
import shutil
import subprocess
import sys
import tempfile
import time

S = sys.argv[1]
sys.path.insert(0, S)
import common  # noqa: E402

T = os.path.realpath(tempfile.mkdtemp())
REC = os.path.join(T, "record", "trust.json")
RUN = os.path.join(T, "run.py")
ENV = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
fail = 0


def report(ok, label, detail=""):
    global fail
    fail = fail if ok else 1
    print(("\u2714 " if ok else "\u2718 ") + label + ("" if ok else ": " + detail))


def w(path, text, mode="w"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, mode, encoding="utf-8") as f:
        f.write(text)


def git(d, *a):
    r = subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", "-c", "commit.gpgsign=false", "-c",
                        "core.hooksPath=/dev/null", "-C", d, *a], capture_output=True, text=True, env=ENV)
    assert r.returncode == 0, (a, r.stderr)
    return r.stdout


def trust(d):
    os.makedirs(os.path.dirname(REC), mode=0o700, exist_ok=True)
    entry = {"git_common_dir": os.path.realpath(d + "/.git"), "sha256": common.commands_hash(common.stop_commands(d)),
             "approved_at": "2026-12-16T00:00:00+00:00"}
    old = json.load(open(REC))["entries"] if os.path.exists(REC) else []
    w(REC, json.dumps({"version": 1, "entries": old + [entry]}))
    os.chmod(REC, 0o600)


def repo(name, command="echo run >> .delix/runs; test ! -e broken", approve=True):
    d = os.path.join(T, name)
    os.makedirs(d)
    git(d, "init", "-q")
    git(d, "symbolic-ref", "HEAD", "refs/heads/claude/t1")
    w(d + "/docs/delix/delix.json", json.dumps({"test_command": command}))
    w(d + "/a.txt", "a\n")
    w(d + "/.gitignore", "*.ign\n")
    git(d, "add", "-A")
    git(d, "commit", "-qm", "base")
    w(d + "/.git/info/exclude", ".delix/\n", "a")
    w(d + "/.delix/card", "docs/delix/tasks/T001-x.md\n")
    if approve:
        trust(d)
    return d


def runs(d):
    try:
        with open(d + "/.delix/runs") as f:
            return len(f.readlines())
    except OSError:
        return 0


def full():  # no file can grow: every write fails, as on a full disk
    resource.setrlimit(resource.RLIMIT_FSIZE, (0, resource.getrlimit(resource.RLIMIT_FSIZE)[1]))


def stop(label, d, active, code, ran, has=None, prep=None):
    n = runs(d)
    r = subprocess.run([sys.executable, RUN, S, REC], input=json.dumps({"cwd": d, "stop_hook_active": active}),
                       capture_output=True, text=True, env=ENV, cwd=d, preexec_fn=prep)
    got = (r.returncode, runs(d) - n)
    ok = got == (code, ran) and "Traceback" not in r.stderr and (has is None or has in r.stderr)
    report(ok, label, "expected exit %d and %d run(s)%s, got %s: %s" % (code, ran, " and " + has if has else "", got, r.stderr[-300:]))


w(RUN, "import os, runpy, sys\nscripts, record = sys.argv[1:3]\nsys.path.insert(0, scripts)\nimport common\n"
       "common.trust_file = lambda: record\nscript = os.path.join(scripts, 'stop_gate.py')\nsys.argv = [script]\n"
       "runpy.run_path(script, run_name='__main__')\n")
LAST = "This is red run 3 of this turn: write BLOCKED"

d = repo("a")
stop("1 a new turn runs the tests", d, False, 0, 1)
stop("2 continued, the tree of the last green run: no run", d, True, 0, 0)
w(d + "/broken", "x\n")
git(d, "add", "broken")
git(d, "commit", "-qm", "break")
stop("3 continued after a commit that breaks a test: runs, blocks", d, True, 2, 1)
stop("4 the stop after our own block: runs again, blocks", d, True, 2, 1)
stop("5 the third red run asks for BLOCKED", d, True, 2, 1, LAST)
stop("6 the stop after three red runs passes without a run", d, True, 0, 0)
with open(d + "/.delix/test-result.txt", encoding="utf-8") as f:
    report("[exit 1]" in f.read(), "7 ... and the result file still shows the red run")
stop("8 a new turn counts from zero", d, False, 2, 1)
stop("9 ... the second red run does not ask for BLOCKED", d, True, 2, 1)
git(d, "rm", "-q", "broken")
stop("10 the fix is tested in the same turn", d, True, 0, 1)
stop("11 ... and then nothing changed", d, True, 0, 0)

d = repo("b")
w(d + "/a.txt", "b\n", "a")
stop("12 a modified file, new turn", d, False, 0, 1)
stop("13 the same modified file: no run", d, True, 0, 0)
w(d + "/a.txt", "c\n", "a")
stop("14 a further edit of it: runs", d, True, 0, 1)
w(d + "/new/n.txt", "n\n")
stop("15 a new untracked file: runs", d, True, 0, 1)
w(d + "/new/n.txt", "n\n", "a")
stop("16 an edit of the untracked file: runs", d, True, 0, 1)
w(d + "/x.ign", "x\n")
stop("17 an ignored file does not count", d, True, 0, 0)
os.remove(d + "/a.txt")
stop("18 a deleted file: runs", d, True, 0, 1)

d = repo("c", "echo run >> .delix/runs; echo x >> made.txt")
stop("19 a run that changes the tree passes", d, False, 0, 1)
stop("20 ... but is no green tree: runs again", d, True, 0, 1)

d = repo("d", "echo run >> .delix/runs; false")
w(d + "/.delix/report.md", "BLOCKED: x\n")
stop("21 a BLOCKED report: no run", d, False, 0, 0)
os.remove(d + "/.delix/report.md")
stop("22 ... then the report is gone in the same turn: runs", d, True, 2, 1)

d = repo("e", approve=False)
stop("23 not approved: blocks once, no run", d, False, 2, 0, "are not approved for this repository")
stop("24 not approved, continued: passes, no run", d, True, 0, 0)

d = repo("g", "echo run >> .delix/runs; false")
stop("25 approved and red", d, False, 2, 1)
w(d + "/docs/delix/delix.json", json.dumps({"test_command": "echo run >> .delix/runs; true"}))
stop("26 the command list changes in the turn: says once that it is not approved", d, True, 2, 0, "are not approved for this repository")
stop("27 ... and then passes", d, True, 0, 0)

d = repo("h")
blob = git(d, "hash-object", "-w", "a.txt").strip()
git(d, "update-index", "--add", "--cacheinfo", b"100644," + blob.encode() + b",n\xff.txt")
stop("28 a path that is not UTF-8: runs", d, False, 0, 1)
stop("29 ... and is no green tree: runs again", d, True, 0, 1)
d = repo("i", "echo run >> .delix/runs; printf '\\377\\n'; false")
w(d + "/.delix/report.md", "x\n")
with open(d + "/.delix/report.md", "ab") as f:
    f.write(b"\xff\n")
stop("30 a report and an output that are not UTF-8: runs, blocks", d, False, 2, 1)

for n, (ok, has) in enumerate(((True, "the card cannot close"), (False, "are not approved for this repository"))):
    d = repo("j%d" % n, "false", approve=ok)
    stop("%d a full disk, %s: still blocks" % (31 + n, "red" if ok else "not approved"), d, False, 2, 0, has, full)
    stop("   ... and the turn has an end", d, True, 0, 0)

RED0 = '{"red": 0, "green": null}'
for n, (name, text, prep) in enumerate((
        ("a symlink", "keep\n", lambda p, o: os.symlink(o, p)), ("a symlink to a count", RED0, lambda p, o: os.symlink(o, p)),
        ("a hardlink to a count", RED0, lambda p, o: os.link(o, p)), ("a pipe", "", lambda p, o: os.mkfifo(p)),
        ("read-only", "", lambda p, o: (w(p, RED0), os.chmod(p, 0o400))), ("not JSON", "", lambda p, o: w(p, "{")),
        ("a wrong type", "", lambda p, o: w(p, '{"red": "1", "green": null}')), ("missing", "", lambda p, o: None))):
    d = repo("f%d" % n, "echo run >> .delix/runs; false")
    other = os.path.join(T, "other%d" % n)
    w(other, text)
    prep(d + "/.delix/stop-gate.json", other)
    if name == "read-only" and os.geteuid() == 0:
        continue  # root writes it
    stop("%d the count is %s, continued: passes, no endless turn" % (33 + n, name), d, True, 0, 0)
    stop("   ... and a new turn still runs", d, False, 2, 1)
    with open(other) as f:
        report(f.read() == text, "   ... and the other file is unchanged")
# The commands share one time budget that ends before the hook's own limit. The copy of the scripts has 540 s cut to 4 s;
# the gate must answer by itself well before HOOK, which stands for the limit in hooks.json.
with open(os.path.join(S, "..", "hooks", "hooks.json"), encoding="utf-8") as f:
    limit = json.load(f)["hooks"]["Stop"][0]["hooks"][0]["timeout"]
with open(os.path.join(S, "stop_gate.py"), encoding="utf-8") as f:
    source = f.read()
report(source.count("540") == 1 and limit >= 540 + 30, "41 one budget of 540 s, 30 s or more below the hook limit", str(limit))
FAST, HOOK = os.path.join(T, "fast"), 20
shutil.copytree(S, FAST, ignore=shutil.ignore_patterns("__pycache__"))
w(FAST + "/stop_gate.py", source.replace("540", "4"))


def budget(name, commands):
    """(exit code or None when the hook limit cut the gate, seconds, test-result.txt, stop-gate.json, stderr)"""
    d = repo(name, commands[0], approve=False)
    w(d + "/docs/delix/delix.json", json.dumps({"test_command": commands[0], "extra_checks": commands[1:]}))
    trust(d)
    start = time.monotonic()
    try:
        r = subprocess.run([sys.executable, RUN, FAST, REC], input=json.dumps({"cwd": d}), capture_output=True,
                           text=True, env=ENV, cwd=d, timeout=HOOK)
        code, err = r.returncode, r.stderr
    except subprocess.TimeoutExpired:
        code, err = None, ""
    seconds = time.monotonic() - start
    with open(d + "/.delix/test-result.txt", encoding="utf-8") as f:
        result = f.read()
    with open(d + "/.delix/stop-gate.json", encoding="utf-8") as f:
        return code, seconds, result, json.load(f), err, runs(d)


def check(label, ok, got):
    report(ok, label, repr(got))


got = budget("k0", ["sleep 2", "sleep 4; echo late", "echo run >> .delix/runs"])
code, seconds, result, state, err, ran = got
check("42 commands that are each under the budget, together over it: blocks", code == 2 and seconds < HOOK, got)
check("43 ... the second one is cut and counts as red", "\nlate\n" not in result and "`sleep 4; echo late`" in err, got)
check("44 ... the third one does not run and counts as red", ran == 0 and "`echo run >> .delix/runs`" in err, got)
check("45 ... the result file has a block for each command",
      result.count("[exit 0]\n\n") == 1 and result.count("\n[timeout]\n\n") == 2, got)
check("46 ... the red run is counted", state == {"red": 1, "green": None}, got)

got = budget("k1", ["sleep 1", "true"])
check("47 commands that end within the budget pass", got[0] == 0 and got[3]["red"] == 0 and got[3]["green"], got)

got = budget("k2", ["sleep 60 & wait"])
check("48 a process that a cut command leaves behind does not hold the gate", got[0] == 2 and got[1] < HOOK, got)
print("ALL PASSED" if not fail else "FAILED")
sys.exit(fail)
PY
