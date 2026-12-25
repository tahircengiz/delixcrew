#!/usr/bin/env python3
"""delix board: docs/delix/STATE.json + cards + worktree .delix/report.md → one Markdown table
(+ a "Verifications" table when STATE.json.verifications exists: card-less /delixcrew:verify records, K43)
(+ Spec C: Leads, Agents, Waiting on you, Ready to merge and Git actions from local git facts; no network,
the git actions are printed as commands for the user and never run).

Usage (in the project root):
    python3 board.py             # prints the table to stdout (writes no file)
    python3 board.py --write     # also regenerates docs/delix/BOARD.md (retro A8: off by default)
    python3 board.py --json      # raw data (for tests)
    python3 board.py --project <root>

Stdlib only. Read-only: writes docs/delix/BOARD.md only with --write. Agents take no commands from the board (spec §14).
"""
import argparse
import datetime as dt
import json
import os
import re
import stat
import subprocess
import sys
import time
import unicodedata

STATUS_RE = re.compile(r"\*\*Status:\*\*\s*([A-Z_]+)")
PR_RE = re.compile(r"\*\*PR:\*\*\s*#?(\d+)")
REPORT_STATUSES = ("DONE_WITH_CONCERNS", "DONE", "NEEDS_CONTEXT", "BLOCKED")
OPEN_STATUSES = {"open", "in_progress", "in_review", "fixing"}
# Spec C R10 (K248, K260): a command is printed only when every name in it passes its pattern (used with fullmatch)
BRANCH_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*(/[A-Za-z0-9][A-Za-z0-9._-]*)*$")
PATH_RE = re.compile(r"^/[A-Za-z0-9_./-]+$")
SHA_RE = re.compile(r"^[0-9a-f]{40}$")
WEEK = 604800
KIND_ORDER = ("push", "merge", "remove_worktree", "delete_branch")


def warn(text):
    print("warning: " + one_line(text), file=sys.stderr)


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return None
    except ValueError:
        warn(f"{path} is not UTF-8")
        return None


def read_json(path):
    m = read(path)
    if m is None:
        return None
    try:
        return json.loads(m)
    except (ValueError, RecursionError) as e:
        warn(f"{path} is not JSON ({e})")
        return None


def worktrees(root):
    """`git worktree list --porcelain -z` → [(path, branch)]. Empty list without git, outside a repo or when a field
    holds a line break (K263)."""
    result, path, branch = [], None, ""
    for line in _worktree_text(root, 10).split("\n") + [""]:
        if line.startswith("worktree "):
            path, branch = line[len("worktree "):], ""
        elif line.startswith("branch "):
            branch = line[len("branch "):].replace("refs/heads/", "")
        elif line == "" and path:
            result.append((path, branch))
            path = None
    return result


def report_summary(text):
    """report.md → (status, pr, one-line summary)."""
    status = None
    m = STATUS_RE.search(text)
    if m:
        status = m.group(1)
    else:
        for s in REPORT_STATUSES:  # free form: 'NEEDS_CONTEXT: card unclear'
            if s in text:
                status = s
                break
    pr = None
    m = PR_RE.search(text)
    if m:
        pr = _num(m.group(1))
    # summary: first non-empty bullet under Concerns, else under Evidence, else the first plain line
    summary = ""
    for heading in ("## Concerns", "## Evidence"):
        i = text.find(heading)
        if i < 0:
            continue
        for line in text[i:].splitlines()[1:]:
            s = line.strip()
            if s.startswith("## "):
                break
            if s.startswith("- ") and s[2:].strip() not in ("", "…", "..."):
                summary = s[2:].strip()
                break
        if summary:
            break
    if not summary:
        for line in text.splitlines():
            s = line.strip()
            if s and not s.startswith("#") and not s.startswith("**"):
                summary = s
                break
    summary = re.sub(r"\s+", " ", summary).replace("|", "/")
    if len(summary) > 70:
        summary = summary[:67].rstrip() + "…"
    return status, pr, summary


def from_card_file(text):
    """role/tier/wave/status from the table row at the top of a task card (fallback when STATE lacks them)."""
    for line in text.splitlines():
        if line.startswith("| T") and line.count("|") >= 7:
            h = [x.strip() for x in line.strip("|").split("|")]
            return {"role": h[3], "tier": h[2], "wave": h[4], "status": h[5]}
    return {}


# ---- Spec C: git facts (rules G), derive (rules R), Markdown sections (format F) ----
STATE_REL = "docs/delix/STATE.json"
CARD_ID_RE = re.compile(r"T[0-9]{3,}")  # run_card.py's form: three or more digits, read whole
CARD_FILE_RE = re.compile(r"(T[0-9]{3,})-.*\.md$")
CARD_ROW_RE = re.compile(r"^\|[ \t]*(T[0-9]{3,})[ \t]*\|[^|\n]*\|([^|\n]*)", re.M)  # groups: id, tier cell
TIER_RE = re.compile(r"[123]")
TIER_CELL_RE = re.compile(r"[ \t]*([123])[ \t]*(?:\U0001F510\ufe0f?[ \t]*)?")
TASKS_REL = "docs/delix/tasks"
REPORT_PR_RE = re.compile(r"\*\*PR:\*\* #([0-9]+)")
PR_TEXT_RE = re.compile(r"^#?[0-9]+$")
DIGITS_RE = re.compile(r"[0-9]+")
# K310: write_gate's Approved form (searched in the header only); ASCII digits, and the character after the date
# is whitespace neither in Python nor in JavaScript, so the panel's APPROVED_RE accepts the same lines
APPROVED = re.compile(r"^\*\*\U0001F510 Approved:\*\* [0-9]{4}-[0-9]{2}-[0-9]{2} [^\s\x1c-\x1f\x85\ufeff]", re.M)
MAX_READ = 1048576  # §6: a spec or card file is read only up to 1 MiB
UNSAFE_BRANCHES = ("reset", "clean")  # REQ-4: never a command token


