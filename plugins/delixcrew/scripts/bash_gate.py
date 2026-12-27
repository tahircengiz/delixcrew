#!/usr/bin/env python3
"""PreToolUse (Bash): a call that cannot be read is denied; reviewer roles may run only read-only commands; in the
implementer worktree, gitleaks runs
before commit, shell writes to protected paths are blocked, a push goes only to the card's own branch on origin,
`gh pr merge` is denied, and git commands that write refs or remotes are denied."""
import os
import re
import shutil
import subprocess
import sys
import time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import (CONFIG_DENY, GIT_DENY, REVIEWERS, CardUnknown, deny, find_call_card, gate_config, git,  # noqa: E402
                    git_budget, matches, read_input)

START = time.monotonic()
g = read_input()
cmd = ((g.get("tool_input") or {}).get("command") or "").strip()
agent = (g.get("agent_type") or "").strip()
cwd = g.get("cwd") or os.getcwd()

# REQ-7: known feedback send paths, in every session (before the card and agent_type checks); known paths only (K77)
FEEDBACK_DENY = "delixcrew: feedback is sent only by the user from their own terminal"
# (a) and (b) skip a heredoc body only when the whole command is exactly one capture call (allowlist):
# `python3 <path>/feedback.py add <<'DELIM'` (quoted delimiter: no expansion), body, `DELIM` as the last line.
# The path is literal (no `$`, nothing the shell expands); each path part is one repeated character class, so a
# failing fullmatch cannot backtrack exponentially (ReDoS). Any other shape is checked as full text.
_QPATH = r"\"(?!-)(?:[^\"\n$`\\]*/)?feedback\.py\""
_PATH = r"(?!-)(?:[^\s'\"$`\\;&|<>(){}#*?\[\]~^]*/)?feedback\.py"
ADD_HEREDOC = re.compile(r"(python3[ \t]+(?:" + _QPATH + "|" + _PATH + r")[ \t]+add[ \t]+<<(['\"])([A-Za-z_][\w.-]*)\2)"
                         r"\n(.*)\n\3", re.S)
# The same shape for exactly one `python3 <path>/triage.py record <n> <<'DELIM'` call.
_TQPATH = r"\"(?!-)(?:[^\"\n$`\\]*/)?triage\.py\""
_TPATH = r"(?!-)(?:[^\s'\"$`\\;&|<>(){}#*?\[\]~^]*/)?triage\.py"
RECORD_HEREDOC = re.compile(r"(python3[ \t]+(?:" + _TQPATH + "|" + _TPATH + r")[ \t]+record[ \t]+\d+[ \t]+<<(['\"])"
                            r"([A-Za-z_][\w.-]*)\2)\n(.*)\n\3", re.S)
# REQ-5 (K202, K211b): exactly one `cat >|>> <path> <<'DELIM'` call. The path is one repeated class (the _PATH
# exclusions, no optional directory group: ReDoS); `<<-` and an unquoted delimiter do not match. Group numbers match
# ADD_HEREDOC (1 header, 2 quote, 3 delimiter, 4 body). Matched against the raw command with only trailing newlines
# removed, so a delimiter line ending in `\r` or a space never matches (fail closed).
_CPATH = r"(?!-)[^\s'\"$`\\;&|<>(){}#*?\[\]~^]+"
CAT_HEREDOC = re.compile(r"(cat[ \t]+>>?[ \t]*" + _CPATH + r"[ \t]+<<(['\"])([A-Za-z_][\w.-]*)\2)\n(.*)\n\3", re.S)
# REQ-3 (#36, K182, K187): no path starts with `-` (`python3 -ic<dir>/feedback.py` runs the body as code).
# REQ-5 (K202, K204): one match of ADD_HEREDOC, RECORD_HEREDOC or CAT_HEREDOC without an early delimiter limits
# every rule below to its first line, except trust (c) and the protected-path redirect check (full text).
_raw = (g.get("tool_input") or {}).get("command") or ""
cm = CAT_HEREDOC.fullmatch(_raw.rstrip("\n"))
if cm and ".claude/delixcrew/" in cm.group(1).casefold():
    cm = None  # REQ-5: a path into the plugin's own record dirs gets no exemption (the delimiter cannot hold `/`)
m = ADD_HEREDOC.fullmatch(cmd.strip()) or RECORD_HEREDOC.fullmatch(cmd.strip()) or cm
checked = m.group(1) if m and m.group(3) not in m.group(4).split("\n") else cmd
if re.search(r"\bfeedback\.py['\"]?(?:\s*,\s*|\s+)(?:-\S+\s+)*['\"]?send\b", checked) or (
        re.search(r"\bfeedback\.py\b", checked) and re.search(r"\b(script|expect|unbuffer)\b|\bpty\.spawn\b", checked)):
    deny(FEEDBACK_DENY)
# T116: a gh api command that names issues passes only when the whole command is one plain read (an allowlist):
# `gh api`, one literal path under repos/ or search/, options that cannot change the method or add a body, then at most
# `2>&1` or `2>/dev/null` and one pipe into head or tail. Any other shape is denied: a variable, a substitution, a
# backslash, a second command, an unknown option. Each repeated part is one character class, or begins with blanks and
# then differs from what may follow within a fixed prefix; tests/gh_api_read_tests.sh measures the growth (ReDoS).
_SP = r"[ \t]+"
_URL = r"/?(?:repos|search)/(?!\S*://)"  # with `://` in it gh takes the path for a full URL
_ENDPOINT = (r"(?:" + _URL + r"(?:[A-Za-z0-9_./:@%+=,-]|\{(?:owner|repo)\})+|'" + _URL + r"[^'\s]*'|"
             r"\"" + _URL + r"[^\"\s$`\\!]*\")")
_VALUE = r"(?:'[^']*'|\"[^\"$`\\!]*\"|[A-Za-z0-9_.][A-Za-z0-9_./:@%+=,-]*)"
_HEADER = r"(?:Accept|X-GitHub-Api-Version):[A-Za-z0-9 _.,;=/+*-]*"
_FLAG = (r"(?:--paginate|--slurp|--silent|--include|-i|(?:--jq|-q|--template|-t)(?:=|" + _SP + r")" + _VALUE +
         r"|(?:--header|-H)(?:=|" + _SP + r")(?:'" + _HEADER + r"'|\"" + _HEADER + r"\")"
         r"|(?:--method(?:=|" + _SP + r")|-X(?:=|" + _SP + r")?)(?:GET|get)|--cache(?:=|" + _SP + r")[0-9]+[smh])")
GH_API_READ = re.compile(r"gh" + _SP + r"api(?:" + _SP + _FLAG + r")*" + _SP + _ENDPOINT + r"(?:" + _SP + _FLAG + r")*"
                         r"(?:" + _SP + r"2>(?:&1|[ \t]*/dev/null))?"
                         r"(?:[ \t]*\|[ \t]*(?:head|tail)(?:" + _SP + r"-(?:[nc][ \t]*)?[0-9]+)?)?")
api_read = GH_API_READ.fullmatch(_raw.strip(" \t\n"))
ISSUES_DENY = (FEEDBACK_DENY + "; a gh api command that names issues passes only as one plain read, for example: "
               "gh api repos/<owner>/<repo>/issues --jq '<filter>'")
gh_i = re.search(r"\bgh\s+issue\s+(create|new|comment|edit)\b", checked)
if gh_i or (not api_read and re.search(r"\bgh\s+api\b", checked) and re.search(r"\bissues\b", checked)):
    msg = FEEDBACK_DENY if gh_i else ISSUES_DENY
    if "delixcrew" in checked.lower():
        deny(msg)
    try:
        remotes = subprocess.run(["git", "-C", cwd, "remote", "-v"], capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError):
        remotes = ""
    if re.search(r"[/:]tahircengiz/delixcrew(\.git)?/?\s", remotes, re.I):
        deny(msg)

# REQ-7 (0.6.0): known triage write paths, in every session; (a)/(b) unconditional, (c)/(d) only for delixcrew (K125)
TRIAGE_DENY = "delixcrew: triage decisions are applied only by the user from their own terminal"
REPO_DENY = "delixcrew: writes to the delixcrew GitHub repository (settings, rulesets, security) run only from the user's own terminal"
# (a)-(d) see `checked` from the feedback block: the first line of one allowed heredoc call (ADD_HEREDOC,
# RECORD_HEREDOC or CAT_HEREDOC, K204), otherwise the full text.
tchecked = checked
if re.search(r"\btriage\.py['\"]?\s+(?:-\S+\s+)*['\"]?apply\b", tchecked) or (
        re.search(r"\btriage\.py\b", tchecked) and re.search(r"\b(script|expect|unbuffer)\b|\bpty\.spawn\b", tchecked)):
    deny(TRIAGE_DENY)
