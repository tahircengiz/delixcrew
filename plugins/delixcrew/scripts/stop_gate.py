#!/usr/bin/env python3
"""Stop: in an implementer worktree (common.find_card) the turn cannot end until the test command passes at its root.
The commands run only when the user approved this repo + command list (trust.py allow, REQ-1); otherwise nothing runs,
the gate exits 2 once and says why. Output goes to .delix/test-result.txt (never through a symlink).
stop_hook_active (a Stop hook, this one or another, continued the turn) does not skip the run (0.9.1): the gate skips it
only when the work tree is the one of the last green run, or after MAX_RED red runs in the turn; .delix/stop-gate.json
keeps both. Without that count a red turn would have no end. The commands share one time budget (DEADLINE); a command
that is cut or not reached counts as red."""
import hashlib
import json
import os
import shlex
import subprocess
import sys
import time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import CardUnknown, commands_hash, find_card, git, is_trusted, read_input, stop_commands  # noqa: E402

# All commands together end by here: hooks.json cuts the hook at 600 s, and a gate that is cut gives no answer.
DEADLINE = time.monotonic() + 540
MAX_RED = 3  # red runs in one turn; after them the gate asks for BLOCKED and the next stop passes


def open_result(path):
    """K213, K218: a file in .delix opened without following a symlink and never truncated through a hardlink; None
    (one stderr line) when that fails."""
    try:
        fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_NOFOLLOW | os.O_NONBLOCK, 0o644)  # no wait on a pipe
        try:
            if os.fstat(fd).st_nlink != 1:  # a hardlink to a file outside the repo: do not truncate it
                raise OSError("hardlink")
            os.ftruncate(fd, 0)
        except OSError:
            os.close(fd)
            raise
    except OSError:
        sys.stderr.write(f"delixcrew Stop gate: .delix/{os.path.basename(path)} is a symlink, a hardlink or cannot be "
                         "opened; the output is not written there\n")
        return None
    return os.fdopen(fd, "w", encoding="utf-8", errors="replace")  # a command can hold a lone surrogate


def tree_id(root):
    """The work tree as a string: HEAD, git status and the size and mtime of every path it lists (ignored files and
    files of a repository inside do not count). None when git fails or names a path that is not UTF-8; it never equals
    a green run."""
    try:
        head = git(root, "rev-parse", "HEAD")
        st = git(root, "--no-optional-locks", "status", "--porcelain", "-z", "--no-renames", "--untracked-files=all")
    except UnicodeDecodeError:
        return None
    if head is None or st is None or head.returncode or st.returncode:
        return None
    h = hashlib.sha256((head.stdout + st.stdout).encode("utf-8", "surrogateescape"))
    for path in (item[3:] for item in st.stdout.split("\0") if item[3:]):
        try:
            i = os.lstat(os.path.join(root, path))
            h.update(f"{path} {i.st_size} {i.st_mtime_ns}\0".encode("utf-8", "surrogateescape"))
        except (OSError, ValueError):
            pass  # a deleted path: its status line is in the hash
    return h.hexdigest()


def load_state(path):
    """(red runs in this turn, tree_id of the last green run). Without a count that can be read and written again a red
    turn would have no end, so then the runs count as used up: (MAX_RED, None)."""
    try:
        fd = os.open(path, os.O_RDWR | os.O_NOFOLLOW | os.O_NONBLOCK)
        with os.fdopen(fd, encoding="utf-8") as f:
            if os.fstat(fd).st_nlink != 1:
                return MAX_RED, None
            d = json.load(f)
        red, green = d["red"], d["green"]
        if type(red) is int and red >= 0 and (green is None or isinstance(green, str)):
            return red, green
    except (OSError, ValueError, KeyError, TypeError, RecursionError):
        pass
    return MAX_RED, None


def put(f, text, last=False):
    """Write to a file of open_result; a write that fails (a full disk) does not end the hook before its answer."""
    try:
        if f:
            f.write(text)
            if last:
                f.close()
    except OSError:
        pass


def save_state(path, red, green):  # an empty or cut file: load_state takes the runs as used up
    put(open_result(path), json.dumps({"red": red, "green": green}), last=True)


def reported(root):
    """The implementer is asking a question or is stuck (.delix/report.md): let it stop."""
    report = os.path.join(root, ".delix", "report.md")
    if not os.path.isfile(report):
        return False
    with open(report, encoding="utf-8", errors="replace") as f:
        head = f.read(600)
    return "NEEDS_CONTEXT" in head or "BLOCKED" in head