def _git(argv, cwd, timeout=5, codes=(0,)):
    """One git call (rules G) → (exit code, stdout); None on OSError, timeout, undecodable output or another exit.
    K263: never writes another worktree's index and never runs a core.fsmonitor program from the shared config."""
    argv = ["git", "--no-optional-locks", "-c", "core.fsmonitor=false", *argv[1:]]
    try:
        cp = subprocess.run(argv, cwd=cwd, capture_output=True, text=True, timeout=timeout)
    except (OSError, subprocess.TimeoutExpired, ValueError):
        return None
    return (cp.returncode, cp.stdout) if cp.returncode in codes else None


def _out(argv, cwd, timeout=5):
    r = _git(argv, cwd, timeout)
    return None if r is None else r[1]


def _worktree_text(root, timeout):
    """§4 call 2: `worktree list --porcelain -z` in today's newline form; "" on failure or when any field holds a
    line break (the whole list is invalid, K263)."""
    fields = (_out(["git", "worktree", "list", "--porcelain", "-z"], root, timeout) or "").split("\0")
    if any("\n" in f or "\r" in f for f in fields):
        return ""
    return "\n".join(fields)


def _mtime(path):
    try:
        return int(os.stat(path).st_mtime)
    except (OSError, ValueError):
        return None


def _read_in(base, rel):
    """S1 (K277): text of <base>/<rel> (str), or None. rel is a relative str split on "/" with no "", "." or ".."
    part and no NUL. Links in base itself are followed (git's path); below base no link is followed, no open blocks
    (O_NONBLOCK), only a regular file of at most MAX_READ bytes is read (checked with fstat on the open fd), as
    strict UTF-8 with \\r\\n and \\r turned into \\n like open() text mode. Every fd is closed."""
    if not isinstance(rel, str) or rel.startswith("/"):
        return None
    parts = rel.split("/")
    if any(p in ("", ".", "..") or "\0" in p for p in parts):
        return None
    o_dir = getattr(os, "O_DIRECTORY", 0)
    fds = []
    try:
        fds.append(os.open(base, os.O_RDONLY | o_dir))
        if not stat.S_ISDIR(os.fstat(fds[-1]).st_mode):
            return None
        for part in parts[:-1]:
            fds.append(os.open(part, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK | o_dir, dir_fd=fds[-1]))
            if not stat.S_ISDIR(os.fstat(fds[-1]).st_mode):
                return None
        fds.append(os.open(parts[-1], os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fds[-1]))
        st = os.fstat(fds[-1])
        if not stat.S_ISREG(st.st_mode) or st.st_size > MAX_READ:
            return None
        chunks, size = [], 0
        while True:
            chunk = os.read(fds[-1], 65536)
            if not chunk:
                break
            size += len(chunk)
            if size > MAX_READ:
                return None
            chunks.append(chunk)
        text = b"".join(chunks).decode("utf-8")
    except (OSError, ValueError):  # missing, a link, not a directory, or not UTF-8 (UnicodeDecodeError)
        return None
    finally:
        for fd in fds:
            os.close(fd)
    return text.replace("\r\n", "\n").replace("\r", "\n")


def _add_file(w, wt, rel):
    """files[rel] = text of <wt>/<rel> read by _read_in (K277): a regular file of at most 1 MiB reached without
    following a link below <wt>; a FIFO or a device is never read (rules G, §6)."""
    if rel in w["files"]:
        return
    text = _read_in(wt, rel)
    if text is not None:
        w["files"][rel] = text


def _card_present(wt):
    """K293, the panel's rule: <wt>/.delix/card is there in any form when the listing of .delix names an entry `card`,
    whatever its kind (a link is listed, not followed, a dangling one too). A .delix that cannot be listed but is a
    directory counts as holding one (call 5 then does not run: fail closed); one that neither lists nor is a
    directory holds none."""
    dot = os.path.join(wt, ".delix")
    try:
        return "card" in os.listdir(dot)
    except (OSError, ValueError):
        return os.path.isdir(dot)


def _add_lead_files(w, wt):
    """A Leads row's STATE.json, the spec it names and the card file of each open card whose STATE tier is 3 or
    unreadable (rules G)."""
    _add_file(w, wt, STATE_REL)
    s = _state(w)
    names, unnamed = [s.get("spec")], set()
    for cid, c in _dict(s.get("cards")).items():
        if isinstance(c, dict) and _tier(c.get("tier")) in (None, 3) and c.get("status") == "open":
            if c.get("file") in (None, ""):
                unnamed.add(cid)
            else:
                names.append(c["file"])
    if unnamed:
        try:
            found = [(m.group(1), n) for n in sorted(os.listdir(os.path.join(wt, *TASKS_REL.split("/"))))
                     for m in [CARD_FILE_RE.match(n)] if m]
        except OSError:
            found = []
        names += [TASKS_REL + "/" + n for cid, n in found if cid in unnamed]
    for rel in names:
        if isinstance(rel, str) and rel:
            _add_file(w, wt, rel)