# (d) write flags: -f/-F (also attached, `-fq=x`), --field, --raw-field, --input, -X/--method other than GET
GH_API_WRITE = re.compile(r"\bgraphql\b|(?:^|\s)['\"]?(?:-i*[fF]|--(?:field|raw-field|input)\b)")
GH_API_METHOD = re.compile(r"(?:^|\s)['\"]?(?:-i*X|--method\b)[\s=]*['\"]?([A-Za-z]*)")
gh_c = re.search(r"\bgh\s+issue\s+(close|reopen|lock|unlock|delete|transfer|pin|unpin|develop)\b|\bgh\s+label\b", checked)
if gh_c or (re.search(r"\bgh\s+api\b", checked) and (GH_API_WRITE.search(checked)
                                                  or any(v.upper() != "GET" for v in GH_API_METHOD.findall(checked)))):
    # REQ-6 (K205): same deny condition; a gh api write naming none of issues/labels/graphql is a repo settings write
    msg = TRIAGE_DENY if gh_c or re.search(r"\b(?:issues|labels|graphql)\b", checked) else REPO_DENY
    if "delixcrew" in checked.lower():
        deny(msg)
    try:
        remotes = subprocess.run(["git", "-C", cwd, "remote", "-v"], capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError):
        remotes = ""
    if re.search(r"[/:]tahircengiz/delixcrew(\.git)?/?\s", remotes, re.I):
        deny(msg)

# REQ-4 (K200, K210): the Stop gate approval, in every session, unconditional (like feedback (a)/(b)).
# (a) and (b) see `checked`; (c) sees the full text, so no heredoc exemption reaches it.
TRUST_DENY = "delixcrew: Stop gate commands are approved only by the user from their own terminal"
if (re.search(r"\btrust\.py\b", checked) and (re.search(r"\ballow\b", checked) or re.search(
        r"\b(?:script|expect|unbuffer|openpty|tmux|screen|socat|zpty)\b|\bpty\.(?:spawn|fork)\b", checked))) \
        or "delixcrew/trust.json" in cmd.casefold():
    deny(TRUST_DENY)

DEEP_DENY = ("delixcrew: the command nests quotes or substitutions deeper than this hook reads; split it or put the "
             "text in a file, then run the command again")


_MARKS = re.compile(r"['\"\\,\[\]<>{}`(#]|[^\S \t\n]")  # R-W1: where the quote-blind view and bash's argv can differ
_SPLIT = re.compile(r"[\s;&|(){}`'\"\\,\[\]<>]+")
_RUN = re.compile(r"[^ \t\n;&|()<>'\"\\`$#]+")  # R-W1: characters bash adds to a word as they are
_DQRUN = re.compile(r"[^\"\\$`]+")  # the same inside double quotes
_HDRUN = re.compile(r"[^\\$`]+")  # the same in a heredoc body whose delimiter has no quote
_BQRUN = re.compile(r"[^`\\]+")  # the same inside `...`
_OP = re.compile(r"&>>?|[<>]+(?:&-?|\|)?")  # a redirection operator (the `op` group of T047's tokenizer)
_ANSI = re.compile(r"\$'((?:[^'\\]|\\.)*)'", re.S)  # R-W10: in $'...' a backslash escapes the next character
_ESC = re.compile(r"\\([\\'\"?])")  # the escapes of $'...' that the value keeps as one character
_QR = re.compile(r"\\(.)|'([^']*)'|\"((?:[^\"\\]|\\.)*)\"", re.S)  # R-H1: quote removal of a heredoc delimiter
_DQ = re.compile(r"\\([\\\"$`]|\n)")  # inside double quotes a backslash escapes only these
_CODE = re.compile(r"[ \t;&|(){}\n\r`'\"\\]")  # a quoted token with one of these may be code (`sh -c "..."`, `$(...)`)


class _Open(Exception):
    """R-W3: a quote or a backtick that is never closed, at index args[0] of the text being read."""


def delim(raw):
    """R-H1: a heredoc delimiter word as bash reads it: (its text with quotes removed and nothing expanded, whether a
    part of it is quoted). A backslash-newline vanishes and quotes nothing."""
    q = []

    def unq(x):
        if x.group(1) == "\n":
            return ""
        q.append(x)
        if x.group(3) is None:
            return x.group(1) if x.group(2) is None else x.group(2)
        return _DQ.sub(lambda y: "" if y.group(1) == "\n" else y.group(1), x.group(3))
    return _QR.sub(unq, raw), bool(q)


def gitword(t):
    """R-W4: True for a token that names git (`git`, `/usr/bin/git`, `git-push`), casefolded."""
    t = t.casefold().rsplit("/", 1)[-1]
    return t == "git" or t.startswith("git-")


def lead(toks):
    """R-W5: the index of the first token that is not a leading global option or its value (R-P2: -C, -c, ...)."""
    j = 0
    while j < len(toks) and toks[j].startswith("-"):
        j += 2 if toks[j] in GIT_ARG_OPTS else 1
    return j


def bash_argv(text):
    """R-W1 (T048): the argv bash builds from `text`, as segments of tokens, read in one pass the way bash reads it.
    A word is made of parts: characters, a quoted string (a quote pairs with the next one of its kind; in double
    quotes a backslash escapes only \\ " $ ` and a newline), an escaped character (a backslash-newline, or a lone
    backslash at the end, vanishes), and R-W10 `$'...'` (a backslash escapes the next character) and `$"..."`.
    R-W7: the commands of `$(...)` and `...` are segments of their own wherever the substitution stands (in double
    quotes, in a redirection target, in a heredoc body); its output counts as no text, so `"$(true)"git` is the word
    `git` and an unquoted word of substitutions only is no argument. `$(...)` ends at the `)` that closes it outside
    quotes and comments; `...` ends at the first backtick no backslash escapes, and its text is read on its own.
    R-W8: a `#` starts a comment only where no part of a word has been read; the comment ends at a newline. An
    unquoted `<` or `>` starts a redirection: operator, file descriptor number and target word are no arguments.
    R-H1: `<<` and `<<-` take a delimiter word (`delim`); the body starts after the next newline and ends at a line
    equal to the delimiter (`<<-` strips leading tabs; with no quote in the delimiter a backslash-newline joins lines
    first and the body's substitutions run). R-W9: an unquoted `{` or `}` as the first word of a command is a
    reserved word, no argument. R-W2: a quoted token that holds a blank, a separator or a quote, and every heredoc
    body, is read again the same way (`sh -c "..."`, `bash <<EOF`); each such text is shorter than its source, so
    the recursion ends. Returns (segments, tail): R-W3, the tail is the text from a quote or a backtick that is never
    closed, and the tails of the heredoc bodies that have one (the text after a body is read as commands)."""
    segs, hdt = [], []

    def bq(s, i, indq):  # `...` from index i: read as a text of its own, as bash does
        out, j, n = [], i + 1, len(s)
        while True:
            m = _BQRUN.match(s, j)
            if m:
                out.append(m.group())
                j = m.end()
            if j >= n or (s[j] == "\\" and j + 1 >= n):
                raise _Open(i)
            if s[j] == "`":
                segs.extend(bash_argv("".join(out))[0])
                return j + 1
            c = s[j + 1]
            out.append(c if c in "$`\\" or (indq and c == '"') else "\\" + c)
            j += 2

    def dq(s, i):  # "..." from index i; returns (index after the closing quote, value)
        out, j, n = [], i + 1, len(s)
        while True:
            m = _DQRUN.match(s, j)
            if m:
                out.append(m.group())
                j = m.end()
            if j >= n:
                raise _Open(i)
            c = s[j]
            if c == '"':
                return j + 1, "".join(out)
            if c == "`":
                j = bq(s, j, True)
            elif s.startswith("$(", j):
                j = cmds(s, j + 2, True)
            elif c == "$":
                out.append(c)
                j += 1
            elif j + 1 >= n:
                raise _Open(i)
            else:
                c = s[j + 1]
                if c != "\n":
                    out.append(c if c in '\\"$`' else "\\" + c)
                j += 2

    def hd(b):  # the body of a heredoc whose delimiter has no quote: its substitutions run, quotes are characters
        out, j, n = [], 0, len(b)
        try:
            while j < n:
                m = _HDRUN.match(b, j)
                if m:
                    out.append(m.group())
                    j = m.end()
                elif b[j] == "`":
                    j = bq(b, j, False)
                elif b.startswith("$(", j):
                    j = cmds(b, j + 2, True)
                elif b[j] == "$" or j + 1 >= n or b[j + 1] not in "\\$`":
                    out.append(b[j])
                    j += 1
                else:
                    out.append(b[j + 1])
                    j += 2
        except _Open as e:
            out.append(b[e.args[0]:])
        return "".join(out)

    def bodies(s, i, pend):  # the heredoc bodies that start at index i, in order; returns the index after them
        n = len(s)
        for d, quoted, strip in pend:
            lines = []
            while i < n:
                e = s.find("\n", i)
                e = n if e < 0 else e
                line, more = s[i:e], []
                while not quoted and e < n and (len(line) - len(line.rstrip("\\"))) % 2:  # a backslash-newline
                    more.append(line[:-1])
                    i = e + 1
                    e = s.find("\n", i)
                    e = n if e < 0 else e
                    line = s[i:e]
                line = "".join(more) + line
                i = e + 1
                if strip:
                    line = line.lstrip("\t")
                if line == d:
                    break
                lines.append(line + "\n")
            i = min(i, n)
            more, t = bash_argv("".join(lines) if quoted else hd("".join(lines)))
            segs.extend(more)
            if t:  # R-W3: the tail of this body only; the text after the body is read as commands
                hdt.append(t)
        return i

    def cmds(s, i, sub):  # a command list from index i, up to the `)` that closes `$(` when `sub` is true
        n, toks, parts, pend = len(s), [], [], []
        skip, nest, wbeg = False, 0, i

        def flush(cut=False, op=False):
            nonlocal skip
            if parts:
                w, q = "".join(v for _, v in parts), any(f for f, _ in parts)
                del parts[:]
                if q and _CODE.search(w):
                    segs.extend(bash_argv(w)[0])
                if skip:
                    if skip is not True:
                        pend.append(delim(s[wbeg:i]) + (skip == "<<-",))
                elif (op or not w) and not q and not w.strip("0123456789"):
                    pass  # a file descriptor before `>`, or an unquoted word of substitutions only
                elif q or toks or w not in ("{", "}"):
                    toks.append(w)
                skip = False
            if cut:
                skip = False
                segs.append(toks[:])
                del toks[:]

        try:
            while i < n:
                if not parts:
                    wbeg = i
                m = _RUN.match(s, i)
                if m:
                    parts.append((False, m.group()))
                    i = m.end()
                    continue
                c = s[i]
                if c in " \t":
                    flush()
                    i += 1
                elif c == "\n":
                    flush(True)
                    i += 1
                    if pend:
                        i = bodies(s, i, pend)
                        del pend[:]
                elif s.startswith(("<(", ">("), i) or (c == "(" and parts == [(False, "=")]):  # zsh has `=(...)` too
                    if c == "(":
                        del parts[:]
                    i = cmds(s, i + (1 if c == "(" else 2), True)
                    parts.append((True, ""))  # a process substitution: its file name is no text, but it is an argument
                elif c in "<>" or s.startswith("&>", i):
                    v = _OP.match(s, i).group()
                    flush(op=True)
                    i += len(v)
                    skip = not v.endswith("-")
                    if v == "<<":
                        skip = "<<-" if s.startswith("-", i) else "<<"
                        i += skip == "<<-"
                elif c in ";&|()":
                    flush(True)
                    i += 1
                    if c == "(":
                        nest += 1
                    elif c == ")" and sub and not nest:
                        return i
                    elif c == ")":
                        nest -= nest > 0
                elif c == "'":
                    j = s.find("'", i + 1)
                    if j < 0:
                        raise _Open(i)
                    parts.append((True, s[i + 1:j]))
                    i = j + 1
                elif c == '"':
                    i, v = dq(s, i)
                    parts.append((True, v))
                elif c == "`":
                    i = bq(s, i, False)
                    parts.append((False, ""))
                elif s.startswith("$(", i):
                    i = cmds(s, i + 2, True)
                    parts.append((False, ""))
                elif s.startswith("$'", i):
                    m = _ANSI.match(s, i)
                    if not m:
                        raise _Open(i + 1)
                    parts.append((True, _ESC.sub(r"\1", m.group(1))))
                    i = m.end()
                elif c == "$":
                    if not s.startswith('$"', i):
                        parts.append((False, c))
                    i += 1
                elif c == "#" and not parts:
                    j = s.find("\n", i)
                    i = n if j < 0 else j
                elif c == "#":
                    parts.append((False, c))
                    i += 1
                else:  # a backslash: escapes the next character; a backslash-newline, or one at the end, vanishes
                    if i + 1 < n and s[i + 1] != "\n":
                        parts.append((True, s[i + 1]))
                    i += 2
        except _Open:
            flush(True)
            raise
        flush(True)
        return n

    try:
        cmds(text, 0, False)
    except _Open as e:
        hdt.insert(0, text[e.args[0]:])
    return segs, "\n".join(hdt)


