#!/usr/bin/env bash
# T118: the security role's Bash calls pass bash_gate.py only when every command of the line has a listed name and
# listed options in a plain form, and git never starts in a directory that is a repository without .git. A call that the
# hook cannot read is denied in every session. The hook gets sample JSON; no sample command runs.
# Run: bash tests/reviewer_shell_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; T="$(cd "$T" && pwd -P)"
mkdir -p "$T/r/sub/objects" "$T/r/sub/in" "$T/r/~/objects" "$T/r/=sub/objects" "$T/r/c" "$T/r/docs" "$T/n" "$T/y"
git -C "$T/r" init -q
touch "$T/y/trivy.yaml"
for d in sub '~' '=sub' c; do echo "ref: refs/heads/main" > "$T/r/$d/HEAD"; done
echo ../.git > "$T/r/c/commondir"
ln -s sub/in "$T/r/link"
mkdir -p "$T/w/.delix" "$T/w/docs/delix"  # a card worktree
git -C "$T/w" init -q
echo docs/delix/tasks/T900-x.md > "$T/w/.delix/card"
echo '{"protected_paths":["scripts/**"]}' > "$T/w/docs/delix/delix.json"
python3 - "$ROOT" "$T" <<'PY'
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
root, tmp = sys.argv[1:3]
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(root, "tests"))
from timing_lib import attempts, best, run_hook
hook = os.path.join(root, "plugins/delixcrew/scripts/bash_gate.py")
# a repository with bare ones in its tree, no repository, a card worktree, a tree with a trivy.yaml
R, N, W, Y = (os.path.join(tmp, d) for d in "rnwy")
ROLE = "delixcrew: role 'security' may run only read-only scanners and git read commands "
UNREAD = "delixcrew: the hook could not read this tool call"


def data(cwd, cmd, agent="delixcrew:security"):
    return json.dumps({"tool_name": "Bash", "agent_type": agent, "cwd": cwd, "tool_input": {"command": cmd}})