def git_raw(root):
    """Rules G: every local fact derive() needs, gathered once. Reads only: no network, no writes."""
    root = os.path.realpath(root)
    cfg = read_json(os.path.join(root, "docs", "delix", "delix.json"))
    default = cfg.get("default_branch") if isinstance(cfg, dict) else None
    raw = {"default_branch": default if _ok(BRANCH_RE, default) else "main",
           "now": int(time.time()), "self": root, "source": root, "common_dir": None,
           "fetch_head_mtimes": {}, "trusted_state": None, "worktree_list": "", "for_each_ref": "", "worktrees": {}}
    common = _out(["git", "rev-parse", "--git-common-dir"], root)
    if common is None:
        return raw  # outside git
    common = os.path.realpath(os.path.join(root, common.strip()))
    raw["common_dir"] = common
    heads = [os.path.join(common, "FETCH_HEAD")]
    try:
        heads += [os.path.join(common, "worktrees", n, "FETCH_HEAD")
                  for n in sorted(os.listdir(os.path.join(common, "worktrees")))]
    except OSError:
        pass
    for p in heads:
        t = _mtime(p)
        if t is not None:
            raw["fetch_head_mtimes"][p] = t
    lines = []
    for line in _worktree_text(root, 10).split("\n"):
        if line.startswith("worktree "):
            line = "worktree " + os.path.realpath(line[len("worktree "):])
        lines.append(line)
    raw["worktree_list"] = "\n".join(lines)
    raw["for_each_ref"] = _out(["git", "for-each-ref", "refs/heads", "refs/remotes",
                                "--format=%(refname)%09%(objectname)%09%(upstream)%09"
                                "%(upstream:track,nobracket)%09%(committerdate:unix)"], root) or ""
    wts = raw["worktrees"]
    blocks = _blocks(raw["worktree_list"])
    for b in blocks:
        p = b["path"]
        w = wts.setdefault(p, {"status": None, "state_diff_exit": None, "state_log_ct": None,
                               "state_mtime": None, "files": {}})
        w["status"] = _out(["git", "--no-lazy-fetch", "status", "--porcelain"], p)
        _add_file(w, p, ".delix/card")
        _add_file(w, p, ".delix/report.md")
        if not _card_present(p) and not _state_dirty(w["status"]):
            r = _git(["git", "--no-lazy-fetch", "diff", "--no-ext-diff", "--quiet",
                      "origin/%s...HEAD" % raw["default_branch"], "--", STATE_REL], p, codes=(0, 1))
            w["state_diff_exit"] = None if r is None else r[0]
    # the source STATE decides the roles (R4, R5c), so it is read even when the source is not a Leads row
    src = wts.setdefault(root, {"status": None, "state_diff_exit": None, "state_log_ct": None,
                                "state_mtime": None, "files": {}})
    _add_lead_files(src, root)
    by_values = _by_values(_state(src))
    for i, b in enumerate(blocks):
        p, w = b["path"], wts[b["path"]]
        if i and _role(w, b["branch"], by_values)[0] != "lead":
            continue
        _add_lead_files(w, p)
        if _state_dirty(w["status"]):
            w["state_mtime"] = _mtime(os.path.join(p, STATE_REL))
        else:
            # §4 call 6 (K277, K294): runs no signature program from log.showSignature + gpg.program, fetches nothing
            w["state_log_ct"] = _num((_out(["git", "--no-lazy-fetch", "log", "-1", "--no-show-signature",
                                            "--format=%ct", "--", STATE_REL], p) or "").strip())
    # §4 call 7 (R1, K262, K276, K277): the origin/HEAD STATE, the only one that may make a card ready to merge;
    # refs/replace objects do not change the blob it reads
    raw["trusted_state"] = _out(["git", "--no-lazy-fetch", "--no-replace-objects", "cat-file", "blob",
                                 "refs/remotes/origin/HEAD:%s" % STATE_REL], root)
    return raw


# derive() and its helpers are pure: no subprocess, os, open or clock (Spec C REQ-6; the panel has the same rules).
def _dict(x):
    return x if isinstance(x, dict) else {}


def _list(x):
    return x if isinstance(x, list) else []


def _str(x):
    return x if isinstance(x, str) else ""


def _int(x):
    """A JSON integer (bool is not one); an integral float counts, as in JavaScript."""
    if isinstance(x, bool):
        return None
    if isinstance(x, int):
        return x
    if isinstance(x, float) and x.is_integer():
        return int(x)
    return None


def _tier(v):
    """R7: a STATE tier: an integer, or the text "1", "2" or "3"; else None."""
    return int(v) if isinstance(v, str) and TIER_RE.fullmatch(v) else _int(v)


def _file_tier(text, cid):
    """R7: the tier in the card's own table row, in the header before the first "\\n## ": a third cell of 1, 2 or 3,
    with or without the lock; else None."""
    cell = next((m.group(2) for m in CARD_ROW_RE.finditer(_str(text).split("\n## ", 1)[0]) if m.group(1) == cid), "")
    m = TIER_CELL_RE.fullmatch(cell)
    return int(m.group(1)) if m else None


def _card_text(cid, c, files):
    """R7: the text of the card file the record names; without a name the first docs/delix/tasks/<cid>-*.md in files."""
    f = c.get("file")
    if f in (None, ""):
        f = next((x for x in sorted(files) if x.startswith("%s/%s-" % (TASKS_REL, cid)) and x.endswith(".md")), None)
    return files.get(f) if isinstance(f, str) else None


def _num(s):
    """A string of ASCII digits → int, else None."""
    if not isinstance(s, str) or not DIGITS_RE.fullmatch(s):
        return None
    try:
        return int(s)
    except ValueError:  # more digits than int() converts
        return None


def _ok(rx, s):
    return isinstance(s, str) and rx.fullmatch(s) is not None


def _branch_ok(br):
    """R10 (REQ-4): a branch name a command may take; `reset` and `clean` never are."""
    return _ok(BRANCH_RE, br) and br not in UNSAFE_BRANCHES


def _latest(*values):
    known = [v for v in values if v is not None]
    return max(known) if known else None


def _blocks(text):
    """R2: `git worktree list --porcelain` → [{path, head, branch, detached}]; the first is the main checkout."""
    out, cur = [], {}
    for line in _str(text).split("\n") + [""]:
        if line == "":
            if "path" in cur:
                out.append({"path": cur["path"], "head": cur.get("head", ""), "branch": cur.get("branch"),
                            "detached": cur.get("detached", False)})
            cur = {}
        elif line.startswith("worktree "):
            cur["path"] = line[len("worktree "):]
        elif line.startswith("HEAD "):
            cur["head"] = line[len("HEAD "):]
        elif line.startswith("branch "):
            b = line[len("branch "):]
            cur["branch"] = b[len("refs/heads/"):] if b.startswith("refs/heads/") else b
        elif line == "detached":
            cur["detached"] = True
    return out


