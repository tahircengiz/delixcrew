# T121 🔐 — The Bash write rule reads a split redirect operator and `$'…'` words

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T121 | S | 3 | backend | 78 | open |

**🔐 Approved:** 2026-12-27 tahircengiz (gate 1 with the quoted target, W3)

> 🔐 Tier 3: `plugins/delixcrew/scripts/bash_gate.py` is a protected path (`docs/delix/delix.json`). Without the
> `**🔐 Approved:**` line above, stop with `NEEDS_CONTEXT`.
>
> **Base:** `d21650b` (0.13.1, with T118 and T119). If main's `bash_gate.py` changes before the dispatch, the lead
> refreshes the line numbers and the sha256s and applies the card once more.
>
> **Private until released (K418, as T112).** The third form below is not in Known limits. This text, the test and the fix
> stay in local commits and reach GitHub in one push, when the release card that ships them is ready. For this card that
> replaces the skill's "commit the approval to main". The lead:
> 1. opens the worktree: `git worktree add .claude/worktrees/delix-T121 -b worktree-delix-T121 origin/main`;
> 2. commits there, and on no other branch that is pushed, the refreshed card with its Approved line and the dispatch file
>    as one commit `<c>`; records on main name only K389 and K390;
> 3. has the session opened in that folder, not in a new worktree;
> 4. reviews the local head `<sha>` before the push: `commits.txt` from `<c>..<sha>`, the diff from `git diff <c> <sha>`,
>    and `git diff --name-only <c> <sha> -- docs/delix` must be empty. After a rebase `<c>` is taken again;
> 5. sends findings in full to the card session and keeps them in the note outside the repository; the section at the end is
>    filled after the merge.