def words(text, top=False):
    """R-P1: one token list per segment. Quotes and backslashes removed; a redirection token is dropped, and when it
    is only the operator, the next token too. R-W1: when the text holds a quote, a backslash, `,`, `[`, `]`, `{`,
    `}`, `<` or `>`, the segments of `bash_argv` follow, so a rule reads both views. R-W3: `top` is the command
    itself."""
    segs = []
    for seg in re.split(r"[;&|(){}\n\r`]", text.translate({34: None, 39: None, 92: None})):
        toks, skip = [], False
        for t in re.split(r"[\s,\[\]]+", seg):
            if not t:
                continue
            if skip:
                skip = False
                continue
            rest = t.lstrip("0123456789")
            if rest[:1] in ("<", ">"):
                skip = not rest.strip("<>")
                continue
            toks.append(t)
        segs.append(toks)
    if _MARKS.search(text):
        try:
            more, rest = bash_argv(text)
        except RecursionError:
            deny(DEEP_DENY)  # R-W6: a crash is no decision
        segs += more
        tail = rest.replace("\\\n", "").translate({34: None, 39: None, 92: None})  # a backslash-newline vanishes
        if top and any(gitword(t) for t in _SPLIT.split(tail)):
            deny(QUOTE_DENY)  # R-W3: bash fails on a quote that is never closed, except in a heredoc body or a comment
    return segs


def gh_calls(segs):
    """The gh commands of `segs` as pairs (group, subcommand) for the groups issue, label, pr and api;
    (group, "") for the group alone. gh takes options before the group and before the subcommand (`gh -R o/r pr
    merge`, `gh issue --title x create`), and the word after an option may be its value (`-R o/r`, `--repo o/r`; not
    after `-Ro/r` or `--repo=o/r`) or the next command word, so both readings count. One pass: a token is looked at
    once for each of at most five places it can stand in ("" is after `gh`, a group name is after that group)."""
    found = set()
    for toks in segs:
        here, value = set(), set()  # the places this token can be the command word of, or the value of an option in
        for t in toks:
            nxt, opts = set(value), set()
            for place in here:
                if t.startswith("-"):
                    nxt.add(place)
                    if "=" not in t and (len(t) == 2 or t.startswith("--")):
                        opts.add(place)
                elif place:
                    found.add((place, t))
                elif t in ("issue", "label", "pr", "api"):
                    found.add((t, ""))
                    nxt.add(t)
            if t == "gh" or t.endswith("/gh"):
                nxt.add("")
            here, value = nxt, opts
    return found


# The feedback and triage rules above for a gh command with options before its command words, in every session and only
# for delixcrew. It reads bash's words, not the quote-blind view, in which a title such as "[gh] label" is a command.
if re.search(r"\bgh\b", checked) and re.search(r"\b(?:issue|label|api)\b", checked):
    try:
        remotes = subprocess.run(["git", "-C", cwd, "remote", "-v"], capture_output=True, text=True, errors="replace",
                                 timeout=5).stdout
    except (OSError, subprocess.SubprocessError):
        remotes = ""
    if "delixcrew" in checked.lower() or re.search(r"[/:]tahircengiz/delixcrew(\.git)?/?\s", remotes, re.I):
        try:
            calls = gh_calls(bash_argv(checked)[0])
        except RecursionError:
            deny(DEEP_DENY)
        subs = {x for group, x in calls if group == "issue"}
        api = ("api", "") in calls
        if subs & {"create", "new", "comment", "edit"}:
            deny(FEEDBACK_DENY)
        if api and not api_read and re.search(r"\bissues\b", checked):
            deny(ISSUES_DENY)
        if ("label", "") in calls or subs & {"close", "reopen", "lock", "unlock", "delete", "transfer", "pin", "unpin",
                                             "develop"}:
            deny(TRIAGE_DENY)
        if api and (GH_API_WRITE.search(checked) or any(v.upper() != "GET" for v in GH_API_METHOD.findall(checked))):
            deny(TRIAGE_DENY if re.search(r"\b(?:labels|graphql)\b", checked) else REPO_DENY)

# T118: the security role runs only what READS lists. The whole command is read, not its first word: plain words, quoted
# text that nothing expands, the operators | || && ; and a newline between commands, 2>&1 and a redirect to /dev/null.
# Every command needs an entry and every word that starts with "-" must be one of its options, also where it would be
# the value of the option before it; what is not listed is denied. The first pattern matches one token at a time and its
# parts are disjoint classes (ReDoS).
_TOK = re.compile(r"(?P<blank>[ \t]+)|(?P<op>&&|\|\|?|;|\n)|(?P<plain>[A-Za-z0-9_./:@%+=,^~*?-]+)|'(?P<sq>[^']*)'|"
                  r"\"(?P<dq>(?:[^\"\\$`]|\\[\s\S]|\$(?=[\"|) ?]))*)\"")
