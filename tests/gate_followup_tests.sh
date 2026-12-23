#!/usr/bin/env bash
# T095: the secret scan before a commit reads the index as a commit that no ref names, with the options of the scan
# before a push; an alias or help.autocorrect is read in every directory the command names; the push check lists every
# replace ref; lead.py keeps and prints only visible title characters; the next-card rule waits for `accepted`.
# A stub gitleaks checks the hook's side everywhere (CI has no gitleaks); the real one runs when it is on PATH. Words
# and the fake token are assembled at run time. The file stays ASCII.
# Run: bash tests/gate_followup_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
python3 - "$ROOT" <<'PY'
import json
import os
import random
import shutil
import string
import subprocess
import sys
import tempfile

ROOT = sys.argv[1]
S = ROOT + "/plugins/delixcrew/scripts"
T = os.path.realpath(tempfile.mkdtemp())
G, PU, CO = "gi" + "t", "pu" + "sh", "com" + "mit"
ENV = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "GITLEAKS_"))}
REAL = shutil.which("gitleaks")
STUB, NONE = T + "/stub", T + "/none"
fail = 0


def report(ok, label, detail=""):
    global fail
    fail = fail if ok else 1
    print(("\u2714 " if ok else "\u2718 ") + label + ("" if ok else ": " + str(detail)[:400]))


def w(path, text, mode="w"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, mode, encoding="utf-8") as f:
        f.write(text)


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return None


def git(d, *a, ok=True):
    r = subprocess.run([G, "-c", "user.name=t", "-c", "user.email=t@t", "-c", CO + ".gpgsign=false", "-c",
                        "core.hooksPath=/dev/null", "-C", d, *a], capture_output=True, text=True, env=ENV)
    assert r.returncode == 0 or not ok, (a, r.stderr)
    return r.stdout.strip()


def repo(name, base=True):
    d = os.path.join(T, name)
    os.makedirs(d)
    git(d, "init", "-q")
    git(d, "symbolic-ref", "HEAD", "refs/heads/claude/t1")
    w(d + "/docs/delix/delix.json", '{"default_branch": "main"}')
    w(d + "/a.txt", "a\n")
    if base:
        git(d, "add", "-A")
        git(d, CO, "-qm", "base")
        git(d, "update-ref", "refs/remotes/origin/main", "HEAD")
        w(d + "/b.txt", "b\n")
        git(d, "add", "-A")
        git(d, CO, "-qm", "b")
    w(d + "/.git/info/exclude", ".delix/\n", "a")
    w(d + "/.delix/card", "docs/delix/tasks/T095-x.md\n")
    return d


def hook(cwd, cmd, path, env=None):
    r = subprocess.run([sys.executable, S + "/bash_gate.py"], input=json.dumps(
        {"tool_name": "Bash", "tool_input": {"command": cmd}, "cwd": cwd}), capture_output=True, text=True, cwd=cwd,
        env=dict(ENV, PATH=path, **(env or {})))
    if r.returncode or "Traceback" in r.stderr:
        return "exit %d %s" % (r.returncode, r.stderr[-300:])
    return json.loads(r.stdout)["hookSpecificOutput"]["permissionDecisionReason"] if r.stdout.strip() else "allow"


def allow(label, *a, **k):
    v = hook(*a, **k)
    report(v == "allow", label, v)


def deny(label, text, *a, **k):
    v = hook(*a, **k)
    report(text in v, label, "expected a deny with '%s', got: %s" % (text, v))


for d in (STUB, NONE):
    os.makedirs(d)
    os.symlink(shutil.which(G), d + "/" + G)
w(STUB + "/gitleaks", "#!/bin/sh\nfor a in \"$@\"; do printf '%s\\n' \"$a\"; done > \"" + T + "/args\"\n"
  "printf '%s %s %s\\n' \"${GIT_DIR-unset}\" \"${GIT_NO_REPLACE_OBJECTS-unset}\" \"${GITLEAKS_CONFIG-unset}\" > \"" + T + "/env\"\n"
  "[ -n \"${GL_ERR:-}\" ] && echo \"$GL_ERR\" >&2\nexit \"${GL_RC:-0}\"\n")