**Goal (1 sentence):** In a card worktree the Bash hook also denies a write to a protected path when a backslash newline
stands between the characters of a redirect operator (K389), when a `$'…'` word with an escaped quote stands before the
target of `cp`, `mv` or `tee` (K390), or when the target is written as `$'path'` or `$"path"`: it is then read as
`'path'` and `"path"` are (the quoted target). ·
**Spec:** none (size S; gate 1 is this card's approval). Source: intake I035 (T064.R1.2, T064.R2.1), `accept` by the
maintainer: fix the code, not only the text. The quoted target was found while this card was written.

**Today** (reproduced on `d21650b`; K389 and K390 are written in README, Known limits). With `auth/**` protected these
pass the hook and write the file (`⏎` is a newline):

| Form | Command | bash 3.2 | zsh |
|---|---|---|---|
| K389, the write itself | `echo x >\⏎\|auth/x.py`, `echo x >\⏎&auth/x.py` | writes | rejects |
| K389, before the target | `cp a 2>\⏎&1 auth/x.py`, `cp a &\⏎>/dev/null auth/x.py`, the same with `mv`, `tee` | writes | rejects |
| K390 | `cp $'a\'b;c' auth/x.py`, also with `\|` or `&`, and with `mv`, `tee` | writes | writes |
| Quoted target | `echo x >$'auth/x.py'`, `cp a $'auth/x.py'`, also `>>`, `>\|`, `mv`, `tee` | writes | writes |
| Quoted target | the same with `$"auth/x.py"` | writes | does not write this file |

`>\⏎>`, `&\⏎>` and `<\⏎>` in front of the file are denied already, because the rule reads the second character as an
operator of its own.

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `tests/redirect_split_tests.sh`
- Modify 🔐: `plugins/delixcrew/scripts/bash_gate.py` (W1, W2 and W3, all in the protected-path write check)

**Docs/site:** none in this card; README, CHANGELOG and version go with the release card that ships it (exact places at the
end). Until that release, Known limits stays true for the published version.

## Interfaces
- Produced: `_LIST`, `_AWORDS`, `_joined`, `_plain` inside `bash_gate.py`. The deny message stays byte for byte.
- Consumed, unchanged: `_REDIR`, `matches`, `deny`, the loop over `targets` and its T093 part.

## Global Constraints
- Python 3.9 standard library only; no new import; English; added lines have at most 120 characters.
- **Only additions to what is read:** the command as it is goes through the old patterns unchanged, so every command
  denied before is denied after. The two new readings and W3 only add targets.
- No other rule of the hook changes: `bash_argv`, `words` and the push, commit and `gh` rules stay as they are.

## How it works
The check collects target words from the command text. It now reads three texts:
1. the command as it is, with the old patterns;
2. `_joined`: each backslash newline is gone, as the shell reads it. An escaped pair (`\\`, `\'`) is skipped as a pair, so
   `\\⏎` is no continuation. A backslash newline right before `cp`, `mv` or `tee` stays: at the end of a comment it
   continues nothing, and the command name must stay a word of its own;
3. `_plain`: `_joined` with each `$$` as a digit. In `$$'a\'` bash reads a plain quote after the process id, zsh a `$'…'`
   word; 2 is zsh's reading, 3 is bash's. `$$(` stays, since zsh reads `(a|b)` there.

A target that begins with `$'` or `$"` is then also checked without its `$` (W3); the loop strips the quotes as before.
A command that zsh reads differently (`$"…"`) is denied too.

In 2 and 3 the word list after `cp`, `mv` or `tee` knows `$'…'` as one unit that ends at the first quote no backslash
escapes.

## Steps
Base `d21650b`; line numbers are against it (see above). Use the Edit tool: the hook denies shell
writes to this path. Every Find occurs exactly once; if one does not match, stop with `NEEDS_CONTEXT`.

1. **Failing test.** Create the file with exactly this text:
<!-- NEWFILE tests/redirect_split_tests.sh -->
```bash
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
```

   Run it and see **red**: last line `FAILED: 50 of 100`; every `FAIL` line is a `deny` case with `got: None`. Commit it
   alone: `T121: test split operators and dollar quotes at a protected target`. Do not push yet.

2. **Implement.** Make only these three edits in `plugins/delixcrew/scripts/bash_gate.py`.

   **W1** (lines 702-705): the comment, the shared list and the second pattern.
<!-- EDIT plugins/delixcrew/scripts/bash_gate.py -->
Find:
```python
# class, a bounded repeat or a quote scan (ReDoS), and a substitution ends at its first `)` even inside quotes; each
# distinct target is matched once.
_WORDS = re.compile(r"""\b(?:cp|mv|tee)\b((?:[$<>]\([^()]*\)|`[^`]*`"""
                    r"""|&?[<>]+[&|!]{0,2}|[^;&|\\'"]|\\[\s\S]|'[^']*'|"(?:[^"\\]|\\[\s\S])*"|['"\\])*)""", re.I)
```
   Replace:
```python
# class, a bounded repeat or a quote scan (ReDoS), and a substitution ends at its first `)` even inside quotes; each
# distinct target is matched once.
# T121: the text is read as it is and, with `_AWORDS`, without its backslash newlines, which bash drops also between the
# characters of an operator (K389); there a `$'...'` word ends at its first quote no backslash escapes (K390).
_LIST = (r"""[$<>]\([^()]*\)|`[^`]*`"""
         r"""|&?[<>]+[&|!]{0,2}|[^;&|\\'"]|\\[\s\S]|'[^']*'|"(?:[^"\\]|\\[\s\S])*"|['"\\]""")
_WORDS = re.compile(r"\b(?:cp|mv|tee)\b((?:" + _LIST + ")*)", re.I)
_AWORDS = re.compile(r"\b(?:cp|mv|tee)\b((?:\$'(?:[^'\\]|\\[\s\S])*'|" + _LIST + ")*)", re.I)
```

   **W2** (lines 707-711): the same collection, run over the three texts.