_NULL = re.compile(r"(?:2>&1|(?:[12]?>|&>)[ \t]*/dev/null)(?=[ \t\n;|]|\Z)")
_LINES = re.compile(r"(?:(?:[0-9]+|\$)(?:,(?:[0-9]+|\$))?p(?:;|\Z))+")  # the only sed scripts: print these lines
_REVS = re.compile(r"(?:(?:--all|--no-merges|--first-parent|-[0-9]+|-n|[A-Za-z0-9_][A-Za-z0-9_./^~@-]*)(?: +|\Z))+")
_DIFF = ("p u s w b a R m c z @ U G S M C n L @ --stat --numstat --shortstat --name-only --name-status --raw "
         "--summary --no-index --no-ext-diff --no-textconv --color --no-color --word-diff --color-moved --exit-code "
         "--quiet --check --cached --staged --merge-base --abbrev --no-abbrev --unified --function-context "
         "--minimal --patience --histogram --ignore-all-space --ignore-space-change --ignore-blank-lines "
         "--no-renames --find-renames --find-copies --find-copies-harder --diff-filter --ignore-submodules --patch "
         "--no-patch --text --full-index --pickaxe-regex --pickaxe-all --oneline --format --pretty --date --all "
         "--branches --tags --remotes --no-walk --decorate --no-decorate --reverse --follow --graph --merges "
         "--no-merges --first-parent --grep --author --since --until --after --before --max-count --skip "
         "--abbrev-commit --parents --topo-order --no-show-signature --notes --no-notes")
_GREP = ("--line-number --recursive --ignore-case --count --files-with-matches --files-without-match --only-matching "
         "--invert-match --word-regexp --fixed-strings --extended-regexp --perl-regexp --regexp --after-context "
         "--before-context --context --max-count --no-filename --with-filename --no-messages --text --color --version")
READS = {k: [set(p.split()) for p in v.split("@")] for k, v in {  # short options @ short ones with a value @ long ones
    "cat": "n b v e t A E T s @ @", "head": "q v @ n c @", "tail": "q v @ n c @", "wc": "l c m w L @ @",
    "ls": "1 a A d e F h l n r R S t u T @ @", "cut": "s @ b c d f @", "sort": "n r u f b h V g @ k t @",
    "uniq": "c d u i @ @", "tr": "c C d s @ @", "shasum": "b @ a @", "which": "a @ @", "sed": "n @ @",
    "jq": "r c e s n S j @ @",
    "find": "@ @ -name -iname -path -ipath -not -o -a -type -maxdepth -mindepth -size -newer -mtime -empty -print",
    "grep": "n r R i c l L h H o v w x E F P G s q a I @ e A B C m @ --include --exclude --exclude-dir " + _GREP,
    "rg": "n i l c o v w x F P N I H s S U a L u q p @ g t T e m A B C M E d r @ --files --hidden --max-columns "
          "--max-columns-preview --no-heading --heading --no-ignore --type --type-not --glob --iglob --pcre2 "
          "--max-depth --max-filesize --count-matches --no-line-number --smart-case --multiline --replace --stats "
          "--sort --no-config --json --trim " + _GREP,
    "gitleaks": "v h @ s c l @ --source --no-git --no-banner --redact --verbose --config --log-opts --no-color "
                "--exit-code --staged --log-level --ignore-gitleaks-allow --pipe --report-format --help --version",
    "semgrep": "q v @ e l f @ --config --quiet --metrics --disable-version-check --error --version --include --exclude "
               "--json --sarif --severity --lang --pattern --no-git-ignore --timeout --verbose",
    "trivy": "q @ f s @ --version --quiet --skip-db-update --skip-java-db-update --skip-check-update --offline-scan "
             "--scanners --severity --format --exit-code --ignore-unfixed --no-progress --skip-dirs --skip-files",
    "pip-audit": "@ r @ --version --disable-pip --no-deps", "osv-scanner": "@ @ --version --lockfile --format",
    "bandit": "r q v l i @ f x s t @ --version --severity-level --confidence-level",
    "git diff": _DIFF, "git log": _DIFF, "git show": _DIFF,
    "git status": "s b u z @ @ --short --branch --porcelain --ignored --untracked-files",
    "git ls-files": "s c o m d z @ @ --stage --cached --others --modified --deleted --exclude-standard --error-unmatch",
    "git ls-tree": "r l t d z @ @ --name-only --long --full-tree",
    "git rev-parse": "@ @ --short --verify --quiet --abbrev-ref --show-toplevel --git-dir --git-common-dir",
    "git grep": "n i l c L h H o v w E F P G q a W p I @ e A B C m @ --cached --untracked --no-index " + _GREP,
}.items()}
FIRST = {"gitleaks": {"detect", "dir", "git", "protect", "stdin", "version"}, "trivy": {"fs", "config", "version"},
         "semgrep": {"scan"}}  # the subcommand, always the first word
GLOBS = ("--include=", "--exclude=", "--exclude-dir=", "--glob=", "--iglob=")  # only here may an option hold a wildcard


def plain_commands(text):
    """T118: the commands of `text` as lists of words, or None when a part of it is not in the plain form."""
    out, word, i = [[]], None, 0
    while i < len(text):
        m = _NULL.match(text, i) if word is None else None
        if m:
            i = m.end()
            continue
        m = _TOK.match(text, i)
        if not m:
            return None
        i, kind, v = m.end(), m.lastgroup, m.group(m.lastgroup)
        if kind in ("blank", "op"):
            if word is not None:
                out[-1].append(word)
            word = None
            if kind == "op":
                if not out[-1] and v != "\n":
                    return None  # an operator needs a command before it
                out.append([])
            continue
        if kind == "plain":
            # what a shell may expand never makes a new option or a new first character: the word starts as written
            wild = re.search(r"[*?^~]", v)
            if word is None and v[0] in "=~^*?":
                return None
            head = (word or "") + (v[:wild.start()] if wild else "")
            if wild and (not head or (head[0] == "-" and "=" not in head)):
                return None
            v = re.sub(r"[*?^~]", "\0", v)  # reads_only sees that the shell may put file names here
        if kind == "dq":  # $? becomes a number, so it is marked too; an escaped one stays as text
            v = re.sub(r"\$\?|\\([\\\"$`]|\n)", lambda x: "\0" if x.group(1) is None else x.group(1).strip("\n"), v)
        word = (word or "") + v
    if word is not None:
        out[-1].append(word)
    return [c for c in out if c]


def bare_repo(path):
    """T118: True when git, started in `path`, would take a directory that holds the files of a git dir itself (a bare
    repository) before it finds a .git: a tree under review can carry one, and its config names programs. No tree can
    carry a .git."""
    d = os.path.realpath(os.path.join(cwd, path))
    while not os.path.lexists(os.path.join(d, ".git")):
        if os.path.lexists(os.path.join(d, "HEAD")) and any(
                os.path.lexists(os.path.join(d, x)) for x in ("objects", "commondir")):
            return True
        if os.path.dirname(d) == d:
            break
        d = os.path.dirname(d)
    return False


def reads_only(words):
    """T118: True when the command `words` is one that READS lists, with its options only."""
    name, args = words[0], words[1:]
    if name == "echo":
        return True
    if name == "python3":  # -I: without it python runs a pip.py of the directory it starts in
        return args[:5] == ["-I", "-m", "pip", "index", "versions"] and len(args) == 6 and args[5][:1] not in ("-", "")
    if name == "git":
        at = "."
        if args[:1] == ["-C"] and len(args) > 2:
            at, args = args[1], args[2:]
        name, args = "git " + (args[0] if args else ""), args[1:]
        # %G runs the program for signatures
        if "\0" in at or bare_repo(at) or any(re.search(r"%[-+ ]?G", a) for a in args):
            return False
    if name not in READS:
        return False
    flags, valued, longs = READS[name]
    rest = [a for a in args if a[:1] != "-" or a == "-"]
    for a in args:
        if a[:1] != "-" or a in ("-", "--"):  # "--" may be the value of an option: the words after it are read too
            continue
        if "\0" in a and not a.startswith(GLOBS):
            return False
        if name == "find":
            if a not in longs:
                return False
        elif a.startswith("--"):
            if a.partition("=")[0] not in longs:
                return False
        else:
            for c in a[1:]:
                if c in valued:
                    break
                if c not in flags and not c.isdigit():
                    return False
    if name in FIRST:
        if not args or (args[0] not in FIRST[name] and args not in (["--version"], ["--help"])):
            return False
        if name == "trivy" and os.path.lexists(os.path.join(cwd, "trivy.yaml")):
            return False  # trivy reads its options from it
        for a in args:
            opt, eq, v = a.partition("=")
            if opt == "--log-opts":  # gitleaks hands them to git log
                if not _REVS.fullmatch(v):
                    return False
                continue
            at = v if a[:2] == "--" else re.sub(r"\A=", "", a.partition("s")[2]) if a[:1] == "-" else a
            if "\0" in at or bare_repo(at):
                return False
    if name == "sed":
        return args[:1] == ["-n"] and len(args) > 1 and bool(_LINES.fullmatch(args[1]))
    if name == "uniq":
        return not rest  # its second file is written
    if name == "jq":
        return not rest or not re.search(r"\0|\b(?:env|ENV|import|include)\b", rest[0])
    if name == "pip-audit":  # without --disable-pip it installs the packages of the file, which runs their code
        return args == ["--version"] or (
            len(rest) == 1 and "\0" not in rest[0] and {"-r", "--disable-pip", "--no-deps"} <= set(args))
    if name == "osv-scanner":
        return bool(args) and not rest
    return True


