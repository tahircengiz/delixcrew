#!/usr/bin/env bash
# T088, Spec I REQ-1 (skill side), REQ-3, REQ-4, REQ-5, REQ-6, REQ-8: the lead check in dispatch, review and close,
# the implementer's DELIX first line, session_id and the next card in dispatch, the fix round to the card session and
# the archive at gate 2 in review, the stays-open line of close, and job B's add findings in dispatch.
# Run: bash tests/lead_flow_tests.sh
# has() compares " ".join(text.split()) with " ".join(needle.split()), so a line wrap cannot break a match. The file
# is ASCII: a non-ASCII character is written \uXXXX inside a Python string.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
python3 - "$ROOT" <<'PY'
import sys

root = sys.argv[1]
fail = 0


def norm(s):
    return " ".join(s.split())


def text(path):
    with open(root + "/" + path, encoding="utf-8") as f:
        return norm(f.read())


def report(ok, label):
    global fail
    if not ok:
        fail = 1
    print(("\u2714 " if ok else "\u2718 ") + label)


def has(path, s, n=1):
    c = text(path).count(norm(s))
    report(c >= n, "%s has %d (want %d+): %s" % (path, c, n, s))


def lacks(path, s):
    c = text(path).count(norm(s))
    report(c == 0, "%s has %d (want 0): %s" % (path, c, s))


def once(path, s):
    c = text(path).count(norm(s))
    report(c == 1, "%s has %d (want 1): %s" % (path, c, s))


D = "plugins/delixcrew/skills/dispatch/SKILL.md"
R = "plugins/delixcrew/skills/review/SKILL.md"
C = "plugins/delixcrew/skills/close/SKILL.md"
I = "plugins/delixcrew/skills/implement/SKILL.md"

# REQ-1, REQ-6: the same lead check (LC) in dispatch, review and close.
for p in (D, R, C):
    once(p, "## 0. Lead check (Spec I REQ-1, REQ-6)")
    has(p, "scripts/lead.py\" check --session <id> --title '<title>'")
    has(p, "set_pinned(\"self\", true)")
    has(p, "Lead check: skipped (terminal)")
    has(p, "write no file, show the script's stderr line to the user as it is, and stop")
    has(p, "write each `'` in it as `'\\''`")

# REQ-3: the implementer's last message starts with the DELIX line.
has(I, "Your last message starts with the line `DELIX T<nnn> <STATUS> PR #<n>`")
has(I, "without a PR it ends `PR none`")
lacks(I, "Your last message: the report summary + the PR number")

# REQ-3, REQ-5, REQ-8 in dispatch; K583: the title rule stays.
has(D, "`lead.auto_open` = `{\"waves\": [<wave no>, \u2026], \"session\": \"<this session's id>\", "
       "\"at\": \"<ISO-8601 Z>\"}`")
has(D, "`list_sessions` with `{\"linked\": true}`")
has(D, "never from the note's text")
has(D, "fewer `in_progress`, `in_review` and `fixing` cards than `delix.json.max_parallel`")
has(D, "`initiation: user_asked`, `use_worktree: true`, `context: fresh`")
has(D, "Tier 3, or `start_session` refused")
has(D, "`STATE.json.cards.<T>.session_id`")
for label in ("**What changes:**", "**Example:**", "**If we leave it out:**", "**My pick:**"):
    has(D, label)
has(D, "at most once per spec")
has(D, "only P0 `add`s go into a package")
has(D, "<project> | Lead \u2022 <topic>")

# REQ-3, REQ-4, REQ-5 in review; the terminal path of the old line stays.
has(R, "`unarchive_session`")
has(R, "I will archive the session")
has(R, "reason: \"delix T<nnn> merged <sha7>\"")
has(R, "`archived_at`")
has(R, "never after `escalated`")
has(R, "do not retry")
has(R, "whatever the archive result")
has(R, "Never call `archive_session` with `self`")
has(R, "In a terminal, as before: if a dependent wave exists, open the next wave with `/delixcrew:dispatch` step 4.")
lacks(R, "If a dependent wave exists")

# REQ-6 in close.
has(C, "The lead session stays open; when the project is finished, unpin it and archive it yourself.")
has(C, "Never call `archive_session` with `self`")

# T098, Spec J REQ-6: dispatch step 4 in a terminal and the review fix round start scripts/run_card.py.
has(D, "scripts/run_card.py")
has(D, "run_in_background: true")
has(D, "after the user's yes in this chat")
has(D, "worktree add .claude/worktrees/delix-T<nnn> -b worktree-delix-T<nnn> <default_branch>")
has(D, "never run a second `worktree add`")
has(D, "`cards.<T>.session_id` stays `null` in a terminal")
has(D, "`cards.<T>.cost_usd`")
has(D, "Never start an `in_progress` card again without the user's yes in this chat")
has(D, "Every card record also gets `tier`, the card's tier as the integer 1, 2 or 3")
has(R, "scripts/run_card.py")
has(R, "`run_card.py` exits 4")
has(R, "covers the fix rounds up to `max_review_rounds`")
has(R, "set `STATE.json.cards.<T>.tier` to 3")
has(R, "${TMPDIR:-/tmp}")

# Spec J REQ-7: the lead's shell stays in the main checkout; a `( cd ... )` subshell is allowed.
import re
for p in (D, R):
    lacks(p, "cwd = worktree")
    lacks(p, "run `cd` +")
    lacks(p, "claude -p --worktree")
    top = [s for s in re.findall(r"`([^`]*)`", text(p)) if s.lstrip().startswith("cd ")]
    report(not top, "%s has %d (want 0) backtick commands starting with cd" % (p, len(top)))

# Spec J REQ-8: the K575 sentence names the launcher; the old "as before" sentence is gone (EN and TR).
has("README.md", "the lead starts Tier 1\u20132 cards itself in the background with `scripts/run_card.py`")
has("README.tr.md", "lead Tier 1\u20132 kartlar\u0131 `scripts/run_card.py` ile arka planda kendisi ba\u015flat\u0131r")
for p in ("README.md", "site/usage.html"):
    lacks(p, "the flow is as before")
for p in ("README.tr.md", "site/tr/usage.html"):
    lacks(p, "ak\u0131\u015f eskisi gibidir")

print("ALL PASSED" if not fail else "FAILED")
sys.exit(fail)
PY
