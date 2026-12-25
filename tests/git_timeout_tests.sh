#!/usr/bin/env bash
# When git does not answer in time, the three hooks do not take a card worktree for one without a card: the write and the
# Bash gate deny, the Stop gate blocks, and each says that git was too slow. A session without a card and a folder that is
# no git repository are not affected. A stub git on PATH sleeps on the calls a test names; where git is slow the time
# limits are cut to a fifth. The file stays ASCII.
# Run: bash tests/git_timeout_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
python3 - "$ROOT/plugins/delixcrew/scripts" <<'PY'
import json
import os
import shutil
import subprocess
import sys
import tempfile

S = sys.argv[1]
sys.path.insert(0, S)
import common  # noqa: E402

T = os.path.realpath(tempfile.mkdtemp())
REC, RUN, LOG = os.path.join(T, "record", "trust.json"), os.path.join(T, "run.py"), os.path.join(T, "calls")
ENV = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "DELIXCREW_"))}
SLOW = "git did not answer in time"
fail = 0


def report(ok, label, detail=""):
    global fail
    fail = fail if ok else 1
    print(("\u2714 " if ok else "\u2718 ") + label + ("" if ok else ": " + detail))


def w(path, text, mode="w"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, mode, encoding="utf-8") as f:
        f.write(text)


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""


def git(d, *a):
    r = subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", "-c", "commit.gpgsign=false", "-c",
                        "core.hooksPath=/dev/null", "-C", d, *a], capture_output=True, text=True, env=ENV)
    assert r.returncode == 0, (a, r.stderr)


def repo(name, card=True):
    d = os.path.join(T, name)
    os.makedirs(d)
    git(d, "init", "-q")
    git(d, "symbolic-ref", "HEAD", "refs/heads/claude/t1")
    w(d + "/docs/delix/delix.json", json.dumps({"protected_paths": ["infra/**"], "test_command": "echo run >> .delix/runs"}))
    w(d + "/infra/a.txt", "a\n")
    git(d, "add", "-A")
    git(d, "commit", "-qm", "base")
    w(d + "/.git/info/exclude", ".delix/\n", "a")
    if card:
        w(d + "/.delix/card", "docs/delix/tasks/T001-x.md\n")
    return d


w(RUN, "import os, runpy, sys\nscripts, record, script = sys.argv[1:4]\nsys.path.insert(0, scripts)\nimport common\n"
       "common.trust_file = lambda: record\n"
       "if hasattr(common, 'git_budget'):\n"
       "    whole, cut = common.git_budget, int(os.environ['STUB_CUT'])\n    common.GIT_SECONDS /= cut\n"
       "    common.git_budget = lambda s: whole(s and s / cut)\n"
       "script = os.path.join(scripts, script)\nsys.argv = [script]\nrunpy.run_path(script, run_name='__main__')\n")
w(T + "/bin/git", "#!/bin/sh\necho \"$*\" >> '%s'\ncase \"$*\" in *\"$STUB_HANG\"*) exec sleep 30;; esac\n"
                  "sleep \"$STUB_EACH\"\nexec '%s' \"$@\"\n" % (LOG, shutil.which("git")))
os.chmod(T + "/bin/git", 0o755)


def hook(script, d, hang="no such call", each="0", **more):
    """(exit code, stdout, stderr); LOG then holds the git calls of the hook."""
    w(LOG, "")
    env = dict(ENV, PATH=T + "/bin:" + ENV["PATH"], STUB_HANG=hang, STUB_EACH=each,
               STUB_CUT="1" if (hang, each) == ("no such call", "0") else "5")
    r = subprocess.run([sys.executable, RUN, S, REC, script], input=json.dumps(dict(more, cwd=d)),
                       capture_output=True, text=True, env=env, cwd=d)
    return r.returncode, r.stdout, r.stderr


def edit(d, path="infra/a.txt", **k):
    return hook("write_gate.py", d, tool_name="Edit", tool_input={"file_path": path, "old_string": "a", "new_string": "b"}, **k)


def bash(d, command="echo x > infra/a.txt", **k):
    return hook("bash_gate.py", d, tool_name="Bash", tool_input={"command": command}, **k)


def stop(d, active=False, **k):
    return hook("stop_gate.py", d, stop_hook_active=active, **k)