if agent in REVIEWERS:
    if agent.endswith("security"):
        calls = plain_commands(_raw)
        if not calls or not all(reads_only(c) for c in calls):
            deny("delixcrew: role 'security' may run only read-only scanners and git read commands "
                 "(gitleaks, semgrep, pip-audit, trivy, git [-C <dir>] diff/log/show, rg/grep/cat), each in a plain "
                 "form: listed options only, patterns in single quotes, no variable, substitution, cd or redirect to a "
                 "file. Use Read, Grep or Glob for the rest.")
        sys.exit(0)
    deny(f"delixcrew: role '{agent}' is read-only; it cannot run Bash.")

shell = cwd  # the shell's directory; from here on cwd is the card worktree's root (T093)
git_budget(20)  # of the 60 s of the hook; the push and commit checks below need the rest
try:
    cwd, card = find_call_card(g, shell)
except CardUnknown as e:
    deny(GIT_DENY.format(e.args[0]))
git_budget(None)
if not g:  # T118: read_input gives {} for input it cannot parse; no rule above saw the command, in any session
    deny("delixcrew: the hook could not read this tool call, so none of its rules can be applied. Send the command "
         "again in a simpler form.")
if not card:
    sys.exit(0)


def git_place(d):
    """T093: [git dir, work tree root] of directory d as git names them, or [] when it cannot."""
    r = git(d, "rev-parse", "--absolute-git-dir", "--show-toplevel")
    return r.stdout.splitlines() if r is not None and r.returncode == 0 else []


# T093: the work tree a git command of the shell acts on: cwd, or below it a submodule, a repository or a worktree made
# inside; "" when git cannot name it or another repository names cwd as its work tree (a push and a commit then deny)
tree = cwd
if shell != cwd:
    here, root = git_place(shell), git_place(cwd)
    if len(here) != 2 or here[:1] != root[:1]:
        tree = here[1] if len(here) == 2 and here[1:] != root[1:] else ""

cfg = gate_config(cwd)
if cfg is None:  # Spec D REQ-2 (K346): missing, broken, not an object, or a path list that is not a list of str
    deny(CONFIG_DENY)
protected = cfg.get("protected_paths") or []

# writing to a protected path via shell redirect / cp / mv / tee. K374: the words the old check took (after `>` or `>>`
# and a blank); the word after any redirect operator (`>`, `>>`, `>|`, `&>`, `>&`, `N>`, `<>`, zsh `>!`, `>&|`; blanks
# or none, a backslash newline too) up to a blank, `;`, `&`, `|`, `<` or `>`, whole and split at `(`, `)` and backticks;
# and every word after cp, mv or tee in any letter case, up to `;`, `&` or `|` outside quotes, a one-level `$( )`,
# `<( )`, `>( )` or backtick substitution and a redirect operator (across lines), split as the old check split it (at
# blanks, `;`, `&`, `|`) and also at `<` and `>`, stripped of quotes, `(`, `)` and backticks. Each step is a disjoint
# class, a bounded repeat or a quote scan (ReDoS), and a substitution ends at its first `)` even inside quotes; each
# distinct target is matched once.
# T121: the text is read as it is and, with `_AWORDS`, without its backslash newlines, which bash drops also between the
# characters of an operator (K389); there a `$'...'` word ends at its first quote no backslash escapes (K390).
_LIST = (r"""[$<>]\([^()]*\)|`[^`]*`"""
         r"""|&?[<>]+[&|!]{0,2}|[^;&|\\'"]|\\[\s\S]|'[^']*'|"(?:[^"\\]|\\[\s\S])*"|['"\\]""")
_WORDS = re.compile(r"\b(?:cp|mv|tee)\b((?:" + _LIST + ")*)", re.I)
_AWORDS = re.compile(r"\b(?:cp|mv|tee)\b((?:\$'(?:[^'\\]|\\[\s\S])*'|" + _LIST + ")*)", re.I)
_REDIR = re.compile(r">[>|&!]{0,3}(?:\s|\\\n)*([^\s;&|<>]+)")
# An escaped pair stays, and so does a backslash newline before cp, mv or tee: it can end a comment. After `$$` (the
# process id) zsh reads `$'...'` as in `_joined`, bash a plain quote as in `_plain`.
_joined = re.sub(r"(\\\n(?!(?:cp|mv|tee)\b))|\\[\s\S]", lambda m: "" if m.group(1) else m.group(), cmd, flags=re.I)
_plain = re.sub(r"\\[\s\S]|\$\$(?!\()", lambda m: "0" if m.group() == "$$" else m.group(), _joined)
targets = []
for text, pattern in ((cmd, _WORDS), (_joined, _AWORDS), (_plain, _AWORDS)):
    targets += [m.group(1) for m in re.finditer(r">>?\s+([^\s;&|]+)", text)]
    targets += [p for m in _REDIR.finditer(text) for p in (m.group(1), *re.split(r"[()`]+", m.group(1)))]
    for m in pattern.finditer(text):
        targets += [w for w in re.split(r"[\s;&|]+", m.group(1)) if w]
        targets += [w.strip("()`'\"") for w in re.split(r"[\s<>;&|]+", m.group(1)) if w]
targets += [t[1:] for t in targets if t[:2] in ("$'", '$"')]  # these quote as '...' and "..." do
for t in dict.fromkeys(targets):
    target = t.strip("'\"")
    d = matches(target, protected, cwd)
    # T093: below the root from both directories (the command may start with cd ..); not a descriptor or an option
    if not d and shell != cwd and not target.isdigit() and not target.startswith("-"):
        d = matches(os.path.join(shell, target), protected, cwd)
    if d:
        deny(f"delixcrew: the command writes to a protected path ('{target}' ~ {d}). Tier 3 path; human approval required.")

# T041 (spec C section 6, K279): in the implementer worktree a push goes only to the card's own branch on origin,
# from a branch other than the default; `gh pr merge` is gate 2, the user's. A pattern check on words over the full
# text (no heredoc exemption), allowlist, fail closed. Every step is a character class or a token comparison
# (linear); command names compare casefolded (`GIT` and `GH` resolve on a case-insensitive file system).
PUSH_DENY = ("delixcrew: an implementer session pushes only its own card branch (git push [-u] origin <branch>); the "
             "default branch and every other push run from the user's own terminal")
MERGE_DENY = "delixcrew: gate 2 (merge) is the user's; an implementer session does not run gh pr merge"
REF_DENY = ("delixcrew: an implementer session does not write git refs or change remotes (update-ref, remote set-head, "
            "set-url, add, remove); those run from the user's own terminal")
ENC_DENY = ("delixcrew: a git setting or ref name holds a byte that is not UTF-8, which this hook cannot read; "
            "the command is denied until the user removes it from their own terminal")
QUOTE_DENY = ("delixcrew: a quote that is never closed stands in front of a git command, which this hook cannot read; "
              "close the quote or put the text in a file, then run the command again")
DIRS_DENY = ("delixcrew: the command names more than 16 directories, or a few of them very often, and this hook reads "
             "the git settings of each; split it, then run the parts in separate calls")
LINE_DENY = ("delixcrew: in an implementer session a push shares its line only with git add, status, diff, log, show "
             "and gh pr create, pipes only into tail or head and redirects only to /dev/null; run every other command "
             "in a separate call")
COMMIT_DENY = ("delixcrew: in an implementer session git commit runs in a call of its own, before the push; the "
               "secret scan before a push reads the commits that exist when the hook runs")
BASE_DENY = ("delixcrew: the secret scan before a push reads the commits from refs/remotes/origin/{0} to HEAD; that "
             "ref is missing, so run git fetch origin, then push again")
MERGES_DENY = ("delixcrew: the commits this push sends hold a merge commit or a root commit, whose own changes the "
               "secret scan does not read; rebase onto origin/{0}, then push again")
SUBMODULE_DENY = ("delixcrew: the commits this push sends add, change or remove a submodule, whose own commits the "
                  "secret scan does not read; the user pushes this branch from their own terminal")
GRAFTS_DENY = ("delixcrew: the git dir holds an info/grafts file, which changes the history the secret scan before a "
               "push reads; remove it, then push again")
REPLACE_DENY = ("delixcrew: the repository holds a replace ref, which changes the history the push reads; every "
                "worktree shares it, so the user removes it or pushes this branch from their own terminal")
GIT_ARG_OPTS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--config-env", "--attr-source",
                "--shallow-file"}  # R-P2: take the next token
GIT_FLAG_OPTS = {"-v", "--version", "-h", "--help", "-p", "--paginate", "-P", "--no-pager", "--no-replace-objects",
                 "--no-lazy-fetch", "--no-optional-locks", "--no-advice", "--bare", "--literal-pathspecs",
                 "--glob-pathspecs", "--noglob-pathspecs", "--icase-pathspecs", "--exec-path", "--html-path",
                 "--man-path", "--info-path"}  # R-P2a: no value; `--name=value` is one token; any other option denies