<!-- EDIT plugins/delixcrew/scripts/bash_gate.py -->
Find:
```python
targets = [m.group(1) for m in re.finditer(r">>?\s+([^\s;&|]+)", cmd)]
targets += [p for m in _REDIR.finditer(cmd) for p in (m.group(1), *re.split(r"[()`]+", m.group(1)))]
for m in _WORDS.finditer(cmd):
    targets += [w for w in re.split(r"[\s;&|]+", m.group(1)) if w]
    targets += [w.strip("()`'\"") for w in re.split(r"[\s<>;&|]+", m.group(1)) if w]
```
   Replace:
```python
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
```

   **W3** (line 712, right after W2): the quoted target.
<!-- EDIT plugins/delixcrew/scripts/bash_gate.py -->
Find:
```python
for t in dict.fromkeys(targets):
```
   Replace:
```python
targets += [t[1:] for t in targets if t[:2] in ("$'", '$"')]  # these quote as '...' and "..." do
for t in dict.fromkeys(targets):
```

3. **Green.** Run Verification 1 to 4. Commit the file by name:
   `T121: the write rule reads split operators and dollar quotes (I035)`. Run
   Verification 5. **Stop and report; do not push.** After the lead's message that the release card is ready: push once, in
   a Bash call of its own, and open the PR with `## How I tested` (the red and the green run).

