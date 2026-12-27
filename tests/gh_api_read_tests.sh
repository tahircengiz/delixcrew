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
