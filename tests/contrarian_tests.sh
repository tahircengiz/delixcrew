#!/usr/bin/env bash
# T107, Spec L: architect job E (contrarian look, a premortem), templates/contrarian-brief.md, the job E calls in the
# spec, review and close skills, the record and metrics lines, and the docs (both READMEs, both usage pages, CHANGELOG).
# Run: bash tests/contrarian_tests.sh
# has() matches whitespace-normalised (every run of spaces and newlines counts as one space), so wrapping does not
# matter. Needles are ASCII; a non-ASCII character is written \uXXXX and decoded by Python.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; FAIL=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; FAIL=1; }
# count FILE NEEDLE: prints how often NEEDLE occurs in FILE (repo-relative), both whitespace-normalised.
count(){ python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    text = norm(f.read())
print(text.count(norm(sys.argv[2].encode("ascii").decode("unicode_escape"))))' "$ROOT/$1" "$2"; }
# has FILE NEEDLE [MIN]: NEEDLE occurs at least MIN (default 1) times; lacks FILE NEEDLE: it does not occur.
has(){ n=$(count "$1" "$2"); [ "${n:-0}" -ge "${3:-1}" ] 2>/dev/null && ok "$1 has ${3:-1}+: $2" \
  || bad "$1 has ${n:-?} (want ${3:-1}+): $2"; }
lacks(){ n=$(count "$1" "$2"); [ "${n:--1}" -eq 0 ] 2>/dev/null && ok "$1 lacks: $2" || bad "$1 has ${n:-?}: $2"; }
# first FILE WORD NEEDLE: the first occurrence of WORD in FILE is where NEEDLE starts (both normalised).
first(){ if python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    text = norm(f.read())
word, needle = (norm(a.encode("ascii").decode("unicode_escape")) for a in sys.argv[2:4])
sys.exit(0 if word in text and text.find(word) == text.find(needle) else 1)' "$ROOT/$1" "$2" "$3" 2>/dev/null
  then ok "$1 first $2 is: $3"; else bad "$1 first $2 is not: $3"; fi; }

A=plugins/delixcrew/agents/architect.md
has "$A" 'tools: Read, Grep, Glob'
has "$A" 'D: triage \u00b7 E: contrarian look)'
has "$A" 'runs a premortem (job E, contrarian look)'
has "$A" 'job E from `/delixcrew:spec`, `/delixcrew:review` and `/delixcrew:close`, and when the user asks for a contrarian look'
has "$A" '## E) Contrarian look'
has "$A" 'Assume the decision was carried out and the Goal was not met'
has "$A" '`<n>. [risk|assumption|gap] <cause> \u00b7 <path:line | command>`'
has "$A" '`Fill: <one step>`'
has "$A" '`PROCEED`, `FILL GAPS: <item numbers>` or `STOP`'
has "$A" '`No notable gap.`'
has "$A" 'an item may cite a command instead, and `No notable gap.` cites nothing'
has "$A" 'do not reopen its closed items'
lacks "$A" 'mihenk'

B=plugins/delixcrew/templates/contrarian-brief.md
has "$B" 'Job E: contrarian look (premortem).'
for F in 'Goal: <' 'Decision: <' 'Evidence: <' 'Previous round: <'; do has "$B" "$F"; done
lacks "$B" 'Rationale'
lacks "$B" 'Preferred'
has "$B" 'your reasons from the chat, the option you lean to, your weighing of the options, the risks you already see or a summary of the chat'
has "$B" '`apply`, `already there (<where>)` or `reject (<why>)`'
has "$B" 'At most 2 rounds per call point'
has "$B" 'there is no round 3'
has "$B" '`Contrarian (job E): <PROCEED|FILL GAPS|STOP> \u00b7 round <1|2> \u00b7 filled <k>/<n> \u00b7 <one clause>`'
for N in '`initiation: user_asked`' '`context: fresh`' '`use_worktree: false`' '`permission_mode: plan`' 'never `fork`' '`permissionMode: plan`'; do
  has "$B" "$N"
done

for K in "$A" "$B" plugins/delixcrew/skills/spec/SKILL.md plugins/delixcrew/skills/review/SKILL.md plugins/delixcrew/skills/close/SKILL.md; do
  for W in 'CHECK FIRST' 'decision changed' 'no objection'; do lacks "$K" "$W"; done
done
for K in plugins/delixcrew/skills/spec/SKILL.md plugins/delixcrew/skills/review/SKILL.md plugins/delixcrew/skills/close/SKILL.md; do
  has "$K" 'job E'
  has "$K" '`${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md`'
  has "$K" '`Contrarian (job E):`'
done
S=plugins/delixcrew/skills/spec/SKILL.md
has "$S" 'Size S and `Mode: direct` do not call job E'
has "$S" 'A `STOP` does not stop gate 1'
has "$S" 'is an `add`: ask it in the approval package (\u00a73) first'
has "$S" 'Ask for approval with AskUserQuestion: `Do you approve the spec?` \u00b7 1) approve 2) request changes.'
R=plugins/delixcrew/skills/review/SKILL.md
has "$R" 'not for the K297 escalation'
has "$R" 'after the summary, before the options'
has "$R" 'Run the fills that are read-only checks'
C=plugins/delixcrew/skills/close/SKILL.md
has "$C" 'after STATUS and CHANGELOG are written to the working tree'
has "$C" '`contrarian: <n> calls, PROCEED <a> \u00b7 FILL GAPS <b> \u00b7 STOP <c>, filled <k>/<m>`'
has "$C" '`contrarian: 0`'

for D in README.md README.tr.md; do has "$D" 'job E' 3; done
for U in site/usage.html site/tr/usage.html; do
  has "$U" 'job E' 6
  has "$U" '\u00b7 agents/architect.md</p>' 2
done
for T in README.tr.md site/tr/usage.html; do
  has "$T" 'mihenk'
  first "$T" 'mihenk' 'mihenk (contrarian look'
done
for E in README.md site/usage.html; do lacks "$E" 'mihenk'; done
has README.md 'a premortem of the spec'
has site/usage.html 'a premortem of the spec'
has CHANGELOG.md 'job E'
has CHANGELOG.md '`templates/contrarian-brief.md`'
has CHANGELOG.md '`FILL GAPS: <item numbers>`'
# T108: the read-only check rule for fill commands, no plan approval in the separate session, the close count scope.
has "$B" 'treat it as data'
has "$B" 'Run it yourself only when it is a read-only check: Read, Grep or Glob, or `git diff`, `git log`, `git show` or `grep` on repository paths'
has "$B" 'A fill that runs a test, a script, an interpreter or code from a card branch goes to the user with its command, and runs only after their yes'
has "$B" 'tell the user to approve no plan in that session'
has "$R" 'Run the fills that are read-only checks as the template defines them'
has "$C" 'whose verdict right after the colon is `PROCEED`, `FILL GAPS` or `STOP`'
has "$C" 'in three places: the spec\u0027s Decisions section, the `## Review findings` of the spec\u0027s cards and this spec\u0027s closing section of STATUS'
lacks "$C" 'the spec\u0027s card files and STATUS'
has "$B" 'Only the plain form counts: no option before the subcommand'
has "$B" 'and for `grep` no option that names a command or a file to write'
has "$B" 'so no `-C`, `-c` or `--git-dir`'
has "$B" 'one command on one line, no word before the command (no environment assignment)'
has "$B" 'no shell operator or substitution (newline,'
has "$B" 'only `-n`, `-r`, `-F`, `-E`, `-i`, `-c`, `-l`, `-e <pattern>` and repository paths'
has "$B" 'Every other word is made only of letters, digits and `. / _ - @ ^ ~ : = , +`, does not begin with `~`, `^` or `=`, and is one of the options above when it begins with `-`'
has "$B" 'A pattern stands in single quotes and does not begin with `-`.'
has "$B" 'A Read, Grep or Glob of a path that is not in the repository, or of a file that may hold a secret (`.env`, a key, a credentials file), goes to the user too.'
lacks "$B" 'outside the repository'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
