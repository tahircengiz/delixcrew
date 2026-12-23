#!/usr/bin/env python3
"""Card launcher (Spec J REQ-1 to REQ-5, section 4): one `claude -p` card session in a linked worktree, only for a
Tier 1-2 card and only while it holds <git-dir>/delix-run.lock. Stdlib only, Python 3.9.
    run_card.py <worktree> <card> <prompt-file> --max-budget-usd <usd> [--max-turns <n>] [--plugin-dir <dir>]
The child is `claude -p --permission-mode auto --max-turns <n> --max-budget-usd <usd> --output-format stream-json
--verbose [--plugin-dir <abs dir>] "<prompt>"`, with cwd = the worktree, stdin /dev/null, the caller's process group,
the lock fd and the caller's env minus every CLAUDE* variable except CLAUDE_CONFIG_DIR. Its stdout goes to
<git-dir>/delix-run.jsonl, emptied after the lock is taken. stdout: "log: <path>" and "pid: <n>" at once, then
"result: <subtype> cost_usd=<v> turns=<v> duration_ms=<v> session=<v>" or "result: missing".
Exit 0 the child returned 0 and wrote a result line; 2 invalid input or environment (arguments, card id, worktree,
prompt file, claude not on PATH, no fcntl, lock or log not openable); 3 the lock is held by another card session;
4 tier refused (not the integer 1 or 2, no card, STATE.json not readable); 5 the child failed or wrote no result
line. Every stderr line of this script starts with "run_card.py: "."""
import argparse
import io
import json
import os
import re
import shutil
import stat
import subprocess
import sys

PREFIX = "run_card.py: "
IMPORT_ERROR = None
try:
    import fcntl
except ImportError:
    fcntl = None
try:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from common import git  # noqa: E402
except Exception as e:  # any failure to load common.py exits 2, without a traceback
    git = None
    IMPORT_ERROR = str(e)

CARD = re.compile(r"T[0-9]{3,}")
USD = re.compile(r"[0-9]+(\.[0-9]+)?")
TURNS = re.compile(r"[1-9][0-9]*")
VALUE = re.compile(r"[A-Za-z0-9_.:+-]{1,100}")  # K710: any other summary value prints "?"
FIELDS = (("cost_usd", "total_cost_usd"), ("turns", "num_turns"), ("duration_ms", "duration_ms"),
          ("session", "session_id"))
TAIL = 4 * 1024 * 1024  # K723: the result read-back reads at most this many bytes from the end of the log


class Parser(argparse.ArgumentParser):
    def error(self, message):
        sys.stderr.write(PREFIX + " ".join(message.splitlines()) + "\n")
        sys.exit(2)


def one_line(text):
    return " ".join(str(text).splitlines())


def err(code, msg):
    sys.stderr.write(PREFIX + one_line(msg) + "\n")
    return code


def shown(obj, key):
    """The summary value: a string field as it stands, any other field as JSON, an absent field as null; "?" unless
    the result fullmatches VALUE (K710)."""
    if key not in obj:
        v = "null"
    elif isinstance(obj[key], str):
        v = obj[key]
    else:
        try:
            v = json.dumps(obj[key])
        except (ValueError, RecursionError):
            v = "?"
    return v if VALUE.fullmatch(v) else "?"


def last_result(log):
    """The last log line that parses as a JSON object with "type": "result", or None (also when the log cannot be
    read back or is not a regular file). K723: only the bytes the log holds when it is opened are read, at most the
    last TAIL of them; the part of a line that the window starts in is skipped."""
    try:
        with os.fdopen(os.open(log, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK), "rb") as f:
            st = os.fstat(f.fileno())
            if not stat.S_ISREG(st.st_mode):  # K721: a FIFO put at the log does not hang
                return None
            start = max(0, st.st_size - TAIL - 1)  # one byte more shows whether the window starts at a line
            f.seek(start)
            lines = io.BytesIO(f.read(st.st_size - start))
    except OSError:
        return None
    if start:
        lines.readline()  # the cut line's tail; only the newline when the window starts at a line
    found = None
    for line in lines:
        if b"{" not in line:  # no encoding that json.loads reads writes an object without this byte
            continue
        try:
            obj = json.loads(line)
        except (ValueError, RecursionError):
            continue
        if isinstance(obj, dict) and obj.get("type") == "result":
            found = obj
    return found


def tier_refusal(state, card):
    """None when cards.<card>.tier in STATE.json is the integer 1 or 2, otherwise the refusal message."""
    try:
        with open(state, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError, RecursionError):
        return "cannot read STATE.json: " + state
    cards = data.get("cards") if isinstance(data, dict) else None
    if not isinstance(cards, dict) or card not in cards:
        return "no card %s in %s" % (card, state)
    entry = cards[card]
    if not isinstance(entry, dict) or "tier" not in entry:
        value = "missing"
    else:
        tier = entry["tier"]
        if type(tier) is int and tier in (1, 2):  # type(), not isinstance(): True == 1 in Python
            return None
        try:
            value = json.dumps(tier)
        except (ValueError, RecursionError):
            value = "?"
    return "cards.%s.tier is %s, not the integer 1 or 2" % (card, value)


