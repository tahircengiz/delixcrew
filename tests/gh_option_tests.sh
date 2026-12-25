#!/usr/bin/env bash
# bash_gate.py finds the gh command word behind the options that may stand before it: `gh -R <repo> pr merge`,
# `gh issue --title "a b" create`, `gh -X POST api ...` (gh 2.86 runs each of these forms). Merge rule: card worktree
# only. Feedback and triage rules: every session, only for delixcrew. The hook gets sample JSON; no gh command runs.
# Run: bash tests/gh_option_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
mkdir -p "$T/w/.delix" "$T/w/docs/delix" "$T/r" "$T/n" "$T/b"
for d in w r n b; do git -C "$T/$d" init -q && git -C "$T/$d" symbolic-ref HEAD refs/heads/claude/t1; done
echo "docs/delix/tasks/T001-x.md" > "$T/w/.delix/card"
printf '{"default_branch":"main"}' > "$T/w/docs/delix/delix.json"
echo ".delix/" >> "$T/w/.git/info/exclude"
git -C "$T/r" remote add origin https://github.com/tahircengiz/delixcrew.git
printf '[remote "origin"]\n\turl = https://example.com/\377.git\n' >> "$T/b/.git/config"
git -C "$T/n" remote add origin https://example.com/o/other.git
python3 - "$ROOT" "$T" <<'PY'
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
root, tmp = sys.argv[1:3]
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(root, "tests"))
from timing_lib import attempts, best, run_hook
hook = os.path.join(root, "plugins/delixcrew/scripts/bash_gate.py")
W, R, N, B = (os.path.join(tmp, d) for d in "wrnb")  # a card worktree, a delixcrew remote, another one, not UTF-8
MERGE = "delixcrew: gate 2 (merge) is the user's; an implementer session does not run gh pr merge"
FEEDBACK = "delixcrew: feedback is sent only by the user from their own terminal"
TRIAGE = "delixcrew: triage decisions are applied only by the user from their own terminal"
REPO = "delixcrew: writes to the delixcrew GitHub repository"
PUSH = "delixcrew: an implementer session pushes only its own card branch"
DX = "tahircengiz/delixcrew"


def data(cwd, cmd):
    return json.dumps({"tool_name": "Bash", "cwd": cwd, "tool_input": {"command": cmd}})


# every place gh accepts an option before the subcommand; {g} is the group, {s} the subcommand and its arguments
FORMS = ["gh -R {r} {g} {s}", "gh -R{r} {g} {s}", "gh -R={r} {g} {s}", "gh --repo {r} {g} {s}", "gh --repo={r} {g} {s}",
         "gh {g} -R {r} {s}", "gh {g} -R{r} {s}", "gh {g} --repo {r} {s}", "gh {g} --repo={r} {s}",
         "gh --help=false -R {r} {g} {s}", "gh -R {r} {g} --help=false {s}", "gh -R x/y -R {r} {g} {s}",
         "gh -R '{r}' {g} {s}", "gh --repo=\"{r}\" {g} {s}", "gh -R {r} \\\n  {g} {s}", "gh {g} \\\n  -R {r} \\\n  {s}",
         "/usr/bin/gh -R {r} {g} {s}", "cd /tmp && gh -R {r} {g} {s}", "echo \"$(gh -R {r} {g} {s})\"",
         "bash -c 'gh -R {r} {g} {s}'"]
cases = []  # (name, cwd, command, expected message or None for allow)
for f in FORMS:
    for cwd, r, g, s, msg in ((W, "o/r", "pr", "merge 5", MERGE), (N, DX, "issue", "create -t x -b y", FEEDBACK),
                              (N, DX, "issue", "close 9", TRIAGE), (N, DX, "label", "create x", TRIAGE)):
        c = f.format(r=r, g=g, s=s)
        cases.append((c, cwd, c, msg))