os.chmod(STUB + "/gitleaks", 0o755)
STUB, NONE = STUB + ":/usr/bin:/bin", NONE + ":/usr/bin:/bin"
C1 = G + " " + CO + " -m x"
SEND = G + " " + PU + " origin HEAD"
PD = "an implementer session " + PU + "es only its own card branch"
SECRET = "gitleaks found a secret in the staged changes; " + CO + " blocked. To see where: gitleaks " + G + " -v --redact --log-opts '"
OPTS = ("--no-color --no-ext-diff --no-textconv --text --no-show-signature --format=medium --date=default "
        "--src-prefix=a/ --dst-prefix=b/ --submodule=short ")

print("== A: the scan before a " + CO + " (stub)")
d = repo("a")
w(d + "/a.txt", "more\n", "a")
git(d, "add", "a.txt")
before = git(d, "for-each-ref"), git(d, "status", "--porcelain"), git(d, "rev-parse", "HEAD")
allow("A1 a clean index", d, C1, STUB, env={"GIT_DIR": "/nonexistent", "GITLEAKS_CONFIG": "/nonexistent"})
args = (read(T + "/args") or "").splitlines()
opts = args[args.index("--log-opts") + 1] if "--log-opts" in args else ""
old, _, new = opts[len(OPTS):].partition("..")
report(args[:1] == [G] and args[-1:] == [d] and opts.startswith(OPTS) and old == before[2], "A2 ... HEAD to a new " + CO + ", with the options of the scan before a " + PU, args)
report(git(d, "rev-parse", (new or "HEAD") + "^{tree}", ok=False) == git(d, "write-tree"), "A3 ... whose tree is the index", new)
report(before == (git(d, "for-each-ref"), git(d, "status", "--porcelain"), git(d, "rev-parse", "HEAD")), "A4 ... no ref moves, the status is the same")
report(read(T + "/env") == "unset 1 unset\n", "A5 ... and the hook's git environment stays out", read(T + "/env"))
deny("A6 a line on stderr with exit 0", "gitleaks failed (code 0); " + CO + " blocked. Output: ERR x", d, C1, STUB, env={"GL_ERR": "ERR x"})
deny("A7 exit 1", "gitleaks failed (code 1); " + CO + " blocked", d, C1, STUB, env={"GL_RC": "1"})
deny("A8 exit 2", SECRET, d, C1, STUB, env={"GL_RC": "2"})
d = repo("first", base=False)
git(d, "add", "-A")
allow("A9 the first " + CO, d, C1, STUB)
report("--root " in (read(T + "/args") or ""), "A10 ... is read as a root " + CO, read(T + "/args"))
d = repo("conflict")
for side in ("x", "y"):
    git(d, "checkout", "-q", "-B", side, "claude/t1")
    w(d + "/a.txt", side + "\n")
    git(d, CO, "-qam", side)
git(d, "merge", "x", ok=False)
deny("A11 an index with a conflict", "the index holds an unresolved conflict; " + CO + " blocked. Run " + G + " add on the resolved files", d, C1, STUB)
allow("A12 no gitleaks", d, C1, NONE)
report("gitleaks missing: " + CO + " passed without secret scan\n" in (read(d + "/.delix/warnings.log") or ""), "A13 ... leaves the warning line")


d = repo("tree")
for p in ("d/x/y/z.txt", "d/x.txt", "d-x/a", "d.x", "d0"):
    w(d + "/" + p, p)
os.symlink("a.txt", d + "/link")
os.chmod(d + "/d.x", 0o755)
git(d, "add", "-A")
blob = git(d, "hash-object", "a.txt")
git(d, "update-index", "--add", "--cacheinfo", "160000," + git(d, "rev-parse", "HEAD") + ",d/sub")
git(d, "update-index", "--add", "--cacheinfo", b"100644," + blob.encode() + b",d/n\xff.txt")
w(d + "/.git/index.lock", "")
allow("A14 nested directories, a link, a submodule, a name that is not UTF-8, a locked index", d, C1, STUB)
os.remove(d + "/.git/index.lock")
new = ((read(T + "/args") or "").split("..") + [""])[1].split()
report(bool(new) and git(d, "rev-parse", new[0] + "^{tree}", ok=False) == git(d, "write-tree"), "A15 ... give the tree " + G + " writes", new)
w(d + "/later.txt", "x\n")
git(d, "add", "-N", "later.txt")
allow("A16 a file added with -N", d, C1, STUB)
d = repo("sparse")
for p in ("in/a", "out/b/c"):
    w(d + "/" + p, p)
