#!/usr/bin/env bash
# T121: in a card worktree bash_gate.py denies a write to a protected path also when a backslash newline stands between
# the characters of a redirect operator (K389), after a `$'...'` word with an escaped quote (K390), and when the path
# itself is written as `$'...'` or `$"..."`. Every command the rule denied before stays denied, ordinary commands stay
# allowed, and the check grows linearly.
# The hook gets sample JSON; none of the commands runs. Run: bash tests/redirect_split_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; C="$T/card"; N="$T/nocard"
mkdir -p "$C/.delix" "$C/docs/delix" "$C/auth" "$N"
for d in "$C" "$N"; do git -C "$d" init -q; done
echo "docs/delix/tasks/T121-x.md" > "$C/.delix/card"
printf '{"test_command":"true","protected_paths":["auth/**","scripts/x.py"],"test_paths":["tests/**"]}' \
  > "$C/docs/delix/delix.json"
python3 - "$ROOT" "$C" "$N" <<'PY'
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
root, card, nocard = sys.argv[1:4]
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(root, "tests"))
from timing_lib import attempts, best, run_hook
hook = os.path.join(root, "plugins/delixcrew/scripts/bash_gate.py")
B = "\\\n"  # a backslash newline
P = "auth/x.py"
DENY = "delixcrew: the command writes to a protected path (%s). Tier 3 path; human approval required."


def data(cwd, cmd):
    return json.dumps({"tool_name": "Bash", "cwd": cwd, "tool_input": {"command": cmd}})


DENIED = [
    # K389: the operator of the write itself
    "echo x >" + B + "|" + P, "echo x >" + B + "| " + P, "echo x >" + B + "&" + P, "echo x 1>" + B + "|" + P,
    "echo x >" + B + B + "|" + P, "echo x >" + B + "|" + B + P, "(echo x >" + B + "|" + P + " )",
    "echo x >" + B + ">" + P, "echo x &" + B + ">" + P, "echo x 1<" + B + ">" + P,
    # K389: an operator before the target of cp, mv or tee
    "cp a 2>" + B + "&1 " + P, "cp a &" + B + ">/dev/null " + P, "cp a >" + B + "|/dev/null " + P,
    "mv a 2>" + B + "&1 " + P, "echo x | tee >" + B + "&2 " + P, "echo x | TEE &" + B + ">/dev/null " + P,
    # K390: `;`, `&` or `|` after an escaped quote in $'...'
    "cp $'a\\'b;c' " + P, "cp $'a\\'b|c' " + P, "cp $'a\\'b&c' " + P, "mv $'a\\'b;c' " + P,
    "echo x | tee $'a\\'b;c' " + P, "cp $'a\\\\\\'b;c' " + P, "cp $'\\';' " + P, "cp b $'a\\'b;c' $'d\\'e|f' " + P,
    "cp -f $'a\\'b;c' " + P, "cp $'a\\'b\n;c' " + P,
    # a `$'` that opens no such word: the end of a plain quote, and a quote after `$$`
    "cp 'a$' $'b\\'c;d' " + P, "cp \"a$\" $'b\\'c;d' " + P, "cp \\$'a' $'b\\'c;d' " + P,
    "cp $$'a\\' $'b\\'c;d' " + P, "cp $$$'a\\'b;c' " + P, "cp $$$$'a\\' $'b\\'c;d' " + P,
    "cp $$'a\\'b;c' " + P,  # zsh reads `$'...'` after `$$`
    # a comment does not go on after its backslash newline
    "# x" + B + "cp a 2>" + B + "&1 " + P, "# x" + B + "tee $'a\\'b;c' " + P, "# x" + B + "echo x >" + B + "|" + P,
    # both forms in one command
    "cp $'a\\'b;c' 2>" + B + "&1 " + P,
    # the path itself as `$'...'` or `$"..."`
    "echo x >$'" + P + "'", "echo x > $'" + P + "'", "echo x >>$'" + P + "'", "echo x >|$'" + P + "'",
    "(echo x >$'" + P + "' )", "cp a $'" + P + "'", "mv a $'" + P + "'", "echo x | tee $'" + P + "'",
    "cp $'a\\'b;c' $'" + P + "'", "echo x >" + B + "|$'" + P + "'",
    "echo x >$\"" + P + "\"", "cp a $\"" + P + "\"", "echo x | tee $\"" + P + "\"",
    # denied before: still denied
    "echo x > " + P, "cp a " + P, "cp a " + B + P, "cp $$'a\\' $'b;c' " + P, "cp 'a;b' " + P, "cp $'a;b' " + P,
    "cp $$(ls|head) " + P,
]
ALLOWED = [
    "cp a b " + B + " c", "echo x >" + B + "|notes.md", "echo x >" + B + "&2", "ls 2>" + B + "&1",
    "cp $'a\\'b;c' notes.md", "cp a b 2>" + B + "&1; cat " + P, "cp $'a' b; cat " + P, "cp $'a\\\\' b; cat " + P,
    "cp $'a\\'b' c; cat " + P, "cp 'a$' b; cat " + P + " 'c'", "cp a $$'b' c; cat " + P,
    "cp a b.$$; cat " + P, "cp a b &" + B + "& cat " + P, "cp a b |" + B + "| cat " + P,
    "grep -n x " + B + "  " + P + " " + B + "  | head -5", "printf $'a\\'b\\n' >notes.md",
    "git diff --stat " + B + "  -- " + P, "cat " + P + " 2>" + B + "&1 | tail -n 3", "echo 'cost: 5$' && cat " + P,
    "python3 -c $'print(1>0)\\nprint(\\'a\\')'", "cat >notes.md <<'EOF'\nrun a " + B + "  --b\nEOF",
    "echo x >$'notes.md'", "cp a $\"notes.md\"; cat $'" + P + "'", "cat $'" + P + "' >notes.md", "cat $\"" + P + "\"",
    "for f in a b; do " + B + "  cat auth/$f; done", "echo $'a\\'b' | tee -a notes.md; cat " + P,
]
cases = [(card, c, "'" + P + "' ~ auth/**") for c in DENIED]
cases += [(card, c, "'scripts/x.py' ~ scripts/x.py") for c in
          ("echo x >" + B + "|scripts/x.py", "cp a 2>" + B + "&1 scripts/x.py", "cp $'a\\'b;c' scripts/x.py")]