def _refs(text):
    """R2: for-each-ref lines with exactly 5 TAB fields → {refname: [refname, objectname, upstream, track, time]}."""
    return {f[0]: f for f in (line.split("\t") for line in _str(text).split("\n")) if len(f) == 5}


def _state(w):
    """R2: the STATE in a worktree's files; {} when it is missing or not a JSON object."""
    try:
        s = json.loads(_dict(_dict(w).get("files")).get(STATE_REL))
    except (TypeError, ValueError, RecursionError):
        return {}
    return s if isinstance(s, dict) else {}


def _state_dirty(status):
    """R5a: a status line whose text from index 3 is the STATE path."""
    return any(line[3:] == STATE_REL for line in _str(status).split("\n"))


def _card_id(w):
    m = CARD_ID_RE.search(_str(_dict(_dict(w).get("files")).get(".delix/card")))
    return m.group(0) if m else None


def _by_values(s):
    """R4: every `by` of every agents record."""
    return {a["by"] for c in _dict(s.get("cards")).values() if isinstance(c, dict)
            for a in _list(c.get("agents")) if isinstance(a, dict) and isinstance(a.get("by"), str)}


def _role(w, branch, by_values):
    """R5 → (role, card id or None)."""
    cid = _card_id(w)
    if cid:
        return "implementer " + cid, cid
    if _state_dirty(w.get("status")) or _int(w.get("state_diff_exit")) == 1 or branch in by_values:
        return "lead", None
    return "other", None


def _upstream(b, f):
    """R3: upstream text of a worktree block; f = its refs/heads line or None."""
    if b["branch"] is None:
        return "detached " + b["head"][:7] if b["detached"] else "?"
    if not f:
        return "?"
    if not f[2]:
        return "no upstream"
    t = f[3]
    if t in ("", "gone"):
        return "in sync" if t == "" else "gone"
    m = re.fullmatch(r"(ahead|behind) ([0-9]+)", t)
    if m:
        return "%s %s" % (m.group(2), m.group(1))
    m = re.fullmatch(r"ahead ([0-9]+), behind ([0-9]+)", t)
    return "%s ahead, %s behind" % m.groups() if m else "?"


def _short(upstream):
    return upstream[len("refs/remotes/"):] if upstream.startswith("refs/remotes/") else upstream


def _changed_at(w):
    """R9: state_mtime when the STATE is dirty (R5a), else state_log_ct."""
    return _int(w.get("state_mtime")) if _state_dirty(w.get("status")) else _int(w.get("state_log_ct"))


def _implementers(c):
    return [a for a in _list(c.get("agents")) if isinstance(a, dict) and a.get("role") == "implementer"]


def _review(c):
    """R6/R8: the latest qa/security round → (R, its records in list order, last qa, last security)."""
    recs = [a for a in _list(c.get("agents")) if isinstance(a, dict) and a.get("role") in ("qa", "security")
            and _int(a.get("round")) is not None]
    if not recs:
        return None, [], None, None
    r = max(_int(a.get("round")) for a in recs)
    last = [a for a in recs if _int(a.get("round")) == r]
    qa = [a for a in last if a.get("role") == "qa"]
    sec = [a for a in last if a.get("role") == "security"]
    return r, last, (qa[-1] if qa else None), (sec[-1] if sec else None)


def _ledger(c):
    """K291 (R6): (opened_by, last_round) of one STATE card, as the Agents rows and the queue entries carry them."""
    impl = _implementers(c)
    n, last = _review(c)[:2]
    return (impl[-1]["by"] if impl and isinstance(impl[-1].get("by"), str) else None,
            ["%s r%d @%s %s · by %s" % (a["role"], n, _str(a.get("sha"))[:7] or "-", _str(a.get("verdict")) or "-",
                                             _str(a.get("by")) or "-") for a in last])


def _pr(v):
    """R7: a positive int, or a string matching ^#?[0-9]+$ → int; else None (`merge <sha>` → None)."""
    n = _int(v)
    if n is not None:
        return n if n > 0 else None
    n = _num(v.lstrip("#")) if isinstance(v, str) and PR_TEXT_RE.fullmatch(v) else None
    return n if n else None


def _facts(cid, c, refs, card_wt):
    """R7: card facts; card_wt = card id → (block, worktree) of the first worktree whose card it is."""
    b, w = card_wt.get(cid, (None, {}))
    report = _str(_dict(w.get("files")).get(".delix/report.md"))
    pr = _pr(c.get("pr"))
    if pr is None:
        m = REPORT_PR_RE.search(report)
        pr = _num(m.group(1)) if m else None
    m = STATUS_RE.search(report)
    impl = _implementers(c)
    branch = impl[-1].get("branch") if impl else None
    if not isinstance(branch, str):
        branch = b["branch"] if b else None
    tip = refs.get("refs/remotes/origin/%s" % branch) if branch is not None else None
    return {"pr": pr, "report_status": m.group(1) if m else None, "branch": branch,
            "tip": tip[1] if tip else None, "tier": _tier(c.get("tier"))}