git(d, "add", "-A")
git(d, CO, "-qm", "s")
git(d, "sparse-checkout", "set", "--cone", "--sparse-index", "docs", "in")
w(d + "/in/a", "new")
git(d, "add", "in/a")
allow("A17 a sparse index", d, C1, STUB)
new = ((read(T + "/args") or "").split("..") + [""])[1].split()
report(bool(new) and git(d, "rev-parse", new[0] + "^{tree}", ok=False) == git(d, "write-tree"), "A18 ... gives the tree " + G + " writes", new)
d = repo("empty")
git(d, "rm", "-rq", "--cached", ".")
allow("A19 an index with no file", d, C1, STUB)


def programs(name, path):  # configured programs and hooks that leave a mark when they run
    d = repo(name)
    for n, body in (("tc", 'cat "$1"'), ("fm", "exit 1"), ("pi", "exit 0"), ("ci", "exit 0")):
        w(d + "/.delix/" + n, "#!/bin/sh\necho x >> '%s/.delix/%s.ran'\n%s\n" % (d, n, body))
        os.chmod(d + "/.delix/" + n, 0o755)
    w(d + "/.gitattributes", "*.txt diff=zz\n")
    w(d + "/a.txt", "more\n", "a")
    git(d, "add", "-A")
    git(d, "config", "diff.zz.textconv", d + "/.delix/tc")
    git(d, "config", "core.fsmonitor", d + "/.delix/fm")
    os.makedirs(d + "/.git/hooks", exist_ok=True)
    shutil.copy(d + "/.delix/pi", d + "/.git/hooks/post-index-change")
    git(d, "config", "hook.zz.event", "post-index-change")
    git(d, "config", "hook.zz.command", d + "/.delix/ci")
    allow(name + " configured programs: the " + CO + " passes", d, C1, path)
    ran = [n for n in ("tc", "fm", "pi", "ci") if os.path.exists(d + "/.delix/" + n + ".ran")]
    report(not ran, "    ... and none of them ran", ran)


programs("A20", STUB)

if REAL:
    print("== R: the real gitleaks")
    RP = NONE + ":" + os.path.dirname(REAL)
    rnd = random.Random(95)
    LINE = "k = " + "gh" + "p_" + "".join(rnd.choice(string.ascii_letters + string.digits) for _ in range(36))
    programs("R1", RP)

    def staged(name, line=LINE, at="a.txt", files=(), conf=()):
        d = repo(name)
        w(d + "/" + at, line + "\n", "a")
        for p, text in files:
            w(d + "/" + p, text)
        git(d, "add", "-A")
        for k, v in conf:
            git(d, "config", k, v)
        return d

    deny("R2 a token", SECRET, staged("r2"), C1, RP)
    deny("R3 a path marked -diff", SECRET, staged("r3", files=[(".gitattributes", "*.txt -diff\n")]), C1, RP)
    deny("R4 a text conversion that cannot start", SECRET, staged("r4", files=[(".gitattributes", "*.txt diff=zz\n")], conf=[("diff.zz.textconv", "/nonexistent/x")]), C1, RP)
    deny("R5 a file with a zero byte", SECRET, staged("r5", line="\0" + LINE), C1, RP)
    deny("R6 a setting that makes " + G + "'s diff fail", "gitleaks failed (code 0); " + CO + " blocked", staged("r6", line="x", conf=[("diff.algorithm", "bogus")]), C1, RP)
    allow("R7 a clean change", staged("r7", line="x"), C1, RP)
    allow("R8 nothing staged", repo("r8"), C1, RP)
    allow("R9 an inline allow comment", staged("r9", line=LINE + " # gitleaks:allow"), C1, RP)
    allow("R10 a .gitleaksignore entry", staged("r10", files=[(".gitleaksignore", "a.txt:github-pat:2\n")]), C1, RP)
    allow("R11 a path the project's configuration allows", staged("r11", at="fix/x.txt", files=[(".gitleaks.toml", "[extend]\nuseDefault = true\n[[allowlists]]\npaths = ['''fix/.*''']\n")]), C1, RP)
    d = staged("r12")
    git(d, CO, "-qm", "s")
    w(d + "/a.txt", "a\n")
    git(d, "add", "-A")
    allow("R12 a " + CO + " that removes a token", d, C1, RP)
    d = repo("r13", base=False)
    w(d + "/a.txt", LINE + "\n")
    git(d, "add", "-A")
    git(d, "config", "log.showRoot", "false")
    deny("R13 a token in the first " + CO, SECRET, d, C1, RP)