cases += [(card, c, None) for c in ALLOWED]
cases += [(nocard, c, None) for c in ("echo x >" + B + "|" + P, "cp $'a\\'b;c' " + P)]


def check(case):
    cwd, cmd, want = case
    p = subprocess.run([sys.executable, hook], input=data(cwd, cmd), capture_output=True, text=True)
    out = json.loads(p.stdout)["hookSpecificOutput"] if p.stdout.strip() else {}
    got = out.get("permissionDecisionReason", "") if out.get("permissionDecision") == "deny" else None
    ok = p.returncode == 0 and got == (None if want is None else DENY % want)
    return ok, "%s %s [%s]: %s%s" % ("ok  " if ok else "FAIL", "allow" if want is None else "deny ",
                                     os.path.basename(cwd), ascii(cmd)[1:-1],
                                     "" if ok else " (got: %s, exit %d%s)" % (got, p.returncode, p.stderr[-300:]))


with ThreadPoolExecutor(min(8, os.cpu_count() or 1)) as ex:
    results = list(ex.map(check, cases))
# growth: x8 input, ratio at most 12 (linear is about 8)
UNITS = {"split operators": ("echo x ", ">" + B), "split operators after cp": ("cp a ", "2>" + B + "&1 "),
         "backslash newlines": ("cp a", B), "escaped quotes": ("cp $'", "\\'"), "words": ("cp ", "$'a\\'b;c' "),
         "open words": ("cp ", "$'\\'"), "openings": ("cp ", "$'"), "process ids": ("cp ", "$$"),
         "process ids before a parenthesis": ("cp ", "$$("), "cp in open words": ("", "cp $'\\'"),
         "backslash newlines before cp": ("# x", B + "cp a")}


def growth(name, start, unit):
    def once():
        base = best(run_hook(hook, data(card, "ls")), 3)
        probe = [data(card, start + unit * k) for k in (5000, 40000)]
        small, large = (max(best(run_hook(hook, p, 60), 3) - base, 0.001) for p in probe)
        ok = large < 12 * max(small, 0.02)
        return ok, "%s growth %s: t(5000)=%.3fs t(40000)=%.3fs base=%.3fs" % (
            "ok  " if ok else "FAIL", name, small, large, base)
    return attempts(once)


results += [growth(name, *u) for name, u in UNITS.items()]
print("\n".join(line for _, line in results))
bad = sum(not ok for ok, _ in results)
print("FAILED: %d of %d" % (bad, len(results)) if bad else "ALL PASSED: %d" % len(results))
sys.exit(1 if bad else 0)
PY