def _queue(s, files, refs, card_wt, tr=None, default=""):
    """R8: waiting / ready / done of one STATE s; files = the files of that STATE's worktree.
    R8': tr = TR, the (card, pr, sha) that R8 marks Ready on the origin/<default> STATE; a Ready card outside it waits
    as `review not on origin/<default>`. tr is None only when TR itself is computed."""
    waiting, ready, done = [], [], []
    cards = _dict(s.get("cards"))
    for cid in sorted(cards):
        c = cards[cid]
        if not isinstance(c, dict):
            continue
        f = _facts(cid, c, refs, card_wt)
        opened_by, last_round = _ledger(c)  # K291
        st = _str(c.get("status"))
        qa, sec = _review(c)[2:]
        sha = qa.get("sha") if qa else None
        reviewed = (st == "in_review" and f["pr"] is not None and qa is not None
                    and qa.get("verdict") in ("ACCEPT", "ACCEPT_WITH_NOTES")
                    and ((f["tier"] is not None and f["tier"] < 2)
                         or (sec is not None and sec.get("verdict") in ("CLEAN", "🔐 HUMAN_APPROVAL"))))
        same_tip = isinstance(sha, str) and f["tip"] == sha
        reasons = []
        if reviewed and same_tip and (tr is None or (cid, f["pr"], sha) in tr):
            reasons.append("ready to merge")
            ready.append({"card": cid, "pr": f["pr"], "sha": sha, "opened_by": opened_by,
                          "last_round": list(last_round)})
        elif reviewed and same_tip:
            reasons.append("review not on origin/%s" % default)
        text = _card_text(cid, c, files)
        tier = f["tier"] if f["tier"] is not None else _file_tier(text, cid)
        # a tier neither the STATE nor the card file gives waits for the approval, as Tier 3 does
        if st == "open" and tier in (None, 3):
            if not isinstance(text, str) or not APPROVED.search(text.split("\n## ", 1)[0]):
                reasons.append("tier 3 approval")
        if f["report_status"] in ("NEEDS_CONTEXT", "BLOCKED") and st in OPEN_STATUSES:
            reasons.append(f["report_status"].lower())
        if st == "escalated":
            reasons.append("escalated")
        if reviewed and not same_tip:
            reasons.append("changed after review")
        if st == "in_review" and f["pr"] is not None and not _list(c.get("agents")):
            reasons.append("no review record")
        waiting += [{"card": cid, "verification": None, "reason": r, "opened_by": opened_by,
                     "last_round": list(last_round)} for r in reasons]
        if st == "accepted":
            done.append({"card": cid, "pr": f["pr"]})
    for v in _list(s.get("verifications")):
        if isinstance(v, dict) and _str(v.get("verdict")).startswith("FIX") and not _str(v.get("resolution")):
            waiting.append({"card": None, "verification": v.get("name"), "reason": "verification FIX",
                            "opened_by": None, "last_round": []})
    return {"waiting": waiting, "ready": ready, "done": done}


def _action(kind, target, card, command, safe, uncommitted=0):
    """R10: one action; a dirty worktree or a name that fails its pattern gets a note instead of a command."""
    if uncommitted != 0:
        command, note = None, "uncommitted %s files: commit or discard in its session" % uncommitted
    elif not safe:
        command, note = None, "unsafe name: run by hand"
    else:
        note = ""
    return {"kind": kind, "target": target, "card": card, "command": command, "note": note}


def derive(raw):
    """Rules R (Spec C REQ-6): raw git facts → {agents, leads, queue, actions, fetched_at}. Pure; never raises.
    tests/fixtures/board_parity.json pins the result for this and for the panel's copy of the rules."""
    raw = _dict(raw)
    default = _str(raw.get("default_branch"))
    now = _int(raw.get("now"))
    self_path, source = _str(raw.get("self")), _str(raw.get("source"))
    wts = _dict(raw.get("worktrees"))
    refs = _refs(raw.get("for_each_ref"))
    blocks = _blocks(raw.get("worktree_list"))
    src = _state(wts.get(source))
    src_cards = _dict(src.get("cards"))
    by_values = _by_values(src)
    # R8' T: {} unless a JSON object; R8'' (K277): {} when call 3 lists no refs/remotes/origin/HEAD
    trusted = _state({"files": {STATE_REL: raw.get("trusted_state")}}) if "refs/remotes/origin/HEAD" in refs else {}
    t_cards = _dict(trusted.get("cards"))

    rows, card_wt = [], {}
    for i, b in enumerate(blocks):
        w = _dict(wts.get(b["path"]))
        role, cid = _role(w, b["branch"], by_values)
        if cid and cid not in card_wt:
            card_wt[cid] = (b, w)
        f = refs.get("refs/heads/%s" % b["branch"]) if b["branch"] is not None else None
        status = w.get("status")
        rows.append({"i": i, "b": b, "w": w, "role": role, "cid": cid, "ref": f, "upstream": _upstream(b, f),
                     "uncommitted": len([x for x in status.split("\n") if x]) if isinstance(status, str) else "?",
                     "ctime": _num(f[4]) if f else None})

    agents = []
    for r in rows:
        b, cid, f = r["b"], r["cid"], r["ref"]
        c = _dict(src_cards.get(cid)) if cid else {}
        pr = _facts(cid, c, refs, card_wt)["pr"] if cid else None
        if pr is not None:
            lands = "PR #%d → %s" % (pr, default)
        elif f and f[2]:
            lands = "pushed: " + _short(f[2])
        else:
            lands = "local only"
        opened_by, last_round = _ledger(c)
        agents.append({"path": b["path"], "branch": b["branch"], "main": r["i"] == 0, "role": r["role"], "card": cid,
                       "upstream": r["upstream"], "uncommitted": r["uncommitted"], "lands": lands,
                       "opened_by": opened_by,
                       "last_round": last_round})
    rank = {"lead": 0, "implementer": 1}
    agents.sort(key=lambda a: (rank.get(a["role"].split(" ")[0], 2), a["path"]))

    # R8' TR: T alone, no local report or worktree branch
    tr = {(x["card"], x["pr"], x["sha"]) for x in _queue(trusted, {}, refs, {})["ready"]}
    leads = []
    lead_rows = rows[:1] + sorted((r for r in rows[1:] if r["role"] == "lead"), key=lambda r: r["b"]["path"])
    for r in lead_rows:
        b, w = r["b"], r["w"]
        s = _state(w)
        files = _dict(w.get("files"))
        q = _queue(s, files, refs, card_wt, tr, default)
        spec = s.get("spec")
        text = files.get(spec) if isinstance(spec, str) else None
        title = next((line[2:].rstrip() for line in _str(text).split("\n") if line.startswith("# ")), None)
        changed = _changed_at(w)
        last = _latest(r["ctime"], changed)
        leads.append({"path": b["path"], "branch": b["branch"], "main": r["i"] == 0, "source": b["path"] == source,
                      "spec_title": title,
                      "open": len([c for c in _dict(s.get("cards")).values()
                                   if isinstance(c, dict) and _str(c.get("status")) in OPEN_STATUSES]),
                      "waiting": len({x["card"] for x in q["waiting"] if x["card"] is not None}),
                      "ready": len(q["ready"]), "changed_at": changed,
                      "stale": r["i"] != 0 and last is not None and now is not None and now - last > WEEK})

    queue = _queue(src, _dict(_dict(wts.get(source)).get("files")), refs, card_wt, tr, default)
    actions = []
    for r in rows:
        b, cid, f, up, path = r["b"], r["cid"], r["ref"], r["upstream"], r["b"]["path"]
        if r["i"] == 0 or path == self_path:
            continue
        br = b["branch"]
        if br is not None and br != default and up not in ("gone", "?") and (up == "no upstream" or "ahead" in up):
            actions.append(_action("push", path, cid, "git -C %s push -u origin %s" % (path, br),
                                   _branch_ok(br) and _ok(PATH_RE, path), r["uncommitted"]))
        c = t_cards.get(cid) if cid else None  # R10': `merged` only from T
        merged = isinstance(c, dict) and c.get("status") == "accepted" and isinstance(c.get("merged"), dict)
        escalated = isinstance(c, dict) and c.get("status") == "escalated"  # K297: stays under Waiting on you
        last = _latest(r["ctime"], _changed_at(r["w"])) if r["role"] == "lead" else r["ctime"]
        aged = (last is not None and now is not None and now - last > WEEK and bool(f and f[2])
                and (up == "in sync" or re.fullmatch(r"[0-9]+ behind", up) is not None))
        if merged or (aged and not escalated):
            actions.append(_action("remove_worktree", path, cid, "git worktree remove %s" % path,
                                   _ok(PATH_RE, path), r["uncommitted"]))
    for x in queue["ready"]:
        actions.append(_action("merge", "#%s" % x["pr"], x["card"],
                               "gh pr merge %s --squash --match-head-commit %s" % (x["pr"], x["sha"]),
                               x["pr"] > 0 and _ok(SHA_RE, x["sha"])))
    checked_out = {b["branch"] for b in blocks if b["branch"] is not None}
    for cid in sorted(src_cards):
        c = t_cards.get(cid)  # R10': merged and the R7 branch from T's card; a card that T lacks gives none
        if not isinstance(c, dict) or not isinstance(c.get("merged"), dict):
            continue
        br = _facts(cid, c, refs, {})["branch"]
        f = refs.get("refs/heads/%s" % br) if br is not None else None
        if f and br not in checked_out and f[1] == c["merged"].get("head"):
            actions.append(_action("delete_branch", br, cid, "git branch -D %s" % br, _branch_ok(br)))
    actions.sort(key=lambda a: (a["card"] if a["card"] is not None else a["target"], KIND_ORDER.index(a["kind"])))

    mtimes = [_int(v) for v in _dict(raw.get("fetch_head_mtimes")).values() if _int(v) is not None]
    return {"agents": agents, "leads": leads, "queue": queue, "actions": actions,
            "fetched_at": max(mtimes) if mtimes else "never fetched"}