PUSH_OPTS = {"-u", "--set-upstream", "--force-with-lease"}
CONFIG_KEYS = ("alias.", "remote.", "push.", "url.", "include", "help.")  # R-P5, casefold prefixes
AUTOCORRECT_OFF = {"0", "false", "off", "no", "show", "never"}  # R-P4a: help.autocorrect values that run nothing
PUSH_PEERS = {"add", "commit", "status", "diff", "log", "show"}  # R-P3b: git commands a push may share a line with
LINE_REDIRS = (">/dev/null", "> /dev/null", "1>/dev/null", "1> /dev/null", "2>/dev/null", "2> /dev/null",
               "&>/dev/null", "&> /dev/null", "2>&1", "1>&2", ">&2")  # R-L1: the only redirections a push line may hold
_PLAIN = re.compile(r"[A-Za-z0-9_./:@%+=,-]+")  # R-L1: characters neither bash nor zsh expands in an unquoted word
_DQPLAIN = re.compile(r'"[^"$`\\]*"')  # R-L1: double quotes with no `$`, backtick or backslash: no expansion
_HDWORD = re.compile(r"[A-Za-z_][A-Za-z0-9_.-]*")  # R-L1: the quoted delimiter word of a heredoc on a push line
CONFIG_READS = {"--get", "--get-all", "--get-regexp", "--get-urlmatch", "--list", "-l", "get", "list"}
CONFIG_FLAGS = {"--global", "--system", "--local", "--worktree", "--includes", "--no-includes", "-z", "--null",
                "--name-only", "--show-origin", "--show-scope", "--show-names", "--bool", "--int", "--bool-or-int",
                "--bool-or-str", "--path", "--expiry-date", "--fixed-value"}  # R-C1: git config options with no value


def remote_writes(toks, k, n):
    """R-U2: True unless `git remote` has no subcommand or `show` / `get-url`, after any -v / --verbose. `k` is the
    index of the first token after `remote`, `n` the token count."""
    while k < n and toks[k] in ("-v", "--verbose"):
        k += 1
    return k < n and toks[k].casefold() not in ("show", "get-url")


def config_read(toks, k):
    """R-C1 (T049): True when the `git config` call whose first argument is toks[k] only reads. git 2.54 takes a
    subcommand only as that first argument and stops reading options at the first argument that is not an option, so
    a read counts only there: `get` or `list` at toks[k], or a CONFIG_READS option among the options from toks[k] on
    when each of the others is in CONFIG_FLAGS or is one `--name=value` token. Any other option may take the next
    argument as its value (`--comment --get`) or write, so it ends the exemption (fail closed)."""
    if toks[k:k + 1] in (["get"], ["list"]):
        return True
    read = False
    while k < len(toks) and toks[k].startswith("-"):
        if toks[k] in CONFIG_READS:
            read = True
        elif toks[k] not in CONFIG_FLAGS and not (toks[k].startswith("--") and "=" in toks[k]):
            return False
        k += 1
    return read


def git_split(v):
    """R-A1: the argv git builds from an alias value (split_cmdline in alias.c; measured with git 2.54): a run of
    space, tab, newline or carriage return ends an argument (leading or trailing, it gives an empty one); a quote pairs
    with the next one of its kind and is removed; a backslash outside single quotes escapes the next character. None
    for a quote that is never closed or a backslash at the end, which git refuses."""
    out, cur, q, i, n = [], [], "", 0, len(v)
    while i < n:
        c = v[i]
        if not q and c in " \t\n\r":
            out.append("".join(cur))
            cur = []
            while i < n and v[i] in " \t\n\r":
                i += 1
            continue
        if not q and c in "'\"":
            q = c
        elif c == q:
            q = ""
        elif c == "\\" and q != "'":
            if i + 1 >= n:
                return None
            i += 1
            cur.append(v[i])
        else:
            cur.append(c)
        i += 1
    return None if q else out + ["".join(cur)]


def git_text(*args, at=None):
    """R-U5: git(at or tree, *args); a byte that is not UTF-8 in its output denies with a message, it does not raise."""
    try:
        return git(at or tree or shell, *args)
    except UnicodeDecodeError:
        deny(ENC_DENY)


def git_unset(*args, at=None):
    """R-P3a: stdout of a config / symbolic-ref read; "" for exit 1 with empty stdout (not set). Any other result
    (no git, timeout, another exit code, exit 1 with output) denies."""
    r = git_text(*args, at=at)
    if r is None or r.returncode not in (0, 1) or (r.returncode == 1 and r.stdout):
        deny(PUSH_DENY)
    return r.stdout if r.returncode == 0 else ""


_branch = []


def push_branch():
    """R-P3: the current branch, read once per command; denies on a detached HEAD, a default branch name, a failed
    git call or a configured remote.origin.push."""
    if not _branch:
        r = git_text("symbolic-ref", "--quiet", "--short", "HEAD")
        b = r.stdout.strip() if r is not None and r.returncode == 0 else ""
        db = cfg.get("default_branch")
        if not b or (db is not None and not isinstance(db, str)):
            deny(PUSH_DENY)
        names = {"main", "master", db or "main"}
        oh = git_unset("symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD").strip()
        if oh:
            names.add(oh[len("origin/"):] if oh.startswith("origin/") else oh)
        if b.casefold() in {x.casefold() for x in names} or git_unset("config", "--get-all", "remote.origin.push"):
            deny(PUSH_DENY)
        _branch.append(b)
    return _branch[0]


_upstream = {}


def own_upstream(b):
    """User addition (2026-11-12): with push.default=upstream git sends the name `<b>` to its upstream branch
    (builtin/push.c, refspec_append_mapped), so the name form needs branch.<b>.merge unset or naming b itself. Read
    once per command: one git call per push segment could run past the hook timeout."""
    if b not in _upstream:
        _upstream[b] = set(git_unset("config", "--get-all", "branch." + b + ".merge").split()) <= {b, "refs/heads/" + b}
    return _upstream[b]


_dirs = []


def setting_dirs():
    """0.9.1: the directories whose git settings a command of the line may read: the card worktree's root, the shell's
    own repository and each directory the line names after cd, pushd, -C or --git-dir, from each one before it."""
    if not _dirs:
        names = []  # (name, whether --git-dir names it) in the order of the line: `cd a && cd a` is two steps
        for toks in segs:
            for x, t in enumerate(toks):
                if t.casefold() in ("cd", "chdir", "pushd"):  # the first word that is no option; none is the home
                    x += 1
                    while x < len(toks) and toks[x].startswith("-"):
                        x += 1
                    names.append((toks[x] if x < len(toks) else "~", False))
                elif t in ("-C", "--git-dir") and x + 1 < len(toks):
                    names.append((toks[x + 1], t != "-C"))
                elif t.startswith("--git-dir="):
                    names.append((t[len("--git-dir="):], True))
        if len(set(names)) > 16 or len(names) > 64:
            deny(DIRS_DENY)
        _dirs.extend(dict.fromkeys((cwd, tree or shell, shell)))
        for t, git_dir in names:
            for d in list(_dirs):
                try:
                    p = os.path.join(d, os.path.expanduser(t))  # raises for a ~name that is no text a system can read
                    both = os.path.realpath(p), os.path.normpath(p)  # a shell takes `link/..` by name, git does not
                except (OSError, ValueError, RecursionError):
                    deny(PUSH_DENY)
                for p in both:
                    if git_dir and os.path.isfile(p):  # a file that points to a git dir
                        if os.path.basename(p) != ".git":
                            deny(PUSH_DENY)
                        p = os.path.dirname(p)
                    if p not in _dirs and os.path.isdir(p):
                        _dirs.append(p)
            if len(_dirs) > 16:
                deny(DIRS_DENY)
    return _dirs


_aliases = []


def alias_check(name):
    """R-P4: follow an alias to the first token of each value, at most 10 names deep; deny on `!`, a push, send-pack
    or http-push token, or a longer chain. The list is read once per command, when a subcommand needs it."""
    if not _aliases:
        amap = {}
        for d in setting_dirs():
            for item in git_unset("config", "-z", "--get-regexp", "^alias\\.", at=d).split("\0"):  # R-A2: key\nvalue
                key, _, val = item.partition("\n")
                if key.casefold().startswith("alias."):
                    amap.setdefault(key[len("alias."):].casefold(), []).append(val)
        _aliases.extend([amap, set()])
    amap, ok = _aliases
    if name in ok:
        return
    frontier, depth = {name}, 0
    while frontier & amap.keys():
        depth += 1
        if depth > 10:
            deny(PUSH_DENY)
        nxt = set()
        for a in frontier & amap.keys():
            for v in amap[a]:
                vs = words(v)
                vt = [t.casefold() for s in vs for t in s]
                if v.lstrip().startswith("!") or {"push", "send-pack", "http-push"} & set(vt):
                    deny(PUSH_DENY)
                k = lead(vt)  # R-W5: git splits an alias value on any blank, so `;` and a newline do not end it
                if "update-ref" in vt or (vt[k:k + 1] == ["remote"] and remote_writes(vt, k + 1, len(vt))):  # R-U3
                    deny(REF_DENY)
                nxt.update(vt[k:k + 1])
                for s in vs:  # R-W5: the command token comes after the leading global options of each segment
                    st, k = [t.casefold() for t in s], lead(s)
                    if "update-ref" in st or (st[k:k + 1] == ["remote"] and remote_writes(st, k + 1, len(st))):  # R-U3
                        deny(REF_DENY)
                    nxt.update(st[k:k + 1])
                gv = git_split(v)  # R-A1: the argv git builds from the value
                if gv is None:
                    deny(PUSH_DENY)  # git refuses the alias; fail closed
                gt, k = [t.casefold() for t in gv], lead(gv)
                if {"push", "send-pack", "http-push"} & set(gt) or any(
                        (gv[x] in ("-c", "--config-env") and x + 1 < len(gt) and gt[x + 1].startswith(CONFIG_KEYS))
                        or (gt[x].startswith("--config-env=") and gt[x][13:].startswith(CONFIG_KEYS))
                        for x in range(min(k, len(gt)))):
                    deny(PUSH_DENY)  # R-A3: R-P5 for the global options at the head of the value
                if "update-ref" in gt or (gt[k:k + 1] == ["remote"] and remote_writes(gt, k + 1, len(gt))):
                    deny(REF_DENY)
                nxt.update(gt[k:k + 1])
        frontier = nxt
    ok.add(name)


