# T116 🔐 — The feedback rule lets one plain `gh api` read through; every release says whether the evals ran

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T116 | S | 3 | backend | 74 | open |

**🔐 Approved:** 2026-12-27 tahircengiz

> 🔐 Tier 3: `plugins/delixcrew/scripts/bash_gate.py` is a protected path (`docs/delix/delix.json`). The
> maintainer approved the card in chat. Card and change go in one PR from the lead's side session, without an implementer
> session (K843).

**Goal (1 sentence):** (A) A `gh api` command that names `issues` passes the Bash hook when the whole command is one plain
read, and is denied as today in every other shape; (B) every delixcrew version above 0.12.0 has one checked line in its
CHANGELOG section that says whether the paid evals ran. · **Spec:** none (size S; gate 1 is this card's approval). Source:
`docs/research/reports/2026-12-26-context-mode-dersleri.md`, O8 (A; intake I100) and O5 with §11 (B). Two small parts
without a shared file, in one card and one PR on the maintainer's choice (K840).

**Today, part A** (reproduced on `c866a53`): in every session the hook denies each `gh api` command that names
`issues` and delixcrew (or runs where a remote is delixcrew), also `gh api repos/tahircengiz/delixcrew/issues`, with
"feedback is sent only by the user". `gh issue view` and `gh api …/pulls` pass. The rule stands twice:
`bash_gate.py:54-63` (text) and `:450-451` (bash's words); both change.

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `tests/gh_api_read_tests.sh` (A)
- Create: `tests/changelog_tests.sh` (B)
- Modify 🔐: `plugins/delixcrew/scripts/bash_gate.py` (A, the two places below)
- Modify: `CLAUDE.md` (B, one new section)

**Docs/site:** none in this card. Part A is not released yet, so its README, site and CHANGELOG lines go with the release
card (texts at the end). Part B is a rule of this repository, not of the plugin.

## Interfaces
- A: Produced: `GH_API_READ`, `api_read`, `ISSUES_DENY` inside `bash_gate.py`. The new message starts with the old one, so
  a check for the old text still matches.
- A, consumed, unchanged: `checked`, `_raw`, `gh_calls`, `bash_argv`, `deny`.
- B: Produced: the two line forms in `CLAUDE.md`; the next release card writes one of them into its section.
- B, consumed: `version` in `plugins/delixcrew/.claude-plugin/plugin.json`; the headings `## X.Y.Z — YYYY-MM-DD`.

## Global Constraints
- Python 3.9 standard library only; no network; English; added lines have at most 120 characters.
- A is an allowlist of the whole command's shape, not a list of forbidden options: what the pattern does not know is
  denied. No other rule of the hook changes.
- No eval runs, in the test or by hand: they cost money.

## A: what passes
One command, nothing before or after it: `gh api`, exactly one literal path under `repos/` or `search/` (`{owner}` and
`{repo}` may stand in it; a query needs quotes), and these options in any place: `--jq`/`-q`, `--template`/`-t`,
`--paginate`, `--slurp`, `--silent`, `--include`/`-i`, `--cache <n>s|m|h`, `-H`/`--header` with `Accept` or
`X-GitHub-Api-Version` only, `-X`/`--method` with `GET` only. Then at most `2>&1` or `2>/dev/null`, and one pipe into
`head` or `tail`. Reads that stay denied on purpose: `-X GET` with `-f` (README names `-f` as a write), a chain such as
`cd x && gh api …`, a pipe into anything else, also `jq` (use `--jq`), a line continuation,
a variable, `gh -R … api`, a full URL.

## B: decisions (approved with the card)
- **Start:** the rule holds for versions above 0.12.0. 0.12.0 and older stay as published; no line is added to them. The
  count starts at the first version above 0.12.0, so its first `skipped` says `1 in a row`.
- **Checked by a test, not by a sentence:** the test counts the row itself. It also needs the newest section to be the
  version in `plugin.json`, otherwise a release without a section would pass.
- **An old run does not count:** the day of a run is not before the release below, and later than the last run that the
  CHANGELOG names. So two releases cannot claim two runs of one day; the second one is written as `skipped`.
- **No limit on the count.** The maintainer sees the number at each release; a stop after n skips would be a new rule.
- **Out of scope:** `covers` in the evals and any choice of evals by changed file; running the evals; CI for them.
- **Limit to accept:** the test checks the form, the days and the count. It cannot know that
  the evals really ran, that all cases ran, or that the reason is a good one. Releases
  are made in version order; a backport to an older version is not supported.

## Steps
Base `c866a53`. Use the Edit tool; every Find occurs exactly once. If one does not match, stop with `NEEDS_CONTEXT`.
The installed Bash hook still has the old rule while you work: write files with Write and Edit, not with a heredoc, give
the PR text with `--body-file`, and keep the words `gh api` out of commit subjects and the PR title.

1. **Failing tests.** Create the two files with exactly these texts.
<!-- NEWFILE tests/gh_api_read_tests.sh -->
```bash
#!/usr/bin/env bash
# T116: a `gh api` command that names issues passes bash_gate.py only as one plain read; every other shape is denied as
# before, in every session, only for delixcrew. The hook gets sample JSON; no gh command runs.
# Run: bash tests/gh_api_read_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
mkdir -p "$T/r" "$T/n" "$T/o"
for d in r o; do git -C "$T/$d" init -q; done
git -C "$T/r" remote add origin https://github.com/tahircengiz/delixcrew.git
git -C "$T/o" remote add origin https://example.com/o/other.git
python3 - "$ROOT" "$T" <<'PY'
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
root, tmp = sys.argv[1:3]
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(root, "tests"))
from timing_lib import attempts, best, run_hook
hook = os.path.join(root, "plugins/delixcrew/scripts/bash_gate.py")
R, N, O = (os.path.join(tmp, d) for d in "rno")  # a delixcrew remote, no repository, another remote
FEEDBACK = "delixcrew: feedback is sent only by the user from their own terminal"
HINT = FEEDBACK + "; a gh api command that names issues passes only as one plain read, for example: gh api "
TRIAGE = "delixcrew: triage decisions are applied only by the user from their own terminal"
REPO = "delixcrew: writes to the delixcrew GitHub repository"
I = "repos/tahircengiz/delixcrew/issues"
A = "gh api " + I


def data(cwd, cmd):
    return json.dumps({"tool_name": "Bash", "cwd": cwd, "tool_input": {"command": cmd}})


READS = [
    A, A + "/100", A + "/100/comments", "gh api /" + I, "gh  api\t" + I, A + "\n",
    "gh api '" + I + "?state=open&per_page=100'", 'gh api "' + I + '?state=open"',
    "gh api 'search/issues?q=repo:tahircengiz/delixcrew+is:open'",
    A + " --jq '.[] | select(.pull_request == null) | \"\\(.number) $x `y` ; & > !\"'", A + " --jq '.[]\n| .title'",
    A + ' --jq ".[].title"', A + " -q .title", A + " --jq=.title", A + " -t '{{range .}}{{.title}}{{end}}'",
    A + " --template '{{.title}}'", A + " --paginate --slurp", A + " -i --silent", A + " --include", A + " --cache 1h",
    A + " -H 'Accept: application/vnd.github+json' -H \"X-GitHub-Api-Version: 2022-11-28\"",
    A + " --header 'Accept: application/vnd.github.raw+json; charset=utf-8'",
    A + " -X GET", A + " -XGET", A + " -X=GET", A + " --method GET", A + " --method=get", "gh api -X GET " + I,
    "gh api --paginate --jq '.[].title' " + I + " --cache=60s",
    A + " 2>&1", A + " 2>/dev/null", A + " 2> /dev/null", A + " | head -5", A + " 2>&1 | tail -n 20", A + "|head",
    A + " --jq '.[].body' | head -c 4000", "gh api repos/tahircengiz/delixcrew/pulls --jq '.[].issues'",
    "gh api repos/mksglu/context-mode/issues",
]
DENIED = [  # (command, message): an issue write, or a shape that is not clearly a read
    # a field or an input file turns the call into a POST, in every spelling
    (A + " -f title=x", HINT), (A + " -ftitle=x", HINT), (A + " -F title=x", HINT), (A + " -F=title=x", HINT),
    (A + " --field title=x", HINT), (A + " --field=title=x", HINT), (A + " --raw-field title=x", HINT),
    (A + " --input b.json", HINT), (A + " --input=-", HINT), (A + " -if title=x", HINT), (A + " '-f' title=x", HINT),
    (A + ' "-f" title=x', HINT), (A + " -''f title=x", HINT), (A + " \\-f title=x", HINT), (A + " -\\f title=x", HINT),
    ("gh api -f title=x " + I, HINT), ("gh api -X GET search/issues -f q=delixcrew", HINT),
    (A + " --jq '.x' -f title=x", HINT), (A + " --jq '.x' '-f' title=x", HINT), (A + " --jq '.x'\\''' -f t=x", HINT),
    # the method, in every spelling
    (A + " -X POST", HINT), (A + " -XPOST", HINT), (A + " -X=POST", HINT), (A + " -X 'POST'", HINT),
    (A + " -X\\\n POST", HINT),
    (A + " --method POST", HINT), (A + " --method=PATCH", HINT), (A + " --method post", HINT), (A + " -iXPOST", HINT),
    (A + " -X GET -X POST", HINT), (A + " -XGETPOST", HINT), (A + " -X", HINT), (A + "/1 -X DELETE", HINT),
    (A + "/1/lock -X PUT", HINT), ("gh -X POST api " + I, HINT), ("gh api -X POST " + I + " -X GET", HINT),
    # a header that could name another method, an unknown or a not listed option
    (A + " -H 'X-HTTP-Method-Override: POST'", HINT), (A + " -H 'Accept: x\nX-HTTP-Method-Override: POST'", HINT),
    (A + " -H x", HINT), (A + " --hostname github.com", HINT), (A + " --verbose", HINT), (A + " --paginated", HINT),
    (A + " -- -f title=x", HINT), (A + " " + I, HINT), (A + " x", HINT), ("gh api --jq " + I, HINT),
    # graphql and a path outside repos/ and search/
    ("gh api graphql -f query='mutation{closeIssue(x)} issues' # delixcrew", HINT),
    ("gh api graphql --input q.json # delixcrew issues", HINT), ("gh api https://api.github.com/" + I, HINT),
    ("gh api repos/x://delixcrew/issues", HINT), ("gh api 'repos/x://delixcrew/issues'", HINT),
    ('gh api "repos/x://delixcrew/issues"', HINT), ("gh api /graphql # delixcrew issues", HINT),
    ("gh api issues # delixcrew", HINT),
    # a variable, a substitution, an expansion or an escape
    (A + " $X", HINT), (A + " ${X}", HINT), (A + ' "$X"', HINT), (A + " $(cat f)", HINT), (A + " `cat f`", HINT),
    ("gh api $P/issues # delixcrew", HINT), ('gh api "repos/$O/delixcrew/issues"', HINT), (A + ' --jq "$Q"', HINT),
    (A + ' --jq "$(cat q)"', HINT), (A + ' --jq "`cat q`"', HINT), (A + " -X $M", HINT), (A + " --jq $'.x'", HINT),
    ("gh api " + I + "/{1,-XPOST}", HINT), (A + "/*", HINT), (A + "/~", HINT), (A + "?state=open", HINT),
    ("gh api \\\n  " + I, HINT), ("M=POST gh api " + I + " -X $M", HINT), ("GH_HOST=x gh api " + I, HINT),
    # a chain, another pipe, a redirect to a file, a wrapper: also when each part only reads
    (A + " && gh api " + I + " -f title=x", HINT), (A + "; gh api " + I + " -f title=x", HINT),
    (A + "\ngh api " + I + " -f title=x", HINT), (A + " & gh api " + I + " -f title=x", HINT),
    (A + " || gh api " + I + " -f title=x", HINT), (A + " | gh api " + I + " --input -", HINT),
    (A + " | jq .", HINT), (A + " | sh", HINT), (A + " | head -5 | sh", HINT), (A + " | head -5; ls", HINT),
    (A + " | head -5 f", HINT), (A + " | headx", HINT), (A + " | tee f", HINT), (A + " > f", HINT), (A + " >f", HINT),
    (A + " 2> f", HINT),
    (A + " 2>/dev/nullx", HINT), (A + " 2>&1 > f", HINT), (A + " < f", HINT), (A + " <<< x", HINT), (A + " &", HINT),
    ("cd /tmp && " + A, HINT), ("ls; " + A, HINT), ("(" + A + ")", HINT), ("bash -c '" + A + "'", HINT),
    ('echo "$(' + A + ')"', HINT), ("env " + A, HINT), ("/usr/bin/gh api " + I, HINT), ("gh -R x/y api " + I, HINT),
    (A + "\x0b-f", HINT), (A + "\r", HINT), (A + "\u00a0", HINT), (A + " # -f", HINT),
    # an open quote, and a quote that closes earlier than it seems
    (A + " --jq '.x", HINT), (A + " --jq '.x'y", HINT), (A + " --jq '.x'\"y\"", HINT), (A + " --jq '' -f 't=x'", HINT),
    # the other rules keep their message
    ("gh issue create -R tahircengiz/delixcrew -t x", FEEDBACK), (A + " && gh issue edit 1 --title x", FEEDBACK),
    ("gh api repos/tahircengiz/delixcrew/labels -f name=x", TRIAGE), ("gh label list -R tahircengiz/delixcrew", TRIAGE),
    ("gh api repos/tahircengiz/delixcrew/rulesets -X POST", REPO),
]
cases = [(N, c, None) for c in READS] + [(N, c, m) for c, m in DENIED]
cases += [(R, c.replace("tahircengiz/delixcrew", "o/r"), m) for c, m in
          [("gh api repos/{owner}/{repo}/issues", None), ("gh api 'repos/{owner}/{repo}/issues?state=all'", None),
           (A, None), (A + " --jq '.[].title' | head -5", None), (A + " -f title=x", HINT), (A + " $X", HINT),
           (A + " -X POST", HINT), ("gh -X POST api " + I, HINT), ("cd /tmp && " + A, HINT)]]
cases += [(O, "gh api repos/o/r/issues -f title=x", None), (O, "gh api repos/o/r/issues $X", None)]


def check(case):
    cwd, cmd, msg = case
    p = subprocess.run([sys.executable, hook], input=data(cwd, cmd), capture_output=True, text=True)
    out = json.loads(p.stdout)["hookSpecificOutput"] if p.stdout.strip() else {}
    got = out.get("permissionDecisionReason", "") if out.get("permissionDecision") == "deny" else None
    ok = p.returncode == 0 and (got is None if msg is None else got == msg if msg in (FEEDBACK, TRIAGE)
                                else (got or "").startswith(msg))
    return ok, "%s %s [%s]: %s%s" % ("ok  " if ok else "FAIL", "allow" if msg is None else "deny ",
                                     os.path.basename(cwd), ascii(cmd)[1:-1],
                                     "" if ok else " (got: %s, exit %d%s)" % (got, p.returncode, p.stderr[-300:]))


with ThreadPoolExecutor(min(8, os.cpu_count() or 1)) as ex:
    results = list(ex.map(check, cases))
# growth: a command that almost matches; x8 input, ratio at most 12 (linear is about 8)
UNITS = {"flags": (A, " -i"), "quoted values": (A, " -q '.x'"), "open quotes": (A, " -q '"),
         "headers": (A, " -H 'Accept: x'"),
         "blanks": (A, " \t"), "path": (A, "/a"), "placeholders": (A + "/", "{owner}"), "braces": (A + "/", "{owner"),
         "flags before": ("gh api", " -X GET"), "values": (A + " -q ", "a.b="), "pipes": (A, " | head -5"),
         "methods": (A, " -XGET"), "double quotes": (A, ' -q "a"'), "path quotes": ("gh api", " '" + I + "'")}


def growth(name, start, unit):
    def once():
        base = best(run_hook(hook, data(N, "ls")), 3)
        probe = [data(N, start + unit * k + " $ issues delixcrew") for k in (2500, 20000)]
        small, large = (max(best(run_hook(hook, p, 60), 3) - base, 0.001) for p in probe)
        ok = large < 12 * max(small, 0.02)
        return ok, "%s growth %s: t(2500)=%.3fs t(20000)=%.3fs base=%.3fs" % (
            "ok  " if ok else "FAIL", name, small, large, base)
    return attempts(once)


results += [growth(name, *u) for name, u in UNITS.items()]
print("\n".join(line for _, line in results))
bad = sum(not ok for ok, _ in results)
print("FAILED: %d of %d" % (bad, len(results)) if bad else "ALL PASSED: %d" % len(results))
sys.exit(1 if bad else 0)
PY
```

   In the next one the dash of the headings is written as `\u2014`; keep the escape.
<!-- NEWFILE tests/changelog_tests.sh -->
```bash
#!/usr/bin/env bash
# T116: every delixcrew version above 0.12.0 says in CHANGELOG.md whether the paid evals ran, in one line of its own.
# The number of releases in a row without evals is counted here, not trusted. CLAUDE.md shows both forms.
# Run: bash tests/changelog_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"

python3 - "$ROOT" <<'EOF'
import datetime, json, os, re, sys

root, failed = sys.argv[1], False
SINCE = (0, 12, 0)  # the last version without the rule
HEAD = re.compile(r"## (0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*) \u2014 ([0-9]{4}-[0-9]{2}-[0-9]{2})")
RAN = re.compile(r"- Evals: ran ([0-9]{4}-[0-9]{2}-[0-9]{2}), ([0-9]{1,3}) of ([0-9]{1,3}) passed\.")
SKIPPED = re.compile(r"- Evals: skipped, ([^\s;][^;]*[^\s;]); ([0-9]{1,3}) in a row\.")


def day(text):
    try:
        return datetime.date(*map(int, text.split("-")))
    except ValueError:
        return None


def problems(text, version):
    """What is wrong with the changelog `text` of a plugin at `version`; an empty list when it follows the rule."""
    out, found = [], []
    for line in text.split("\n"):
        if line.startswith("## "):
            m = HEAD.fullmatch(line)
            if not m or not day(m.group(4)):
                return ["heading is not '## X.Y.Z \u2014 YYYY-MM-DD': " + line]
            found.append((tuple(map(int, m.groups()[:3])), day(m.group(4)), []))
        elif found and re.match(r"[^A-Za-z]*evals?\b[^A-Za-z]*:", line, re.I):
            found[-1][2].append(line)
    if not found or "%d.%d.%d" % found[0][0] != version:
        out.append("the first section is not the plugin's version " + version)
    if any(a[0] <= b[0] for a, b in zip(found, found[1:])):
        out.append("versions are not in falling order, each once")
    row, before, last = 0, None, None  # the day of the version below, the day of the last run
    for v, released, lines in reversed(found):
        since, before = before, released
        if v <= SINCE:
            continue
        name = "%d.%d.%d: " % v
        if len(lines) != 1:
            out.append(name + "%d Evals lines, 1 expected" % len(lines))
            continue
        ran, skipped = RAN.fullmatch(lines[0]), SKIPPED.fullmatch(lines[0])
        if ran:
            row = 0
            when, passed, total = day(ran.group(1)), int(ran.group(2)), int(ran.group(3))
            if not when or when > released or (since and when < since):
                out.append(name + "the evals did not run between the release before and this one")
            elif last and when <= last:
                out.append(name + "the evals did not run again after " + str(last))
            last = when or last
            if not 0 <= passed <= total or total == 0:
                out.append(name + "%d of %d is no result" % (passed, total))
        elif skipped:
            row += 1
            if int(skipped.group(2)) != row:
                out.append(name + "%s in a row, %d counted" % (skipped.group(2), row))
        else:
            out.append(name + "not one of the two forms: " + lines[0])
    return out


def check(good, text):
    global failed
    failed = failed or not good
    print(("ok   " if good else "FAIL ") + text)


def read(name):
    with open(os.path.join(root, name), encoding="utf-8") as f:
        return f.read()


OLD = "# Changelog\n\n## 0.12.0 \u2014 2026-12-26\n\n- **x**: y\n\n## 0.11.1 \u2014 2026-12-26\n\n- z\n"
R, S = "- Evals: ran 2027-01-05, 5 of 6 passed.", "- Evals: skipped, no skill text changed; %d in a row."


def log(*lines):  # 0.13.0, 0.14.0, ... released 2027-01-05, newest first, above the versions without the rule
    new = ["## 0.%d.0 \u2014 2027-01-05\n\n- **a**: b\n%s\n" % (13 + k, line) for k, line in enumerate(lines)]
    return "\n".join(reversed(new)) + "\n" + OLD, "0.%d.0" % (12 + len(lines))


for name, (text, version), want in (
        ("no version above 0.12.0", (OLD, "0.12.0"), None),
        ("ran", log(R), None), ("skipped once", log(S % 1), None), ("three in a row", log(S % 1, S % 2, S % 3), None),
        ("a run starts the count again", log(S % 1, R, S % 1), None),
        ("no line", log("- c"), "0 Evals lines"), ("two lines", log(R + "\n" + S % 1), "2 Evals lines"),
        ("no line in a version between", log(R, "- c", R), "0.14.0: 0 Evals"),
        ("wrong count", log(S % 1, S % 1), "1 in a row, 2 counted"),
        ("count from 2", log(S % 2), "2 in a row, 1 counted"),
        ("count goes on after a run", log(S % 1, R, S % 2), "2 in a row, 1 counted"),
        ("no reason", log("- Evals: skipped; 1 in a row."), "not one of"),
        ("blank reason", log("- Evals: skipped, ; 1 in a row."), "not one of"),
        ("no count", log("- Evals: skipped, no skill text changed."), "not one of"),
        ("no result", log("- Evals: ran 2027-01-05."), "not one of"),
        ("zero cases", log("- Evals: ran 2027-01-05, 0 of 0 passed."), "no result"),
        ("more passed than ran", log("- Evals: ran 2027-01-05, 7 of 6 passed."), "no result"),
        ("no such day", log("- Evals: ran 2027-02-30, 6 of 6 passed."), "did not run between"),
        ("ran after the release", log("- Evals: ran 2027-01-11, 6 of 6 passed."), "did not run between"),
        ("an old run", log("- Evals: ran 2026-11-03, 6 of 6 passed."), "did not run between"),
        ("the run of the version below again", log(R, R), "did not run again"),
        ("another spelling", log("- **Evals:** ran 2027-01-05, 6 of 6 passed."), "not one of"),
        ("wrapped line", log("- Evals: skipped, no skill text\n  changed; 1 in a row."), "not one of"),
        ("version without a section", (OLD, "0.13.0"), "not the plugin's version"),
        ("heading without a date", ("## 0.13.0\n\n" + R + "\n\n" + OLD, "0.13.0"), "heading is not"),
        ("heading with a v", ("## v0.13.0 \u2014 2027-01-05\n\n" + OLD, "0.13.0"), "heading is not"),
        ("same version twice", (log(R)[0].replace("0.12.0", "0.13.0"), "0.13.0"), "falling order")):
    got = problems(text, version)
    check(not got if want is None else any(want in g for g in got),
          "case: %s%s" % (name, " -> " + got[0] if got else ""))

version = json.loads(read("plugins/delixcrew/.claude-plugin/plugin.json"))["version"]
got = problems(read("CHANGELOG.md"), version)
check(not got, "CHANGELOG.md follows the rule at %s%s" % (version, "".join("; " + g for g in got)))

shown = [line for line in read("CLAUDE.md").split("\n") if line.startswith("- Evals: ")]
check(len(shown) == 2 and bool(RAN.fullmatch(shown[0])) and bool(SKIPPED.fullmatch(shown[1])),
      "CLAUDE.md shows the two forms, first ran, then skipped (found: %d)" % len(shown))

print("FAILED" if failed else "ALL PASSED")
sys.exit(1 if failed else 0)
EOF
```

   Run both and see **red**. `gh_api_read_tests.sh`: last line `FAILED: 156 of 178`. `changelog_tests.sh`: 28 `ok`,
   one `FAIL ` (`CLAUDE.md shows the two forms`), `FAILED`; its check of the CHANGELOG is green from the start, because no
   version above 0.12.0 exists yet, and the cases in the test show that it can fail. Commit the two files alone:
   `T116: test a plain read passes and releases name the evals`.

2. **Implement.** Make only these three edits, G1 and G2 in `plugins/delixcrew/scripts/bash_gate.py`, C1 in `CLAUDE.md`.

   **G1** (lines 54-63). Find:
```python
if re.search(r"\bgh\s+issue\s+(create|new|comment|edit)\b", checked) or (re.search(r"\bgh\s+api\b", checked)
                                                                 and re.search(r"\bissues\b", checked)):
    if "delixcrew" in checked.lower():
        deny(FEEDBACK_DENY)
    try:
        remotes = subprocess.run(["git", "-C", cwd, "remote", "-v"], capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError):
        remotes = ""
    if re.search(r"[/:]tahircengiz/delixcrew(\.git)?/?\s", remotes, re.I):
        deny(FEEDBACK_DENY)
```
   Replace:
```python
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
```

   **G2** (lines 450-451). Find:
```python
if subs & {"create", "new", "comment", "edit"} or (api and re.search(r"\bissues\b", checked)):
            deny(FEEDBACK_DENY)
```
   Replace:
```python
if subs & {"create", "new", "comment", "edit"}:
            deny(FEEDBACK_DENY)
        if api and not api_read and re.search(r"\bissues\b", checked):
            deny(ISSUES_DENY)
```

   **C1** `CLAUDE.md`. Find:
````text
## Trying the board and plugins by hand
````
   Replace:
````text
## Releases

Every delixcrew version above 0.12.0 has exactly one line in its CHANGELOG section that says whether the paid behaviour
evals (`claude plugin eval plugins/delixcrew`, README) ran for it, as one bullet that is not wrapped:

```text
- Evals: ran 2027-01-05, 6 of 6 passed.
- Evals: skipped, no skill, agent or hook text changed; 1 in a row.
```

- `ran`: the day of the run, not before the release below and later than the last run named here, and how many cases
  passed of all cases in `plugins/delixcrew/evals`. A failed case is written as it is (`5 of 6 passed`); the bullet that
  explains it is a separate one. A run of only some cases is `skipped`, with that as the reason.
- `skipped`: the reason without a `;`, then how many releases in a row had no run. A run starts the count again; the
  count began with the first version above 0.12.0.
- A bullet about a change to the evals themselves does not start with `Evals:`.
- The evals cost money: the maintainer decides on each release whether they run.

`bash tests/changelog_tests.sh` checks the line, counts the row itself, and fails when the newest section is not the
version in `plugin.json`. Older versions stay as they are.

## Trying the board and plugins by hand
````

3. **Green.** Run the Verification commands. Commit the two files by name:
   `T116: one plain read passes the feedback rule; releases name the evals`. Push, open the PR with `## How I tested` (the
   red and the green run of both tests).

## Verification command → expected output
1. `bash tests/gh_api_read_tests.sh | tail -n 1` → `ALL PASSED: 178`
2. `bash tests/changelog_tests.sh | tail -n 1` → `ALL PASSED`; `bash tests/changelog_tests.sh | grep -c '^ok '` → `29`
3. `bash tests/hook_tests.sh | grep -c '✘'`, `bash tests/gh_option_tests.sh | grep -c '✘'` and
   `bash tests/bash_gate_heredoc_tests.sh | grep -c '✘'` → `0` each
4. `bash tests/run_all.sh | tail -n 1` → `ALL PASSED: <n> test files, <s> s` (4 to 7 minutes: longer than the default Bash
   timeout)
5. `git log --reverse --name-status --format=%s origin/main..HEAD` → first `T116: test …` with only the two `A` test
   files, then the implementation commit with only `M CLAUDE.md` and `M plugins/delixcrew/scripts/bash_gate.py`

**App flow:** none: a hook script, a test and a repository note; the project has no `verify-app` skill.

## Review Focus
- Is there a command that `GH_API_READ` matches and that bash or zsh turns into a write, a second command or a file?
- Both places use the same `api_read`; neither may lose the check for a write.
- The pattern is matched against the raw command with only blanks, tabs and newlines cut at the ends, not against
  `checked` or the stripped text.
- ReDoS: x8 input stays under x12 time in every growth case.
- Limit to accept: the hook judges the command text. A `gh` replaced in `PATH` or by a shell function is out of its reach,
  as before.
- A release that forgets the line, copies the last count, wraps the line or bumps `plugin.json` without a section is red.
- Versions up to 0.12.0 give no finding, whatever they say about evals.
- The example lines in `CLAUDE.md` are read by the same patterns as the CHANGELOG, so the two cannot drift apart.

## Don'ts
- Untouchable: every other file under `plugins/**`, `.github/**`, `docs/delix/**`, every existing test, README, site,
  CHANGELOG, `plugin.json`.
- If a test looks wrong, **do not change it**: stop with `NEEDS_CONTEXT`.
- Do not widen the pattern, also not for a read that you would like to run.

## Report contract
`.delix/report.md` (≤ 1K tokens): status token · the `Red commit` line · the five Verification outputs · PR number ·
assumptions · every hook denial of your own commands.

## Release card texts (not part of this card)
Same place in both languages; line numbers against `c866a53`. Two documents already say "writing" calls and stay as they
are: `README.md:151-152`, `:458`, `site/index.html:464` and their Turkish twins. The Feedback
section names every `gh api … issues` call and has to change:
- `README.md:321`: "`gh issue create|comment|edit` and `gh api … issues` aimed at delixcrew" → "`gh issue
  create|comment|edit` and every `gh api` command that names `issues` and is not one plain read, aimed at delixcrew".
- `README.tr.md:322`: "`gh issue create|comment|edit` ve `gh api … issues` komutlarını" → "`gh issue create|comment|edit`
  komutlarını ve delixcrew'u hedefleyen, `issues` geçen ve tek bir düz okuma olmayan her `gh api` komutunu".
- `site/index.html:483`: "`gh issue create|comment|edit` calls and every `gh api` command that names `issues` and is not
  one plain read are denied too when aimed at delixcrew."
- `site/tr/index.html:483`: "delixcrew'u hedefleyen `gh issue create|comment|edit` çağrıları ve yine delixcrew'u
  hedefleyen, `issues` geçen ve tek bir düz okuma olmayan her `gh api` komutu da reddedilir."

CHANGELOG entry:

- **Reading issues with `gh api` is no longer denied** (🔐 T116): the Bash hook denied every `gh api` command that names
  `issues` and is aimed at delixcrew, reads too. Now one plain read passes: a single `gh api` command with a literal path
  under `repos/` or `search/` and read-only options, with at most a pipe into `head` or `tail`. Every other shape is
  denied as before (a field, an input file, another method, a variable, a second command), and the message shows the
  form that passes. The rules for `gh issue`, `gh label` and other `gh api` writes did not change.

**The Evals line.** The first release after this card needs the line. The lead asks the maintainer whether the evals run
for it (cost) and writes one of the two forms as the last bullet of the section.

## Lead check (prototype on `c866a53`, 2026-12-27)
The card's text alone was applied to a fresh copy of the base: 3 edits, every Find exactly once.
- Red: 156 of 178 and one `FAIL ` with 28 `ok`. Green: 178, and 29 `ok`; the same on Python 3.13.13.
- Full suite with the edits: 44 files, all passed, 197 s.
- Growth, x8 input, 14 shapes: all under x12; the largest took under 0.1 s over an empty call.
- Random commands (4 seeds, two of them with the final pattern; about 24 million tried): for each run up to 900 different
  shapes that the pattern accepts ran in bash and zsh with a stub that records the arguments; none was a write, a second
  call or a file. Two control patterns, loosened on purpose, gave 22 and 26 bad ones.
- The real gh 2.86 with a false token and a dead local proxy: every accepted form sends GET to api.github.com; `-f` and
  `-X POST` send POST. A path with `://` was read as a full URL, so the pattern refuses it.
- Architect: FIX (2 P1, 7 P2) on the two drafts, all applied; second read of this card ACCEPT, its one P2 is the backport
  limit above. Security: no finding in two reads, 🔐 HUMAN_APPROVAL for the protected path.

After sha256 (16 hex); a difference is not a failure by itself, the Verification outputs decide:
- `1d5cf1d2fd439a7a` `tests/gh_api_read_tests.sh`
- `27b2cebf2b2d4446` `tests/changelog_tests.sh`
- `0301da6cd3427500` `plugins/delixcrew/scripts/bash_gate.py`
- `27cde1ab900657e9` `CLAUDE.md`

## Review findings (filled by the lead)
- Round 1 (`5eec058`, PR #186): qa ACCEPT, security 🔐 HUMAN_APPROVAL for the protected path only; no findings. Lead: red
  at `d9845f4` (156 of 178; one FAIL), green at `5eec058` (178; ALL PASSED), `run_all.sh` 44 files, 216 s, CI green.
- Gate 2: maintainer 2026-12-27, squash merge on green CI; merged as `c6e0628`. No fix round.