for c, cwd, msg in (
        # an option of the subcommand itself, before the group or the subcommand; its value may hold a blank
        ("gh --subject 'a b' pr merge 5", W, MERGE), ("gh pr -t 'a b' merge 5", W, MERGE),
        ("gh pr --match-head-commit abc merge 5", W, MERGE),
        ("gh issue --title 'a b' create -R " + DX, N, FEEDBACK), ("gh -t x issue comment 9 -R " + DX, N, FEEDBACK),
        ("gh --reason 'not planned' issue close 9 -R " + DX, N, TRIAGE),
        # the value of an option is one of the words the rule looks for
        ("gh -R pr pr merge 5", W, MERGE), ("gh -R gh pr merge 5", W, MERGE),
        ("gh -t issue issue edit 9 -R " + DX, N, FEEDBACK),
        # a process substitution as the value (bash and zsh; `=(...)` is zsh)
        ("gh -F <(echo x) pr merge 5", W, MERGE), ("gh pr -F =(echo x) merge 5", W, MERGE),
        ("gh issue -F <(echo x) create -t y", R, FEEDBACK), ("cat < <(gh -R o/r pr merge 5)", W, MERGE),
        ("gh -F<(echo x) pr merge 5", W, MERGE), ("gh pr --body-file=<(echo x) merge 5", W, MERGE),
        # text right after the `)` that ends the substitution early is still read as a command word
        ("cat <(case x in x)gh -t 'a b' pr merge 5;; esac)", W, MERGE),
        ("cat <(case x in x)git -c 'user.name=a b' push origin HEAD:main;; esac)", W, PUSH),
        ("cat =(case x in x)git -c 'user.name=a b' push origin HEAD:main;; esac)", W, PUSH),
        ("git --namespace''=<(echo x) push origin HEAD:main", W, PUSH),
        # the remote names delixcrew, the command does not
        ("gh --title x issue create", R, FEEDBACK), ("gh --reason completed issue close 9", R, TRIAGE),
        ("gh --color fff label create x", R, TRIAGE),
        # gh api takes its options before `api` too
        ("gh -X POST api repos/" + DX + "/issues", N, FEEDBACK),
        ("gh --hostname github.com api -X POST repos/" + DX + "/labels", N, TRIAGE),
        ("gh --method PUT api repos/" + DX + "/rulesets/1", N, REPO),
        # denied before this rule
        ("gh pr merge 5", W, MERGE), ("gh pr -R o/r merge 5", W, MERGE), ("gh pr --admin merge 5", W, MERGE),
        ("gh pr -- merge 5", W, MERGE), ("GH PR MERGE 5", W, MERGE), ("gh pr checks 7 && gh pr merge 7", W, MERGE),
        ("gh issue create -R " + DX, N, FEEDBACK), ("gh issue close 9 -R " + DX, N, TRIAGE),
        ("gh label list -R " + DX, N, TRIAGE), ("echo 'gh issue create' " + DX, N, FEEDBACK),
        # free commands
        ("gh pr create --title x --body-file b.md", W, None), ("gh pr list", W, None), ("gh -R o/r pr view 5", W, None),
        ("gh -R o/r pr create --title 'pr merge'", W, None), ("gh --repo=o/r pr checks 5", W, None),
        ("gh pr -R o/r view 5", W, None), ("gh -R o/r pr list; echo merge", W, None),
        ("gh -R o/r pr list --search merge", W, None), ("gh -R o/r run list && git log --grep merge", W, None),
        ("gh pr -R o/r list\nmerge", W, None),
        ("gh -R o/r issue create -t x", W, None), ("gh -R o/r pr merge 5", N, None),
        ("gh -R " + DX + " issue list", N, None), ("gh -R " + DX + " issue view 9", R, None),
        ("gh issue -R " + DX + " list --search create", R, None), ("gh -R " + DX + " pr view 5", R, None),
        ("gh -R " + DX + " pr create --label bug", R, None), ("gh -R " + DX + " search issues close", R, None),
        ("gh pr create --title '[gh] label sync'", R, None), ("git commit -m 'Support GH label sync'", R, None),
        ("gh pr create --title 'Document GH API' -F body.md", R, None), ("gh issue list", B, None),
        ("git log --grep 'support gh, label names'", R, None),
        ("gh -R o/other issue create -t x", N, None), ("gh -R o/other label create x", N, None),
        ("gh --hostname github.com api repos/" + DX + "/pulls", R, None),
        ("gh --method GET api repos/" + DX + "/pulls", R, None)):
    cases.append((c, cwd, c, msg))


def check(case):
    name, cwd, cmd, msg = case
    p = subprocess.run([sys.executable, hook], input=data(cwd, cmd), capture_output=True, text=True)
    out = json.loads(p.stdout)["hookSpecificOutput"] if p.stdout.strip() else {}
    got = out.get("permissionDecisionReason", "") if out.get("permissionDecision") == "deny" else None
    ok = p.returncode == 0 and (got is None if msg is None else (got or "").startswith(msg))
    return ok, "%s %s [%s]: %s%s" % ("\u2714" if ok else "\u2718", "allow" if msg is None else "deny ",
                                     os.path.basename(cwd), name.replace("\n", "\\n"),
                                     "" if ok else " (got: %s, exit %d%s)" % (got, p.returncode, p.stderr[-300:]))


with ThreadPoolExecutor(min(8, os.cpu_count() or 1)) as ex:
    results = list(ex.map(check, cases))
# growth: the scan reads each word once; x8 input, ratio at most 12 (linear is about 8)
UNITS = {"options": "-a ", "options and gh": "gh -a ", "gh as a value": "-R gh ", "group as a value": "gh -R pr ",
         "group and option": "gh pr -a ", "quoted value": "gh -t 'a b' issue ", "open quote": "gh -t \" issue ",
         "backslashes": "gh -t \\\\\" issue ", "substitution": "gh -R $(gh issue ", "dashes": "gh --------",
         "process substitution": "gh -F <(gh issue ", "joined substitutions": "<(x)"}


def growth(name, unit, cwd):
    def once():
        base = best(run_hook(hook, data(cwd, "ls")), 3)
        small, large = (max(best(run_hook(hook, data(cwd, "gh " + unit * k + DX + " issue"), 60), 3) - base, 0.001)
                        for k in (2500, 20000))
        ok = large < 12 * max(small, 0.02)
        return ok, "%s growth %s [%s]: t(2500)=%.3fs t(20000)=%.3fs base=%.3fs" % (
            "\u2714" if ok else "\u2718", name, os.path.basename(cwd), small, large, base)
    return attempts(once)


for name, unit in UNITS.items():
    results.append(growth(name, unit, W if name in ("group as a value", "group and option") else R))
print("\n".join(line for _, line in results))
sys.exit(0 if all(ok for ok, _ in results) else 1)
PY
