#!/usr/bin/env python3
"""The registered lead session of a project (Spec I REQ-1, REQ-2): the top-level "lead" field of the main checkout's
docs/delix/STATE.json. Stdlib only, Python 3.9.
    lead.py check --session <id> --title <t> [--state <path>]
    lead.py show [--state <path>]
    lead.py takeover --session <id> --title <t> [--force --confirm <T,...>] [--state <path>]
Exit 0 done; 2 invalid input or STATE not readable / writable; 3 another session is the lead; 4 open card sessions;
5 not the main checkout (K586). Only "lead" is written (K592); every non-zero exit and every "ok" leaves the file as it
was. --state is for tests; the main checkout check still runs on the working directory."""
import argparse
import json
import os
import re
import stat
import sys
import tempfile
import time
import unicodedata
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import git  # noqa: E402

SESSION = re.compile(r"[A-Za-z0-9_-]{1,80}")
CONFIRM = re.compile(r"T[0-9]{3,}")
OPEN = ("in_progress", "in_review", "fixing")
MAIN = "the lead runs in the main checkout: "


class Parser(argparse.ArgumentParser):
    def error(self, message):
        sys.stderr.write("lead.py: " + " ".join(message.splitlines()) + "\n")
        sys.exit(2)


def err(code, msg):
    sys.stderr.write(msg + "\n")
    return code


def valid_session(s):
    return isinstance(s, str) and SESSION.fullmatch(s) is not None


def clean(t):
    """0.9.1: the title without its control, format, surrogate, private use and unassigned characters: letters, marks,
    numbers, punctuation, symbols and spaces stay. Stored and printed this way."""
    return "".join(c for c in t if unicodedata.category(c)[0] in "LMNPS" or unicodedata.category(c) == "Zs")


def valid_title(t):
    return isinstance(t, str) and len(t) <= 120 and all(unicodedata.category(c) not in ("Cc", "Zl", "Zp") for c in t)


def parse(argv):
    p = Parser(prog="lead.py")
    sub = p.add_subparsers(dest="cmd")
    sub.required = True
    for name in ("check", "show", "takeover"):
        sp = sub.add_parser(name)
        if name != "show":
            sp.add_argument("--session", required=True)
            sp.add_argument("--title", required=True)
        if name == "takeover":
            sp.add_argument("--force", action="store_true")
            sp.add_argument("--confirm")
        sp.add_argument("--state")
    return p.parse_args(argv)


def write(path, data, lead):
    """K592: only "lead" changes (an absent one becomes the first key); tmp file in the STATE dir, old mode, replace."""
    if "lead" in data:
        data["lead"] = lead
    else:
        data = dict([("lead", lead)] + list(data.items()))
    text = json.dumps(data, indent=2) + "\n"
    tmp = None
    try:
        fd, tmp = tempfile.mkstemp(dir=os.path.dirname(os.path.abspath(path)), prefix=".STATE.json.", suffix=".tmp")
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
        os.chmod(tmp, stat.S_IMODE(os.stat(path).st_mode))
        os.replace(tmp, path)
    except OSError:
        if tmp is not None:
            try:
                os.unlink(tmp)
            except OSError:
                pass
        return False
    return True


def main(argv):
    # a title read back from STATE may hold any character; printing it after the write must not crash
    sys.stdout.reconfigure(errors="backslashreplace")
    a = parse(argv)
    if a.cmd != "show":
        if not valid_session(a.session):
            return err(2, "lead.py: invalid --session")
        if not valid_title(a.title):
            return err(2, "lead.py: invalid --title")
    confirm = []
    if a.cmd == "takeover" and a.confirm is not None:
        confirm = a.confirm.split(",")
        if not a.force or not all(CONFIRM.fullmatch(x) for x in confirm):
            return err(2, "lead.py: invalid --confirm")

    cwd = os.getcwd()
    r = git(cwd, "rev-parse", "--git-dir", "--git-common-dir", "--show-toplevel")
    out = r.stdout if r is not None and r.returncode == 0 else ""
    lines = out[:-1].split("\n") if out.endswith("\n") else []
    if len(lines) != 3:
        return err(5, MAIN + "not a git repository: " + cwd)
    common = os.path.realpath(os.path.join(cwd, lines[1]))
    if os.path.realpath(os.path.join(cwd, lines[0])) != common:
        return err(5, MAIN + os.path.dirname(common))

    path = a.state if a.state is not None else os.path.join(lines[2], "docs", "delix", "STATE.json")
    try:
        with open(path, "rb") as f:
            data = json.loads(f.read().decode("utf-8"))
    except (OSError, ValueError, RecursionError):
        data = None
    if not isinstance(data, dict) or ("cards" in data and not isinstance(data["cards"], dict)):
        return err(2, "lead.py: cannot read STATE.json: " + path)
    lead = data.get("lead")
    if lead is not None and not (isinstance(lead, dict) and valid_session(lead.get("session"))
                                 and valid_title(lead.get("title")) and valid_title(lead.get("since"))):
        return err(2, "lead.py: the lead record in STATE.json is malformed")

    if a.cmd == "show":
        print("none" if lead is None else json.dumps(lead))
        return 0
    if lead is not None and lead["session"] == a.session:
        print("ok")
        return 0
    if a.cmd == "check" and lead is not None:
        return err(3, "another session is the lead: %s (%s), since %s; to move the lead here, run "
                      "/delixcrew:lead takeover" % (clean(lead["title"]), lead["session"], clean(lead["since"])))
    open_cards = []
    if a.cmd == "takeover":
        cards = data.get("cards", {})
        open_cards = sorted(k for k, v in cards.items() if isinstance(v, dict) and v.get("status") in OPEN)
        if (open_cards and not a.force) or (a.force and set(confirm) != set(open_cards)):
            return err(4, "open card sessions: " + (", ".join(open_cards) or "none"))
    new = {"session": a.session, "title": clean(a.title), "since": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}
    if not write(path, data, new):
        return err(2, "lead.py: cannot write STATE.json: " + path)
    if a.cmd == "check":
        print("registered")
        return 0
    print("previous lead: none" if lead is None else "previous lead: %s (%s)" % (clean(lead["title"]), lead["session"]))
    if a.force and open_cards:
        print("finish notes of %s go to the previous lead; follow these cards with /delixcrew:status"
              % ", ".join(open_cards))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