else:
    print("- R real gitleaks: skipped, not on PATH")

print("== B: an alias or help.autocorrect of a repository the command names")
d = repo("b")
for n in ("in", "safe", "auto", "web/low"):
    os.makedirs(d + "/" + n)
    git(d + "/" + n, "init", "-q")
git(d + "/web/low", "config", "alias.zz", PU + " origin main")
git(d, "init", "-q", "--separate-git-dir", T + "/gf.store", "gf")
git(d + "/gf", "config", "alias.zz", PU + " origin main")
shutil.copy(d + "/gf/.git", d + "/gf.link")
for n in ("n/n", "a b/low"):
    os.makedirs(d + "/" + n)
    git(d + "/" + n, "init", "-q")
    git(d + "/" + n, "config", "alias.zz", PU + " origin main")
os.makedirs(T + "/far/away")
os.symlink(T + "/far/away", d + "/in/link")
git(d + "/in", "config", "alias.zz", PU + " origin main")
git(d + "/safe", "config", "alias.yy", "status")
git(d + "/auto", "config", "help.autocorrect", "1")
for n, c in enumerate(("cd in && %s zz", "cd in; %s zz", "(cd in; %s zz)", "pushd in && %s zz", "%s -C in zz", "%s --git-dir in/.git zz", "%s --git-dir=in/.git zz", "cd docs && cd ../in && %s zz", "%s -C docs -C ../in zz", "sh -c 'cd in && %s zz'",
                       "cd -P in && %s zz", "cd -- in && %s zz", "pushd -q in && %s zz", "chdir in && %s zz", "%s --git-dir=gf/.git zz",
                       "cd in/link/.. && %s zz", "cd n && cd n && %s zz", "cd 'a b' && cd low && %s zz")):
    deny("B%d %s" % (n + 1, c % "g"), PD, d, c % G, STUB)
deny("B19 a name that help.autocorrect changes", PD, d, G + " -C auto psuh origin main", STUB)
allow("B20 an alias that sends nothing", d, "cd safe && " + G + " yy", STUB)
allow("B21 a git command in the other repository", d, G + " -C in status", STUB)
allow("B22 a directory that does not exist", d, G + " -C nowhere status", STUB)
allow("B23 -C before a file: " + G + " diff finds copies", d, G + " diff -C a.txt", STUB)
deny("B24 a git dir named through a file", PD, d, G + " --git-dir=gf.link zz", STUB)
e = repo("b2")
git(e, "config", "alias.zz", PU + " origin main")
git(e, "config", "help.autocorrect", "1")
os.makedirs(e + "/in")
git(e + "/in", "init", "-q")
deny("B25 the root's alias from a repository inside", PD, e + "/in", "cd .. && " + G + " zz", STUB)
deny("B26 the root's help.autocorrect from there", PD, e + "/in", "cd .. && " + G + " psuh origin main", STUB)
deny("B27 a directory below the shell's, not the root's", PD, d + "/web", "cd low && " + G + " zz", STUB)
for n in range(17):
    os.makedirs(d + "/d%d" % n)