def _utc(ts):
    """Format F time: `YYYY-MM-DD HH:MM UTC`; `?` when unknown."""
    if _int(ts) is None:
        return "?"
    try:
        return dt.datetime.fromtimestamp(_int(ts), dt.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    except (OverflowError, OSError, ValueError):
        return "?"


def git_sections(data):
    """Format F: the Spec C sections under the card table. Every command gets its own one-line bash block."""
    def cell(x):
        return str(x).replace("|", "/").replace("\n", " ")

    def code(x):
        return cell(x).replace("`", "")

    def item(x):  # a value inside a "- " list line: never 4 leading spaces, which open a code block
        return one_line(cell(x)).strip()

    def ledger(x):  # K291; % formatting: no backslash inside an f-string expression on Python 3.9
        return " · opened by %s · last round %s" % (item(x["opened_by"] or "—"), item("; ".join(x["last_round"]) or "—"))

    leads = data.get("leads") or []
    source = next((l["path"] for l in leads if l["source"]), data.get("project"))
    fetched = data.get("fetched_at")
    lead = data.get("lead")  # Spec I REQ-7 (K578, K593, K599): rendered here; derive() does not change

    def field(k):
        return code(lead[k]) if isinstance(lead, dict) and isinstance(lead.get(k), str) else "?"

    if isinstance(lead, dict):
        head = [f"Lead: {field('title')} \u00b7 {field('session')} \u00b7 since {field('since')}  "]
        who = "the registered lead is " + field("title")
    else:
        head = ["Lead: not registered  "]
        who = "no lead is registered"
    n = sum(1 for l in leads if not l["main"] and not l["stale"] and l["open"] > 0)
    if n > 0:
        head.append(f"\u26a0 {n} lead checkout(s) other than the main checkout carry open cards; {who}  ")
    out = ["", "## Leads", *head,
           f"Card table and queue source: `{code(source)}` · remote data as of the last fetch: "
           f"{fetched if isinstance(fetched, str) else _utc(fetched)}", "",
           "| path | branch | spec | open | waiting | ready | STATE changed | stale |",
           "|---|---|---|---|---|---|---|---|"]
    for l in leads:
        tags = (" (main checkout)" if l["main"] else "") + (" (source)" if l["source"] else "")
        out.append(f"| `{code(l['path'])}`{tags} | {cell(l['branch'] or '-')} | {cell(l['spec_title'] or '-')} | "
                   f"{l['open']} | {l['waiting']} | {l['ready']} | {_utc(l['changed_at'])} | "
                   f"{'stale' if l['stale'] else '-'} |")
    out += ["", "## Agents", "| role | path | branch | upstream | uncommitted | lands | opened by | last round |",
            "|---|---|---|---|---|---|---|---|"]
    for a in data.get("agents") or []:
        role = a["role"] + (" (main checkout)" if a["main"] else "")
        branch = a["branch"] if a["branch"] is not None else "detached"
        out.append(f"| {cell(role)} | `{code(a['path'])}` | {cell(branch)} | {cell(a['upstream'])} | "
                   f"{a['uncommitted']} | {cell(a['lands'])} | {cell(a['opened_by'] or '—')} | "
                   f"{cell('; '.join(a['last_round']) or '—')} |")
    queue = data.get("queue") or {}
    out += ["", "## Waiting on you"]
    out += [f"- {item(x['card'])} · {item(x['reason'])}" + ledger(x) if x["card"] is not None
            else f"- {item(x['verification'])} (verification) · {item(x['reason'])}"
            for x in queue.get("waiting") or []] or ["none"]
    out += ["", "## Ready to merge"]
    out += [f"- {item(x['card'])} · PR #{item(x['pr'])} · reviewed {item(str(x['sha'])[:7])}" + ledger(x)
            for x in queue.get("ready") or []] or ["none"]
    out += ["", "## Git actions", "The lead runs one only after you pick it in its question; you can also run a "
            "block with Desktop's Run button."]
    actions = data.get("actions") or []
    for a in actions:
        head = f"**{a['kind']}** `{code(a['target'])}`"
        out += ["", head, "```bash", a["command"], "```"] if a["command"] else ["", f"{head}: {cell(a['note'])}"]
    if not actions:
        out += ["", "none"]
    return out


def collect(root):
    delix = os.path.join(root, "docs", "delix")
    state_path = os.path.join(delix, "STATE.json")
    state = read_json(state_path) or {}
    if not isinstance(state, dict):
        warn(f"{state_path} is not a JSON object; read as empty")
        state = {}

    def field(key, kind):  # a missing or null field is empty; one of another type too, with a warning
        v = state.get(key)
        if v and not isinstance(v, kind):
            warn(f"{key} in {state_path} is not {'an object' if kind is dict else 'a list'}; read as empty")
        return v if isinstance(v, kind) else kind()

    cards = {}
    for cid, c in field("cards", dict).items():
        if not isinstance(c, dict):
            warn(f"card {cid} in {state_path} is not an object; skipped")
            continue
        cards[cid] = c
        if c.get("status") and not isinstance(c["status"], str):
            warn(f"status of card {cid} in {state_path} is not text; read as missing")
            c["status"] = None
    tasks = os.path.join(delix, "tasks")
    if os.path.isdir(tasks):
        for name in sorted(os.listdir(tasks)):
            m = CARD_FILE_RE.match(name)
            if not m:
                continue
            cid = m.group(1)
            text = read(os.path.join(tasks, name)) or ""
            fallback = from_card_file(text)
            c = cards.setdefault(cid, {})
            c.setdefault("file", os.path.join("docs", "delix", "tasks", name))
            for k in ("role", "status"):
                if c.get(k) in (None, "") and fallback.get(k):
                    c[k] = fallback[k]
            if _tier(c.get("tier")) is None and fallback.get("tier"):
                c["tier"] = _file_tier(text, cid) or fallback["tier"]
            if c.get("wave") is None and fallback.get("wave", "").isdigit():
                c["wave"] = int(fallback["wave"])
    verifications = [v for v in field("verifications", list) if isinstance(v, dict)]
    g = derive(git_raw(root))  # Spec C; the source STATE is this root's (K256)
    if not cards:
        return {"project": root, "spec": state.get("spec"), "size": state.get("size"), "lead": state.get("lead"),
                "updated": state.get("updated"), "cards": [], "worktree_count": 0,
                "verifications": verifications, **g}

    wave_no = {}
    for i, w in enumerate(field("waves", list), 1):
        if isinstance(w, dict):  # {"wave": 2, "cards": [...], "note": ...}; the template's shape is [["T001"], ...]
            i = w.get("wave") if isinstance(w.get("wave"), int) else i
            w = w.get("cards") or []
        if not isinstance(w, list):
            warn(f"an entry of waves in {state_path} is not a list; skipped")
            continue
        for cid in w:
            if isinstance(cid, str):
                wave_no.setdefault(cid, i)

    # worktree → card mapping: .delix/card content, else T<nnn> in the branch name
    reports = {}
    wts = worktrees(root)
    for path, branch in wts:
        cid = None
        card = _read_in(path, ".delix/card")
        if card:
            m = CARD_ID_RE.search(card)
            cid = m.group(0) if m else None
        if not cid:
            m = CARD_ID_RE.search(branch or os.path.basename(path))
            cid = m.group(0) if m else None
        if not cid:
            continue
        report = _read_in(path, ".delix/report.md")
        reports[cid] = {"worktree": path, "branch": branch, "report": report}

    rows = []
    for cid in sorted(cards):
        c = cards[cid]
        r = reports.get(cid, {})
        rstatus, rpr, summary = (None, None, "")
        if r.get("report"):
            rstatus, rpr, summary = report_summary(r["report"])
        status = c.get("status") or "open"
        known = _tier(c.get("tier"))
        tier = c.get("tier") if known is None else known
        pr = c.get("pr") or rpr
        gates = []
        if known in (None, 3) and status in OPEN_STATUSES:
            gates.append("🔐")
        if status == "in_review" and pr:  # accepted = merged (review §4), so gate 2 is still open only here
            gates.append("merge")
        if status == "escalated":
            gates.append("escalated")
        if rstatus in ("NEEDS_CONTEXT", "BLOCKED") and status in OPEN_STATUSES:
            gates.append(rstatus.lower())
        if isinstance(c.get("agents"), list) and c["agents"]:  # a card with a ledger follows R8 (K254)
            why = [x["reason"] for x in g["queue"]["waiting"] if x["card"] == cid]
            gates = ((["🔐"] if "tier 3 approval" in why else []) +
                     (["merge"] if any(x["card"] == cid for x in g["queue"]["ready"]) else []) +
                     (["escalated"] if status == "escalated" else []) +
                     [x for x in why if x in ("needs_context", "blocked")])
        rows.append({
            "wave": wave_no.get(cid, c.get("wave")),
            "id": cid, "role": c.get("role") or "?", "tier": tier if tier is not None else "?",
            "status": status, "rounds": c.get("rounds", 0), "pr": pr,
            "cost_usd": c.get("cost_usd"),
            "report_status": rstatus, "report_summary": summary,
            "worktree": r.get("worktree"), "branch": r.get("branch"),
            "gates": gates, "file": c.get("file"),
        })
    rows.sort(key=lambda s: (s["wave"] if isinstance(s["wave"], int) else 99, s["id"]))
    return {"project": root, "spec": state.get("spec"), "size": state.get("size"), "lead": state.get("lead"),
            "updated": state.get("updated"), "cards": rows, "worktree_count": len(wts),
            "verifications": verifications, **g}


def verifications_table(records):
    """STATE.json.verifications → Markdown table rows (/delixcrew:verify, card-less work). [] when empty."""
    if not records:
        return []
    def h(x):
        return str(x if x not in (None, "") else "-").replace("|", "/").replace("\n", " ")
    out = ["", "## Verifications (card-less, `/delixcrew:verify`)", "",
           "| date | name | sha | tier | gitleaks | local | remote unit | full | qa | security | verdict | cost | report |",
           "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for v in records:
        gates = _dict(v.get("gates"))
        m = v.get("cost_usd")
        cost = f"${m:.2f}" if isinstance(m, (int, float)) else "not measured"
        sha = h(v.get("sha"))[:7]
        report = f"`{v['report']}`" if v.get("report") else "-"
        verdict = h(v.get("verdict")) + (f" · {h(v['resolution'])}" if v.get("resolution") else "")
        out.append(f"| {h(v.get('date'))} | {h(v.get('name'))} | {sha} | {h(v.get('tier'))} | {h(gates.get('gitleaks'))} | "
                   f"{h(gates.get('local'))} | {h(gates.get('remote_unit'))} | {h(gates.get('full'))} | {h(v.get('qa'))} | "
                   f"{h(v.get('security'))} | {verdict} | {cost} | {report} |")
    pending = [v.get("name") for v in records
               if str(v.get("verdict", "")).startswith("FIX") and not v.get("resolution")]
    out.append("")
    out.append("**Pending fixes:** " + (", ".join(map(str, pending)) if pending else "none") +
               " · verdict ACCEPT/FIX; fixing and merging are the user's; 🔐 = a protected path was touched, asks for approval in chat.")
    return out


def one_line(s):
    """One Markdown line: control (C*), line and paragraph separator characters become spaces, so no field opens a new line or block."""
    return "".join(" " if unicodedata.category(c)[0] == "C" or unicodedata.category(c) in ("Zl", "Zp") else c for c in s)


def table(data):
    now = dt.datetime.now().strftime("%Y-%m-%d %H:%M")
    out = [f"# delix board — {os.path.basename(data['project'].rstrip('/'))}", "",
           f"Generated: {now} · spec: `{data.get('spec') or '-'}` · size: {data.get('size') or '-'} · "
           f"STATE updated: {data.get('updated') or '-'}  ",
           "Read-only; `/delixcrew:status` regenerates it. Sources: `docs/delix/STATE.json`, `docs/delix/tasks/`, "
           "worktree `.delix/report.md`.", ""]
    if not data["cards"]:
        out += ["**No cards.** `docs/delix/STATE.json` or `docs/delix/tasks/` is missing or empty. "
                "Start with `/delixcrew:start <request>`, create cards with `/delixcrew:dispatch`.", ""]
        out += verifications_table(data.get("verifications"))
        out += git_sections(data)
        return "\n".join(one_line(x) for x in out)
    count = {}
    for s in data["cards"]:
        count[s["status"]] = count.get(s["status"], 0) + 1
    summary = " · ".join(f"{k} {v}" for k, v in sorted(count.items()))
    out.append(f"Cards {len(data['cards'])}: {summary} · worktrees {data['worktree_count']}")
    out.append("")
    out.append("| wave | card | role | tier | status | rounds | PR | cost | last report | pending gate |")
    out.append("|---|---|---|---|---|---|---|---|---|---|")
    for s in data["cards"]:
        pr = f"#{s['pr']}" if s["pr"] else "-"
        cost = f"${s['cost_usd']:.2f}" if isinstance(s["cost_usd"], (int, float)) else "not measured"
        report = "-"
        if s["report_status"] or s["report_summary"]:
            report = " · ".join(x for x in (s["report_status"], s["report_summary"]) if x)
        elif s["worktree"]:
            report = "no report (worktree open)"
        gate = " ".join(s["gates"]) or "-"
        out.append(f"| {s['wave'] if s['wave'] is not None else '-'} | {s['id']} | {s['role']} | {s['tier']} | "
                   f"{s['status']} | {s['rounds']} | {pr} | {cost} | {report} | {gate} |")
    pending = [f"{s['id']} ({', '.join(s['gates'])})" for s in data["cards"] if s["gates"]]
    out.append("")
    out.append("**Pending gates:** " + ("; ".join(pending) if pending else "none") + "  ")
    out.append("🔐 = Tier 3, interactive session + security approval · merge = gate 2, PR in review, a human merges.")
    out += verifications_table(data.get("verifications"))
    out += git_sections(data)
    return "\n".join(one_line(x) for x in out) + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--project", default=os.getcwd())
    ap.add_argument("--write", action="store_true", help="also write docs/delix/BOARD.md (default: stdout only)")
    ap.add_argument("--json", action="store_true", help="print raw data instead of the table")
    a = ap.parse_args()
    root = os.path.abspath(a.project)
    data = collect(root)
    if a.json:
        print(json.dumps(data, ensure_ascii=False, indent=1))
        return
    text = table(data)
    print(text, end="")
    delix = os.path.join(root, "docs", "delix")
    if a.write and os.path.isdir(delix):
        board = os.path.join(delix, "BOARD.md")
        with open(board, "w", encoding="utf-8") as f:
            f.write(text)
        print(f"\n(BOARD written: {os.path.relpath(board, root)})")


if __name__ == "__main__":
    main()