ALLOW = r"""
git diff main...HEAD
git -C docs log --oneline -5
git -C /tmp/wt diff --stat main...HEAD -- src
git diff a..b -- 'src/*.py' src/*.ts
git show HEAD~1:README.md | head -40
git show --format='%H %an' -s HEAD^
git log -S'x y' -n 3 --format=%h
git diff --no-index a b
git grep -nE 'a|b' -- src
git status --short; git rev-parse HEAD
git ls-files docs
grep -rnE "a|b\.c$" --include=*.py src | grep -v test | sort -u | head -20
grep -n 'a > b; rm x & $(y) `z`' f
grep -n -e 'x' -A3 -B 2 f 2>/dev/null
grep -c rm f || echo "none: $?"
grep -n "a\$?" f
rg -n --glob '!*.md' -e "x|y" src 2>&1 | tail -n 5
rg --files --hidden -g '*.yml'
cat -n a && echo ---- && wc -l b
sed -n '10,20p;$p' f
cut -d: -f1 f | sort | uniq -c | sort -rn
find . -maxdepth 2 -name '*.sh' -not -path './x/*'
ls -la docs 2> /dev/null
jq -r '.a[]' f.json
jq . env*.json
git log --format='%h %s 100%'
gitleaks detect --no-git --no-banner --redact --source docs
gitleaks detect --source . --log-opts=main..HEAD
gitleaks detect --log-opts='--all -n 5 HEAD~3..HEAD' --redact
gitleaks git --no-banner .
gitleaks version
semgrep --version 2>&1 | head -1; trivy --version; pip-audit --version; bandit --version
semgrep scan --config p/python --metrics=off --quiet src
semgrep scan --config r.yml --error src
trivy fs --scanners vuln,secret --quiet .
pip-audit -r requirements.txt --disable-pip --no-deps
osv-scanner --lockfile=package-lock.json
bandit -q -ll -r src
python3 -I -m pip index versions requests
""".strip().split("\n") + ["ls\ncat a\n", "grep -n 'a\nb' f"]
DENY = r"""
python3 x.py
python3 -I -m pip index versions --index-url=x
python3 -m pip index versions x
python3 -I -m pip install x
ls; python3 x.py
ls && ./x.sh
ls || sh x.sh
ls | sh
ls & ./x.sh
ls;; ls
; ls
| ls
./cat a
X=1 cat a
env cat a
cd docs && git diff
for f in a; do cat a; done
{ ls; }
(ls)
! ls
cat $(./x.sh)
cat `./x.sh`
cat "$(./x.sh)"
cat "`./x.sh`"
cat "\\$(./x.sh)"
cat <(./x.sh)
cat =(./x.sh)
cat =x
cat $X
cat "$X"
cat ${X}
cat $'a'
cat {a,b}
cat a\ b
cat a # b
cat 'a
cat "a
cat < a
cat <<< a
ls > f
ls >f
ls 2> f
ls 2>/dev/nullx
ls 2>&1f
ls &> f
ls >> f
cat *
cat ?x
cat ~/x
cat ^x
cat [a-]*
cat -*
rm x
sed -i s/a/b/ f
sed -n '1w f' a
sed -n 1p -i a
sed 1p a
sort -o f a
sort --compress-program=x a
sort -no f a
uniq a b
tee f
xargs rm
awk 1 a
find . -delete
find . -exec x {} +
find . '-exec' x ';'
find . -name -exec x ';'
find . -fprint f
grep --filter=sh:sh x .
grep --config=f x .
grep --pager=x a .
grep '--filter=sh:sh' x .
grep -""-filter=sh:sh x .
grep -e --filter=sh:sh x .
grep -e -- --filter=sh:sh x .
grep -zr x .
rg --pre ./x.sh a
rg --pre=./x.sh a
rg --hostname-bin=./x.sh a
rg -z a
rg -g --pre=./x.sh a
jq -n env
jq -n e*
jq -n 'import "a" as a; a::b'
jq 'include "a"; b' f
jq -n '$ENV.HOME'
git push
git commit -m x
git config -l
git -c diff.external=x diff
git --git-dir=sub diff
git --exec-path=. diff
git -C docs -C sub diff
git -C docs push
git diff --output=f
git diff --outpu=f
git diff --ext-diff
git diff -Of
git log --show-signature
git log --format=%G?
git log --pretty='%GG'
git log --format=%+G?
git log --pretty='%-GG'
git log '--format=% GS'
git log --format=%*
git log --format="%$?"
git -C "$?" diff a b
git -C "a$?" diff a b
git log --textconv
git grep -O./x.sh a
git grep -nO./x.sh a
git grep --open-files-in-pager=x a
git grep --open=x a
git show --output f HEAD
git diff --submodule=diff
git -C sub diff a b
git -C sub/in diff a b
git -C ./docs/../sub log
git -C link diff a b
git -C '~' diff a b
git -C c diff a b
git -C su* diff a b
git -C "" -C sub diff a b
gitleaks detect --report-path f
gitleaks detect -r f
gitleaks detect -vr f
gitleaks detect --log-opts=--output=f
gitleaks detect --log-opts='HEAD --ext-diff'
gitleaks detect --log-opts HEAD
gitleaks detect --source sub
gitleaks detect --source=sub
gitleaks detect -s sub
gitleaks detect -ssub
gitleaks detect -s=sub
gitleaks detect -vssub
gitleaks detect -s==sub
gitleaks detect --source "$?"
gitleaks git "$?"
gitleaks detect --log-opts=main*
gitleaks detect --log-opts=a?
gitleaks detect --log-opts="a $?"
gitleaks detect --source su*
gitleaks git sub
gitleaks
semgrep scan --autofix --config r.yml .
semgrep scan --config r.yml --output f .
semgrep scan --json-output=f .
semgrep login
semgrep ci
semgrep --quiet ci
semgrep -- login
semgrep --config r.yml src
semgrep scan --config r.yml sub
trivy plugin run x
trivy --quiet plugin run x
trivy image x
trivy fs --output f .
trivy fs sub
pip-audit -r requirements.txt
pip-audit -r requirements.txt --disable-pip
pip-audit -r requirements.txt --disable-pip --no-deps .
pip-audit -r r*.txt --disable-pip --no-deps
pip-audit --fix
pip-audit .
osv-scanner fix x
osv-scanner scan -r .
bandit -r . -o f
""".strip().split("\n") + ["ls\npython3 x.py", "ls \\\n-l", "cat a\r", "cat a\x0b-b", "cat \u00a0", "", " ", "\n"]
cases = [(R, c, None, "delixcrew:security") for c in ALLOW] + [(R, c, ROLE, "delixcrew:security") for c in DENY]
cases += [(os.path.join(R, "sub"), "git diff a b", ROLE, "security"),
          (os.path.join(R, "docs"), "git diff", None, "security"),
          (os.path.join(R, "sub"), "gitleaks detect --redact", ROLE, "security"),
          (N, "git diff --no-index a b", None, "security"), (Y, "trivy fs .", ROLE, "security"),
          (R, "ls", "delixcrew: role 'delixcrew:qa' is read-only", "delixcrew:qa"), (R, "ls; python3 x.py", None, ""),
          (W, "ls; python3 x.py", None, ""),
          (W, "echo x > scripts/a", "delixcrew: the command writes to a protected", "")]