deny("B28 more than 16 directories", "names more than 16 directories", d, "; ".join("cd %s/d%d" % (d, n) for n in range(17)) + "; " + G + " status", STUB)
allow("B29 ten directories", d, "; ".join("cd %s/d%d" % (d, n) for n in range(10)) + "; " + G + " status", STUB)
for n, t in enumerate(("~\ud800", "~a\0b")):  # a home name no system can look up: a message, no traceback
    deny("B%d a home name that cannot be read" % (30 + n), PD, d, G + " status; cd " + t, STUB)

print("== C: replace refs")
RD = ("delixcrew: the repository holds a replace ref, which changes the history the " + PU + " reads; every worktree "
      "shares it, so the user removes it or " + PU + "es this branch from their own terminal")
HEX = "0123456789abcdef0123456789abcdef01234567"
allow("C1 none", repo("c1"), SEND, STUB)
d = repo("c2")
git(d, "symbolic-ref", "refs/replace/" + HEX, "refs/heads/none")
deny("C2 one that dangles", RD, d, SEND, STUB)
d = repo("c3")
w(d + "/.git/refs/replace/abc", "junk\n")
deny("C3 one that cannot be read", RD, d, SEND, STUB)

print("== D: lead.py titles")
d = os.path.join(T, "d")
os.makedirs(d)
git(d, "init", "-q")
STATE = d + "/docs/delix/STATE.json"


def lead(*a):
    r = subprocess.run([sys.executable, S + "/lead.py", *a], cwd=d, capture_output=True, env=ENV)
    return r.returncode, r.stdout + r.stderr


HIDDEN = {"U+202E": "\u202e", "U+2066": "\u2066", "U+200B": "\u200b", "U+FEFF": "\ufeff", "U+E000": "\ue000", "a lone surrogate": "\udcff"}
for n, (name, ch) in enumerate(HIDDEN.items()):
    w(STATE, '{"cards": {}}')
    rc, _ = lead("check", "--session", "local_a", "--title", os.fsencode("z" + ch + "y") if ch == "\udcff" else "z" + ch + "y")
    report(rc == 0 and json.loads(read(STATE))["lead"]["title"] == "zy", "D%d %s is not stored" % (n + 1, name), (rc, read(STATE)))
KEEP = "delix | Lead \u2022 \u0131\u011f\u00fc\u015f\u00f6\u00e7 \U0001f680 a\u0301"
w(STATE, '{"cards": {}}')
lead("check", "--session", "local_a", "--title", KEEP)
report(json.loads(read(STATE))["lead"]["title"] == KEEP, "D7 letters, marks, symbols and spaces stay", read(STATE))
w(STATE, json.dumps({"lead": {"session": "local_a", "title": "z\u202ey\u200b", "since": "2026-12-16T00:00:00Z"}, "cards": {}}))
rc, out = lead("check", "--session", "local_b", "--title", "b")
report(rc == 3 and b"is the lead: zy (local_a)" in out, "D8 an older record prints clean in check", out)
rc, out = lead("takeover", "--session", "local_b", "--title", "b")
report(rc == 0 and b"previous lead: zy (local_a)" in out, "D9 ... and in takeover", out)

print("== E: skill texts")


def has(path, text):
    report(" ".join(text.split()) in " ".join(read(ROOT + "/" + path).split()), "%s: %s" % (path, text[:70]), "missing")


has("plugins/delixcrew/skills/review/SKILL.md", "after every gate-2 STATE write that sets `accepted`, whatever the archive result, apply the next-card rule")
has("plugins/delixcrew/skills/review/SKILL.md", "`escalated` opens no card")
has("plugins/delixcrew/skills/dispatch/SKILL.md", "After every gate-2 STATE write that sets `accepted` (`/delixcrew:review` \u00a74; never after `escalated`), whatever the archive result")
has("plugins/delixcrew/skills/start/SKILL.md", "run `gitleaks protect --staged --redact -v` and `git diff --staged --numstat`, commit what is staged")
has("plugins/delixcrew/skills/start/SKILL.md", "unstage the shown files. An `ERR` line or numstat `-` means failure.")
print("ALL PASSED" if not fail else "FAILED")
sys.exit(fail)
PY