_known = []


def autocorrect_check(name):
    """R-P4a: with help.autocorrect on, git runs the closest command in place of a name it does not know (`psuh`),
    so such a name denies. The setting is read once per command; the command list (builtins, main, others, alias)
    only when the setting is on."""
    if not _known:
        _known.append([])
        for d in setting_dirs():
            v = git_unset("config", "--get", "help.autocorrect", at=d)  # "" only when unset; no value prints "\n"
            if v != "" and v.strip().casefold() not in AUTOCORRECT_OFF:
                names = git_unset("--list-cmds=builtins,main,others,alias", at=d).split()
                _known[0].append({x.casefold() for x in names})
    if any(name not in names for names in _known[0]):
        deny(PUSH_DENY)


def line_ok(c, piped):
    """R-L1: one command of a push line, its leading `{` words removed: `git push ...`, nothing, a `}`,
    `gh pr create ...`, a PUSH_PEERS git command with no `--output` word (`log`, `diff` and `show` write a file with
    it), or `tail` / `head` read from a pipe."""
    if c[:2] == ["git", "push"] and not piped:
        return True
    if piped:
        return c[:1] in (["tail"], ["head"])
    if not c or c == ["}"] or c[:3] == ["gh", "pr", "create"]:
        return True
    return c[:1] == ["git"] and c[1:2] != [] and c[1] in PUSH_PEERS and not any(w.startswith("--output") for w in c)


def simple_line(s):
    """R-L1 (K331): True when every command of `s` passes `line_ok`. Commands are joined by `&&`, `||`, `;`, a
    newline or a pipe `|`; a word is unquoted runs of _PLAIN characters (not starting with `=`, zsh's EQUALS),
    '...', and "..." with no `$`, backtick or backslash, so neither bash nor zsh expands it; `{` and `}` alone are
    words. Any command may hold the redirections of LINE_REDIRS and a heredoc whose delimiter is one quoted word
    (its body is data on stdin, ending at the line equal to the delimiter). One left-to-right pass; anything else is
    not simple (fail closed): a substitution, `&`, a subshell, a function, an assignment, `export`, `cd`, a script,
    an unquoted or `<<-` heredoc, a redirection to a file (even the push's own: truncating a git file before the
    push runs can send it to another repository), a comment, a glob."""
    cmds, cur, piped, pend, i, n = [], [], False, [], 0, len(s)
    while i < n:
        c = s[i]
        if c in " \t":
            i += 1
        elif c in ";\n|" or s.startswith("&&", i):
            cmds.append((cur, piped))
            two = s.startswith(("&&", "||"), i)
            cur, piped = [], c == "|" and not two
            i += 2 if two else 1
            if c == "\n":
                for d in pend:  # the heredoc bodies, in order, after this newline
                    while True:
                        e = s.find("\n", i)
                        line, i = (s[i:], n) if e < 0 else (s[i:e], e + 1)
                        if line == d:
                            break
                        if e < 0:
                            return False
                pend = []
        elif s.startswith("<<", i):
            i += 2
            while i < n and s[i] in " \t":
                i += 1
            j = s.find(s[i], i + 1) if i < n and s[i] in "'\"" else -1
            if j < 0 or not _HDWORD.fullmatch(s, i + 1, j) or (j + 1 < n and s[j + 1] not in " \t;\n&|"):
                return False  # `<<-`, `<<<`, an unquoted or unusual delimiter
            pend.append(s[i + 1:j])
            i = j + 1
        else:
            r = [x for x in LINE_REDIRS if s.startswith(x, i) and (i + len(x) == n or s[i + len(x)] in " \t;\n&|")]
            if r:
                i += len(r[0])
                continue
            if c in "{}" and (i + 1 == n or s[i + 1] in " \t;\n&|"):  # a group word, or a plain argument
                cur.append(c)
                i += 1
                continue
            w = []
            while i < n and s[i] not in " \t;\n&|":
                if s[i] == "'":
                    j = s.find("'", i + 1)
                    if j < 0:
                        return False
                    w.append(s[i + 1:j])
                    i = j + 1
                    continue
                m = _DQPLAIN.match(s, i) or _PLAIN.match(s, i)
                if not m or (not w and s[i] == "="):
                    return False
                w.append(m.group()[1:-1] if s[i] == '"' else m.group())
                i = m.end()
            if not w:
                return False  # a lone `&`: a background job
            cur.append("".join(w))
    cmds.append((cur, piped))
    if pend:
        return False  # a heredoc with no body
    for c, piped in cmds:
        k = 0
        while k < len(c) and c[k] == "{":  # bash's and zsh's group word: runs the list in this shell
            k += 1
        c = c[k:]
        if c != ["}"] and ("{" in c or "}" in c):  # zsh closes a group at any `}`: `{ a } always { b }` runs b
            return False
        if not line_ok(c, piped):
            return False
    return True


segs = words(cmd, True)
moved = any(t.casefold() in ("cd", "pushd", "popd") for toks in segs for t in toks)
pushed = other = committed = False  # R-P3b
# R-P6: gh [option]... pr [option]... merge
if ("pr", "merge") in gh_calls([[t.casefold() for t in toks] for toks in segs]):
    deny(MERGE_DENY)
for toks in segs:
    n = len(toks)
    keys = None  # R-P5: does the rest of the segment from index x hold a config key
    i = 0
    while i < n:  # R-P2: one left-to-right pass
        t = toks[i].casefold()
        if t == "git" or t.endswith("/git"):
            j, gopt = i + 1, False
            while j < n and toks[j].startswith("-"):
                gopt = True
                if toks[j] in GIT_ARG_OPTS:
                    if (toks[j] in ("-c", "--config-env") and j + 1 < n
                            and toks[j + 1].casefold().startswith(CONFIG_KEYS)):
                        deny(PUSH_DENY)
                    j += 1
                elif toks[j].startswith("--config-env=") and toks[j][13:].casefold().startswith(CONFIG_KEYS):
                    deny(PUSH_DENY)  # R-P5: --config-env sets a key like -c
                elif toks[j] not in GIT_FLAG_OPTS and not (toks[j].startswith("--") and "=" in toks[j]):
                    deny(PUSH_DENY)  # R-P2a: an option git may take a value for (--attr-source, ...)
                j += 1
            if j >= n:
                break
            sub = toks[j].casefold()
        elif t.rsplit("/", 1)[-1] in ("git-push", "git-send-pack", "git-update-ref", "git-remote", "git-config"):
            j, gopt, sub = i, False, t.rsplit("/", 1)[-1][len("git-"):]
        else:
            i += 1
            continue
        if sub == "update-ref" or (sub == "remote" and remote_writes(toks, j + 1, n)):  # R-U1, R-U2
            deny(REF_DENY)
        if sub in ("send-pack", "http-push", "subtree"):
            deny(PUSH_DENY)
        if sub == "push":  # R-P3: first token, no global option, no cd; [opts] origin <HEAD|current branch>
            k = j + 1
            while k < n and toks[k] in PUSH_OPTS:
                k += 1
            if (i != 0 or gopt or moved or n - k != 2 or toks[k] != "origin"
                    or toks[k + 1] not in ("HEAD", push_branch())
                    or (toks[k + 1] != "HEAD" and not own_upstream(toks[k + 1]))):
                deny(PUSH_DENY)
            pushed = True
            break
        if gopt or sub not in PUSH_PEERS:
            other = True
        committed = committed or sub == "commit"
        alias_check(sub)
        autocorrect_check(sub)
        if sub == "config":
            if keys is None:
                keys = [False] * (n + 1)
                for x in range(n - 1, -1, -1):
                    keys[x] = keys[x + 1] or toks[x].casefold().startswith(CONFIG_KEYS)
            if keys[j + 1] and not config_read(toks, j + 1):
                deny(PUSH_DENY)  # R-C1: a read counts only at git config's action position, from each view
        i = j + 1

if pushed and tree != cwd:  # T093: a push from another work tree below the root does not send the card's branch
    deny(PUSH_DENY)