DEEP = '{"tool_name":"Bash","tool_input":{"command":"ls","x":%s1%s}}' % ("[" * 300000, "]" * 300000)
cases += [(d, raw, UNREAD, None) for d in (W, R, N) for raw in ("not json", "", DEEP)]


def check(case):
    cwd, cmd, msg, agent = case
    p = subprocess.run([sys.executable, hook], input=cmd if agent is None else data(cwd, cmd, agent),
                       capture_output=True, text=True, cwd=cwd,
                       env={k: v for k, v in os.environ.items() if k != "CLAUDE_PROJECT_DIR"})
    out = json.loads(p.stdout)["hookSpecificOutput"] if p.stdout.strip() else {}
    got = out.get("permissionDecisionReason", "") if out.get("permissionDecision") == "deny" else None
    ok = p.returncode == 0 and (got is None if msg is None else (got or "").startswith(msg))
    return ok, "%s %s [%s] %s%s" % (
        "ok  " if ok else "FAIL", "allow" if msg is None else "deny ", agent, ascii(cmd)[:120],
        "" if ok else " (got: %s, exit %d%s)" % (got, p.returncode, p.stderr[-300:]))


with ThreadPoolExecutor(min(8, os.cpu_count() or 1)) as ex:
    results = list(ex.map(check, cases))
# growth: with and without a last word that the plain form does not know; x8 input, ratio at most 12 (linear is about 8)
UNITS = {"words": ("cat", " a"), "options": ("cat", " -n"), "letters": ("cat ", "a"), "cluster": ("cat -", "n"),
         "quotes": ("cat ", "'a'"), "open quotes": ("cat ", "'a"), "double": ("cat ", '"a$"'),
         "open double": ("cat ", '"a'), "dashes": ("cat", " --"),
         "escapes": ('cat "', "\\"), "dollars": ('cat "', "$|"), "wild": ("cat a", "*"), "blanks": ("cat", " \t"),
         "commands": ("ls", "; ls"), "newlines": ("ls", "\n"), "null": ("ls", " 2>/dev/null"),
         "null blanks": ("ls >", " \t"), "git calls": ("ls", "; git log"),
         "revs": ("gitleaks git --log-opts='", "a "), "rev blanks": ("gitleaks git --log-opts='a", " "),
         "rev digits": ("gitleaks git --log-opts='", "-1"),
         "sed": ("sed -n '", "1,2p;"), "sed digits": ("sed -n '", "1"),
         "path": ("git -C a", "/a")}


def growth(name, start, unit, tail):
    def once():
        base = best(run_hook(hook, data(N, "ls")), 3)
        end = "'" if start.endswith("'") or "='" in start else ""
        probe = [data(N, start + unit * k + end + tail) for k in (2500, 20000)]
        small, large = (max(best(run_hook(hook, p, 60), 3) - base, 0.001) for p in probe)
        return large < 12 * max(small, 0.02), "growth %s%s: t(2500)=%.3fs t(20000)=%.3fs base=%.3fs" % (
            name, tail, small, large, base)
    ok, line = attempts(once)
    return ok, ("ok   " if ok else "FAIL ") + line


results += [growth(name, *u, tail) for name, u in UNITS.items() for tail in (" $", "")]
print("\n".join(line for _, line in results))
bad = sum(not ok for ok, _ in results)
print("FAILED: %d of %d" % (bad, len(results)) if bad else "ALL PASSED: %d" % len(results))
sys.exit(1 if bad else 0)
PY