## Verification command → expected output
1. `bash tests/redirect_split_tests.sh | tail -n 1` → `ALL PASSED: 100`
2. `bash tests/redirect_gate_tests.sh | tail -n 1` → `ALL PASSED` (the rule's old cases and its 14 growth checks)
3. `bash tests/hook_tests.sh | grep -c '✘'`, `bash tests/bash_gate_heredoc_tests.sh | grep -c '✘'` and
   `bash tests/subdir_gate_tests.sh | grep -c '✘'` → `0` each
4. `bash tests/run_all.sh | tail -n 1` → `ALL PASSED: <n> test files, <s> s` (4 to 7 minutes: longer than the default Bash
   timeout)
5. `git log --reverse --name-status --format=%s origin/main..HEAD` → first the
   lead's card commit (`docs/delix/**` only), then `T121: test …` with only the test file (`A`), then the commit with
   only `M plugins/delixcrew/scripts/bash_gate.py`

**App flow:** none: a hook script and a test; the project has no `verify-app` skill.

## Review Focus
- `docs/delix/tasks/T121*` in the PR is the lead's commit `<c>`, the oldest one; the red commit is the one after it. Any
  later change under `docs/delix/` is a finding.
- Is there a command that was denied before and passes now? The first reading must be the old one, unchanged.
- Is there an ordinary command that is denied now and writes no protected path? Accepted: `cp $'auth/x.py' b` only reads
  the file and is denied now, as `cp auth/x.py b` already is.
- `_joined` and `_plain` are used for this check only; the rules after it still read `cmd`.
- ReDoS: `_AWORDS` ends with its repeat, so it never fails after a long match; x8 input stays under x12 time in every case.
- Limit to accept: the rule stays a word check, not a shell parser, and Known limits keeps saying so. After
  `$$` both readings count, so a command that only one shell reads as a write is denied in the other shell too.

## Don'ts
- Untouchable: every other file under `plugins/**`, `.github/**`, `docs/delix/**`, every existing test, README, site,
  CHANGELOG, `plugin.json`.
- If a test looks wrong, **do not change it**: stop with `NEEDS_CONTEXT`.
- No push before the lead's message. If you stop with `NEEDS_CONTEXT` or `BLOCKED`, leave the commits local and say so in
  the report.
- Do not widen the check to other forms. If you find another one, do not write it into the report, a commit or the PR;
  say only "one more finding, for the lead" (K418).

## Report contract
`.delix/report.md` (≤ 1K tokens): status token · the `Red commit` line · the five Verification outputs · PR number (at the
stop before the push: `none, waiting for the lead`) ·
assumptions · every hook denial of your own commands.

## Release card texts (not part of this card)
Same place in both languages; line numbers against `d21650b`:
- `README.md:585-588` (cut by sentence, not by line: 588 also begins one that stays): the two sentences "It reads a
  `$'…'` word as plain single quotes, … (K390)." and "A backslash newline
  between the characters of a redirect operator, … (K389)." go. The sentences before ("it reads words, not the shell's
  grammar, so a quoting or substitution form it does not model can hide a target") and after them stay.
- `README.tr.md:586-589`: the same two sentences ("`$'…'` kelimesini düz tek tırnak gibi okur, … (K390)." and "Bir
  yönlendirme operatörünün karakterleri arasındaki ters bölü ve yeni satır, … (K389).").
- Site: no change. `site/usage.html:233` and its Turkish twin name `$'\x67it'` for the push rule, which does not change;
  `site/index.html:485` and its twin describe the write rule without these limits.
- CHANGELOG entry:

- **The Bash write rule reads the two forms that Known limits named, and one more** (🔐 T121, I035, K389, K390): in a
  card worktree it now
  sees a protected target after a redirect operator that a backslash newline splits (`>\` newline `|auth/x.py`), and after
  a `$'…'` word with an escaped quote in a `cp`, `mv` or `tee` command (`cp $'a\'b;c' auth/x.py`). Every command denied
  before is still denied. It also reads a target written as `$'path'` or `$"path"` the way it reads
  `'path'` and `"path"`. The rule still reads
  words, not the shell's grammar, so another form can hide a target.

## Lead check (prototype on `d21650b`, 2026-12-27)
The card's text alone was applied to a fresh copy of `65716fe`, of the T118 branch and, after gate 1, of
`d21650b` (0.13.1): 3 edits, every Find exactly once.
- Red: 50 of 100, all `deny` cases that pass today. Green: 100 on all three; the same on Python 3.9.6
  and 3.13, and with `init.defaultBranch=master` and no gitleaks.
- Full suite with this card and T120 together: 46 files, all passed, 236 s (on `65716fe`).
- Ordinary commands: 193,260 different Bash commands from this Mac's own sessions, old and new rule side by side, with this
  repository's protected paths and with a wider list: 0 newly denied.
- Real shells: 48,944 random commands made of both forms (3 seeds); each one that the old or the new rule let through ran
  in bash 3.2 and zsh in an empty folder. The old rule missed 1,699 writes, the new one 0. An earlier draft in the same
  scan, as a control (16,102 commands): 27 misses.
- The quoted target in the same scan: 15,872 more random commands (3 seeds), the old rule missed 4,540 writes, the new one
  0; without W3, as a control, 611 misses in 2,180 commands.
- Growth, before W3: 558 random units, x8 input, none over x12; seven units up to 768,000 characters grow x3.9 to x4.3
  for x4 input
  (longest 0.70 s). A control with a quadratic pattern was found. With W3: 478 more units; two went over x12 while the
  full suite ran beside
  them, and measured again alone with processor time they grow x3.4 to x4.3 for x4 input up to 384,000 characters.
- Architect: FIX (1 P1, 2 P2 for this card), all applied. Security, first read: three Low gaps within the two forms, all
  reproduced in real shells and closed; second read: no code finding, 🔐 HUMAN_APPROVAL
  for the protected path; its two notes on the release text are applied.
- Third read of both, with W3: no finding in the code of W1 to W3; architect FIX (2 P1, 5 P2) and security (Low) on the
  text and the push order, all applied; 🔐 HUMAN_APPROVAL.

After sha256 (16 hex); a difference is not a failure by itself, the Verification outputs decide:
- `eaf439010031df83` `tests/redirect_split_tests.sh`
- `162866a92fe33b16` `plugins/delixcrew/scripts/bash_gate.py` on `d21650b`

## Review findings (filled by the lead)
- Round 1, local, before the push (`7b3d721`): qa ACCEPT_WITH_NOTES (its only note was the Stop gate that still ran; it
  ended with exit 0), security 🔐 HUMAN_APPROVAL for the protected path, no finding caused by the change. No fix round.
  Rebased without a change (`6e47f58`, `f626560`, `ae1e85e`). Gate 2: the maintainer, 2026-12-27; squash merge `6d7a476`
  (PR #198, with T122).