def denied(got, text):
    return got[0] == 0 and '"deny"' in got[1] and text in got[1] and "is tracked" not in got[2] and "Traceback" not in got[2]


def silent(got):
    return got == (0, "", "")


d = repo("card")
os.makedirs(os.path.dirname(REC), mode=0o700)
w(REC, json.dumps({"version": 1, "entries": [{"git_common_dir": d + "/.git", "approved_at": "2026-12-25T00:00:00+00:00",
                                               "sha256": common.commands_hash(common.stop_commands(d))}]}))
os.chmod(REC, 0o600)
got = edit(d)
report(denied(got, "is a protected path"), "1 git answers: the write gate denies the protected path", repr(got))
for n, call in enumerate(("rev-parse --show-toplevel", "ls-files")):
    got = edit(d, hang=call)
    report(denied(got, SLOW), "%d git hangs on %s: the write gate denies and says why" % (2 + n, call), repr(got))
    got = bash(d, hang=call)
    report(denied(got, SLOW), "   ... and so does the Bash gate", repr(got))
os.makedirs(d + "/web")
got = edit(d + "/web", "../infra/a.txt", hang="ls-files")
report(denied(got, SLOW), "4 the same from a directory below the root", repr(got))
got = edit(d, hang="show-ref")  # the two calls before it have 1.4 s here
report(denied(got, "is a protected path"), "5 git hangs on the finished check: the card stays active", repr(got))
got = edit(d, each="0.8")  # each call is under its own limit; two of them are over the budget of the write hook
calls = read(LOG).count("\n")
report(denied(got, SLOW) and calls <= 2, "6 slow calls share one budget below the 10 s of the write hook", "%d calls, %r" % (calls, got))

RUNS = d + "/.delix/runs"
got = stop(d, hang="ls-files")
report(got[0] == 2 and SLOW in got[2] and "is tracked" not in got[2] and not read(RUNS), "7 the Stop gate blocks, runs nothing and says why", repr(got))
report(read(d + "/.delix/test-result.txt") == "$ echo run >> .delix/runs\nnot run: git did not answer in time\n[timeout]\n\n", "8 ... and the result file says so", repr(read(d + "/.delix/test-result.txt")))
got = stop(d, True)
report(got[0] == 0 and read(RUNS) == "run\n", "9 git answers again in the same turn: the tests run", repr(got))
codes = [stop(d, active, hang="ls-files")[0] for active in (False, True, True, True)]
report(codes == [2, 2, 2, 0], "10 git never answers: three blocks, then the turn has an end", repr(codes))

got = stop(d, hang="--git-common-dir")
report(got[0] == 2 and SLOW in got[2] and "approved" not in got[2], "11 git hangs on the approval check: the Stop gate blocks and says why", repr(got))
n = read(RUNS)
got = stop(d, True)
report(got[0] == 0 and read(RUNS) == n + "run\n", "12 ... and the next stop runs the tests", repr(got))
w(d + "/.delix/report.md", "BLOCKED: git is slow\n")
got = stop(d, hang="ls-files")
report(got[0] == 0, "13 a BLOCKED report lets the turn end when git is slow too", repr(got))
odd = repo("odd")
w(odd + "/docs/delix/delix.json", json.dumps({"test_command": "echo \ud800"}))
got = stop(odd, hang="ls-files")
report(got[0] == 2 and SLOW in got[2] and "Traceback" not in got[2], "14 a command that is not valid text does not end the gate early", repr(got))

for n, (name, plain) in enumerate((("a repository without a card", repo("plain", card=False)), ("a folder that is no repository", T + "/folder"))):
    os.makedirs(plain, exist_ok=True)
    got = [edit(plain, hang="-C"), bash(plain, hang="-C"), stop(plain, hang="-C")]
    report(all(map(silent, got)) and not read(LOG), "%d %s: all three stay silent and ask git nothing" % (15 + n, name), repr(got))
w(T + "/archive/.delix/card", "docs/delix/tasks/T001-x.md\n")
got = [edit(T + "/archive", hang="-C"), bash(T + "/archive", hang="-C"), stop(T + "/archive", hang="-C")]
report(all(g[:2] == (0, "") and "hooks stay inactive" in g[2] for g in got), "17 a card in a folder that is no repository: inactive as before", repr(got))
print("ALL PASSED" if not fail else "FAILED")
sys.exit(fail)
PY