def git_silent(root):
    """git did not answer whether root holds a local card or which repository it is: block and run nothing, at most
    MAX_RED times in a turn."""
    if reported(root):
        sys.exit(0)
    state = os.path.join(root, ".delix", "stop-gate.json")
    red = load_state(state)[0] if active else 0
    if red >= MAX_RED:
        sys.exit(0)
    save_state(state, red + 1, None)
    out = open_result(os.path.join(root, ".delix", "test-result.txt"))
    for c in stop_commands(root):
        put(out, f"$ {c}\nnot run: git did not answer in time\n[timeout]\n\n")
    put(out, "", last=True)
    sys.stderr.write(f"delixcrew Stop gate: git did not answer in time in {root}, so no command was run and the turn "
                     f"cannot close. Stop again to retry; after {MAX_RED} such stops the next one passes. If this stays, "
                     "name this cause in your final message.\n")
    sys.exit(2)


g = read_input()
active = bool(g.get("stop_hook_active"))
try:
    cwd, card = find_card(g.get("cwd") or os.getcwd())  # cwd is the card worktree's root (T093)
except CardUnknown as e:
    git_silent(e.args[0])
if not card:
    sys.exit(0)
state = os.path.join(cwd, ".delix", "stop-gate.json")
red, green = load_state(state)
if not active:  # a new turn
    red = 0
    save_state(state, red, green)
if reported(cwd):
    sys.exit(0)

commands = stop_commands(cwd)  # read once: the hashed list is the list that runs
try:
    trusted = is_trusted(cwd, commands, CardUnknown(cwd))  # REQ-2 (K201)
except CardUnknown:
    git_silent(cwd)
if active and (red >= MAX_RED or (trusted and green is not None and green == tree_id(cwd))):
    sys.exit(0)  # enough red runs, or not approved and said so below; nothing changed since the last green run
out = open_result(os.path.join(cwd, ".delix", "test-result.txt"))
if not trusted:
    save_state(state, MAX_RED, green)  # said once in this turn: the next stop passes
    h12 = commands_hash(commands)[:12]
    put(out, f"[not run: commands not approved, hash {h12}]\n", last=True)
    trust_py = os.path.join(os.path.dirname(os.path.abspath(__file__)), "trust.py")
    sys.stderr.write(f"delixcrew Stop gate: the commands in docs/delix/delix.json are not approved for this repository "
                     f"(hash {h12}); none was run.\n"
                     f"The user runs, in their own terminal: cd {shlex.quote(cwd)} && python3 {shlex.quote(trust_py)} allow\n"
                     "write BLOCKED in .delix/report.md naming this command, then stop\n")
    sys.exit(2)
failed, before = [], tree_id(cwd)
for c in commands:
    left = DEADLINE - time.monotonic()
    if left <= 0:
        put(out, f"$ {c}\nnot run: the commands before it used up the time of the gate\n[timeout]\n\n")
        failed.append((c, "timeout, not run", []))
        continue
    try:
        r = subprocess.run(c, shell=True, cwd=cwd, capture_output=True, text=True, errors="replace", timeout=left)
        output = (r.stdout + r.stderr)
        put(out, f"$ {c}\n{output}\n[exit {r.returncode}]\n\n")
        if r.returncode != 0:
            failed.append((c, r.returncode, output.strip().splitlines()[-12:]))
    except subprocess.TimeoutExpired:
        put(out, f"$ {c}\n[timeout]\n\n")
        failed.append((c, "timeout", []))
put(out, "", last=True)
red = red + 1 if failed else red
save_state(state, red, before if not failed and before == tree_id(cwd) else None)  # a tree that changed is not green

if failed:
    lines = ["delix Stop gate: the card cannot close, these commands failed:"]
    for c, code, tail in failed:
        lines.append(f"- `{c}` → exit {code}")
        lines += ["    " + s for s in tail]
    lines.append("Fix the code without changing the tests; if a test is wrong, write NEEDS_CONTEXT in .delix/report.md "
                 "and stop. Full output: .delix/test-result.txt")
    if red >= MAX_RED:
        lines.append(f"This is red run {red} of this turn: write BLOCKED in .delix/report.md, name the failing "
                     "command, then stop. The next stop passes without a run.")
    sys.stderr.write("\n".join(lines) + "\n")
    sys.exit(2)
sys.exit(0)