def main(argv):
    if fcntl is None:
        return err(2, "fcntl is not available here")
    if git is None:
        return err(2, "cannot import common.py: %s" % IMPORT_ERROR)
    p = Parser(prog="run_card.py", description="Start one claude -p card session in a linked worktree.")
    p.add_argument("worktree")
    p.add_argument("card")
    p.add_argument("prompt_file")
    p.add_argument("--max-budget-usd", required=True)
    p.add_argument("--max-turns", default="60")
    p.add_argument("--plugin-dir")
    a = p.parse_args(argv)
    if not USD.fullmatch(a.max_budget_usd):
        p.error("--max-budget-usd must be a number such as 1 or 0.5")
    if not TURNS.fullmatch(a.max_turns):
        p.error("--max-turns must be a positive integer")
    if not CARD.fullmatch(a.card):
        return err(2, "invalid card id")

    worktree = os.path.abspath(a.worktree)
    try:
        r = git(worktree, "rev-parse", "--is-inside-work-tree", "--path-format=absolute", "--git-dir",
                "--git-common-dir")
    except ValueError:  # output that does not decode
        r = None
    out = r.stdout.split("\n") if r is not None and r.returncode == 0 else []
    if out and out[-1] == "":
        out.pop()
    if len(out) != 3:
        return err(2, "not a git worktree: " + worktree)
    inside, git_dir, common_dir = out
    if inside != "true":
        return err(2, worktree + " is not inside a work tree")
    if os.path.realpath(git_dir) == os.path.realpath(common_dir):
        return err(2, worktree + " is the main checkout; give a linked card worktree")

    refusal = tier_refusal(os.path.join(os.path.dirname(common_dir), "docs", "delix", "STATE.json"), a.card)
    if refusal is not None:
        return err(4, refusal)

    try:
        # newline="" keeps a \r as "$(cat ...)" did; only the trailing \n are removed (K705)
        with open(a.prompt_file, encoding="utf-8", newline="") as f:
            prompt = f.read().rstrip("\n")
    except (OSError, ValueError):
        return err(2, "cannot read the prompt file: " + a.prompt_file)

    claude = shutil.which("claude")
    if claude is None:
        return err(2, "claude not found on PATH")

    lock = os.path.join(git_dir, "delix-run.lock")
    try:
        fd = os.open(lock, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
    except OSError as e:
        return err(2, "cannot open %s: %s" % (lock, e))
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return err(3, "%s is held by another card session; lsof %s shows the holder" % (lock, lock))
    except OSError as e:
        return err(2, "cannot lock %s: %s" % (lock, e))

    log = os.path.join(git_dir, "delix-run.jsonl")
    try:
        lfd = os.open(log, os.O_WRONLY | os.O_CREAT | os.O_NOFOLLOW | os.O_NONBLOCK, 0o600)
    except OSError as e:
        return err(2, "cannot open %s: %s" % (log, e))
    try:  # K717: a hard link or a FIFO at the log stops the run; only then is it emptied and set to 0600
        st = os.fstat(lfd)
        if not stat.S_ISREG(st.st_mode) or st.st_nlink != 1:
            raise OSError("not a regular file with one link")
        os.ftruncate(lfd, 0)
        os.fchmod(lfd, 0o600)
        fcntl.fcntl(lfd, fcntl.F_SETFL, fcntl.fcntl(lfd, fcntl.F_GETFL) & ~os.O_NONBLOCK)
    except OSError as e:
        os.close(lfd)
        return err(2, "cannot open %s: %s" % (log, e))
    stream = os.fdopen(lfd, "wb")
    print("log: " + log, flush=True)

    cmd = [os.path.abspath(claude), "-p", "--permission-mode", "auto", "--max-turns", a.max_turns,
           "--max-budget-usd", a.max_budget_usd, "--output-format", "stream-json", "--verbose"]
    if a.plugin_dir is not None:
        cmd += ["--plugin-dir", os.path.abspath(a.plugin_dir)]
    cmd.append(prompt)
    env = {k: v for k, v in os.environ.items() if not (k.startswith("CLAUDE") and k != "CLAUDE_CONFIG_DIR")}
    try:
        child = subprocess.Popen(cmd, cwd=worktree, env=env, stdin=subprocess.DEVNULL, stdout=stream,
                                 pass_fds=(fd,))
    except (OSError, ValueError) as e:
        return err(2, "cannot start claude: %s" % e)
    finally:
        stream.close()
    print("pid: %d" % child.pid, flush=True)
    code = child.wait()

    result = last_result(log)
    if result is None:
        print("result: missing", flush=True)
    else:
        print("result: " + " ".join([shown(result, "subtype")] + ["%s=%s" % (name, shown(result, key))
                                                                  for name, key in FIELDS]), flush=True)
    return 0 if code == 0 and result is not None else 5


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