if pushed and other:  # R-P3b: another git command on the line may move HEAD or the upstream before the push runs
    deny(PUSH_DENY)
if pushed and not simple_line(cmd):  # R-L1 (K331): another command or a redirection may move HEAD or the git dir
    deny(LINE_DENY)
if pushed and committed:  # K530: the scan below reads the commits that exist when the hook runs
    deny(COMMIT_DENY)

SCAN_OPTS = ("--no-color --no-ext-diff --no-textconv --text --no-show-signature --format=medium --date=default "
             "--src-prefix=a/ --dst-prefix=b/ --submodule=short ")


def secret_scan(gl, d, rng, what, parts=1):
    """K530, 0.9.1: gitleaks reads the patches of the commits <rng> names in d. Returns its result when it finds
    nothing (exit 0) or a secret (exit 2); any other exit, a timeout, or a line on stderr with exit 0 (its git log
    failed) denies. The time left of the hook's 60 s (minus 10) goes to the <parts> scans still to run."""
    timeout = max(1, min(40, 50 - (time.monotonic() - START)) / parts)
    env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "GITLEAKS_"))}  # K212; gitleaks' config
    env.update(GIT_NO_LAZY_FETCH="1", GIT_NO_REPLACE_OBJECTS="1")
    try:
        r = subprocess.run([gl, "git", "--no-banner", "--no-color", "--redact", "--exit-code", "2", "--log-level",
                            "warn", "--log-opts", SCAN_OPTS + rng, d],
                           cwd=d, capture_output=True, text=True, errors="replace", timeout=timeout, env=env)
    except (OSError, subprocess.TimeoutExpired) as e:
        deny(f"delixcrew: gitleaks failed ({type(e).__name__}); {what} blocked")
    if r.returncode != 2 and (r.returncode != 0 or r.stderr.strip()):
        deny(f"delixcrew: gitleaks failed (code {r.returncode}); {what} blocked. Output: {r.stderr.strip()[:300]}")
    return r


def index_tree(d):
    """0.9.1: the tree object of the index of d, from git ls-files and git mktree: git write-tree can write the index
    back, which takes index.lock and runs the repository's post-index-change hook. Bytes: a path need not be UTF-8."""
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}  # as common.git (K212)
    env["GIT_NO_LAZY_FETCH"] = "1"

    def run(stdin, *args):
        try:
            r = subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", d, *args], input=stdin, capture_output=True,
                               timeout=40 - (time.monotonic() - START), env=env)  # past 40 s of the hook: denies
        except (OSError, subprocess.TimeoutExpired):
            r = None
        if r is None or r.returncode != 0:
            deny(f"delixcrew: git {args[0]} failed; commit blocked")
        return r.stdout

    dirs = {b"": []}  # directory -> its entries as mktree reads them
    for item in run(b"", "ls-files", "-s", "-z").split(b"\0")[:-1]:
        meta, path = item.split(b"\t", 1)
        mode, sha, stage = meta.split()
        if stage != b"0":
            deny("delixcrew: the index holds an unresolved conflict; commit blocked. Run git add on the resolved files "
                 "in a call of its own, then commit")
        parent, _, name = path.rpartition(b"/")
        up = parent
        while up not in dirs:
            dirs[up] = []
            up = up.rpartition(b"/")[0]
        dirs[parent].append(b"%s %s %s\t%s\0" % (mode, b"commit" if mode == b"160000" else b"blob", sha, name))
    levels = {}
    for p in dirs:
        levels.setdefault(p.count(b"/") + 1 if p else 0, []).append(p)
    for n in sorted(levels, reverse=True):  # the deepest first: a tree names its subtrees
        shas = run(b"\0".join(b"".join(dirs[p]) for p in levels[n]), "mktree", "--missing", "-z", "--batch").split()
        if n == 0:
            return (shas or [run(b"", "mktree").strip()])[0].decode()  # an empty index gives an empty tree
        if len(shas) != len(levels[n]):
            deny("delixcrew: git mktree failed; commit blocked")
        for p, sha in zip(levels[n], shas):
            parent, _, name = p.rpartition(b"/")
            dirs[parent].append(b"040000 tree %s\t%s\0" % (sha, name))


def index_commit(d):
    """0.9.1: the index of d as a commit that no ref names, as the range secret_scan reads. gitleaks' own staged diff
    ran programs the repository configures, and read nothing when that diff failed or a path is marked -diff."""
    head = git_text("rev-parse", "--verify", "--quiet", "HEAD^{commit}", at=d)
    if head is None or head.returncode not in (0, 1):
        deny("delixcrew: git rev-parse failed; commit blocked")
    parent = head.stdout.strip()
    c = git_text("-c", "user.name=delixcrew", "-c", "user.email=delixcrew@localhost", "commit-tree", index_tree(d),
                 *(["-p", parent] if parent else []), "-m", "secret scan of the index", at=d)
    if c is None or c.returncode != 0:
        deny("delixcrew: git commit-tree failed; commit blocked")
    return (parent + ".." if parent else "--root ") + c.stdout.strip()


# K530: the scan before a commit sees the index when the hook runs, but a commit can stage what it records (git add
# in the same call, -a, a pathspec, a script). A push sends commits however they were made, so before a push gitleaks
# reads the patch of each commit from origin/<default_branch> to HEAD (no external diff, no textconv, binary as
# text, no color, no replace refs, the medium format with the default date, no signature, a/ and b/ as path
# prefixes, no submodule diff); an empty range has
# nothing to scan. A missing base, a grafts file, a replace ref (the push reads history through it), a merge or root
# commit in the range (its own changes have no patch), a submodule change in the range (the submodule's commits are
# not in the patch), an exit other than 0 or 2, or a line on gitleaks' stderr denies: gitleaks exits 0 when its git
# log fails.
gl = shutil.which("gitleaks") if pushed else None
if gl:
    db = cfg.get("default_branch") or "main"
    base = git_text("rev-parse", "--verify", "--quiet", "refs/remotes/origin/" + db + "^{commit}")
    if base is None or base.returncode != 0:
        deny(BASE_DENY.format(db))
    rng = base.stdout.strip() + "..HEAD"
    gp = git_text("rev-parse", "--git-path", "info/grafts")
    if gp is None or gp.returncode != 0 or os.path.lexists(os.path.join(cwd, gp.stdout.strip())):
        deny(GRAFTS_DENY)
    rr = git_text("replace", "-l")  # any replace ref, also one for-each-ref skips (it dangles or cannot be read)
    if rr is None or rr.returncode != 0:
        deny("delixcrew: git replace -l failed; push blocked")
    if rr.stdout.strip():
        deny(REPLACE_DENY)
    revs = git_text("--no-replace-objects", "rev-list", "--parents", rng)  # a line per commit: it, then its parents
    if revs is None or revs.returncode != 0:
        deny("delixcrew: git rev-list failed; push blocked")
    if any(len(x.split()) != 2 for x in revs.stdout.splitlines()):
        deny(MERGES_DENY.format(db))
    raw = git_text("--no-replace-objects", "log", "--no-show-signature", "--format=", "--raw", "--no-abbrev",
                   "--no-renames", "--ignore-submodules=none", rng)  # a line per path: ":<mode> <mode> ..."
    if raw is None or raw.returncode != 0:
        deny("delixcrew: git log failed; push blocked")
    if any("160000" in x[1:].split()[:2] for x in raw.stdout.splitlines() if x.startswith(":")):  # a gitlink
        deny(SUBMODULE_DENY)
    if revs.stdout.strip():
        r = secret_scan(gl, cwd, rng, "push")
        if r.returncode == 2:
            summary = r.stderr.strip().splitlines()[-8:]
            deny("delixcrew: gitleaks found a secret in the commits this push sends; push blocked. To see where: "
                 f"gitleaks git -v --redact --log-opts '{SCAN_OPTS}{rng}'\n" + "\n".join(summary))
elif pushed:
    warn = os.path.join(cwd, ".delix", "warnings.log")
    os.makedirs(os.path.dirname(warn), exist_ok=True)
    with open(warn, "a", encoding="utf-8") as f:
        f.write("gitleaks missing: push passed without secret scan\n")

if re.search(r"\bgit\s+commit\b", cmd):
    gl = shutil.which("gitleaks")
    if gl and not tree:
        deny("delixcrew: git rev-parse failed; commit blocked")
    if gl:
        trees = dict.fromkeys((cwd, tree))  # T093: both below the root, the command may start with cd ..
        for n, d in enumerate(trees):
            rng = index_commit(d)
            r = secret_scan(gl, d, rng, "commit", len(trees) - n)
            if r.returncode == 2:
                summary = r.stderr.strip().splitlines()[-8:]
                deny("delixcrew: gitleaks found a secret in the staged changes; commit blocked. To see where: "
                     f"gitleaks git -v --redact --log-opts '{SCAN_OPTS}{rng}'\n" + "\n".join(summary))
    else:
        warn = os.path.join(cwd, ".delix", "warnings.log")
        os.makedirs(os.path.dirname(warn), exist_ok=True)
        with open(warn, "a", encoding="utf-8") as f:
            f.write("gitleaks missing: commit passed without secret scan\n")
sys.exit(0)
