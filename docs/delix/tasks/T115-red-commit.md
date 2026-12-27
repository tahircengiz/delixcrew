# T115 — The failing test is a commit of its own, before the implementation

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T115 | S | 2 | docs | 73 | open |

**Goal (1 sentence):** A card with a failing test leaves that test as its own first commit, and the review can check the
order and see the red run, without a new hook. · **Spec:** none (size S; gate 1 is this card's approval, maintainer
2026-12-26; starts after T113, K824). Source:
`docs/research/reports/2026-12-26-context-mode-dersleri.md`, O4.

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `tests/red_commit_tests.sh`
- Modify: `plugins/delixcrew/skills/implement/SKILL.md` (§1)
- Modify: `plugins/delixcrew/skills/review/SKILL.md` (§1, §2)
- Modify: `plugins/delixcrew/agents/qa.md` (Input, new item 8)
- Modify: `plugins/delixcrew/agents/architect.md` (job B, the Steps order)
- Modify: `plugins/delixcrew/templates/task-card.md` (Steps 1)
- Modify: `plugins/delixcrew/templates/report.md` (Evidence)

**Docs/site:** none in this card. The README, site and CHANGELOG lines go with the release card (texts at the end), so the
site does not describe a rule that is not released yet.

## Interfaces
- Produced: the commit subject `T<nnn>: test <what>`; the report line `Red commit`; the lead's file `.delix/commits.txt`,
  given to `qa` by path.
- Consumed, unchanged: the Stop gate, the secret scans and the push rule.

## Global Constraints
- Skill, agent, template and test text is in English; added skill, agent and template lines have at most 122
  characters. No new dependency.
- The rule is text plus a check in the review. No hook and no script enforces it.

## Steps
Base `1354a09` (main with T113). Apply each edit as Find → Replace with the Edit tool; every Find occurs exactly once.
If one does not match, stop with `NEEDS_CONTEXT`.

1. **Failing test.** Create `tests/red_commit_tests.sh` with exactly this text:
<!-- NEWFILE tests/red_commit_tests.sh -->
```bash
#!/usr/bin/env bash
# T115: a card's failing test is a commit of its own, before the implementation. implement and the card template say it,
# the report has a line for the red run, the lead writes the commit list and qa reads it.
# Run: bash tests/red_commit_tests.sh
# has() matches whitespace-normalised (every run of spaces and newlines counts as one space), so wrapping does not matter.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; P=plugins/delixcrew; FAIL=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; FAIL=1; }
has(){ if python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    sys.exit(0 if norm(sys.argv[2]) in norm(f.read()) else 1)' "$ROOT/$1" "$2"
  then ok "$1 has: $2"; else bad "$1 lacks: $2"; fi; }
IMPL=$P/skills/implement/SKILL.md; REVIEW=$P/skills/review/SKILL.md; QA=$P/agents/qa.md
ARCH=$P/agents/architect.md; CARD=$P/templates/task-card.md; REPORT=$P/templates/report.md

# implement: the test commit, who skips it, no stop or push on red, fix rounds, no way around a commit hook
has "$IMPL" 'commit these tests alone, before any implementation, as `T<nnn>: test <what>`'
has "$IMPL" '(docs, CI or release only, a refactor, or tests for behaviour that already exists) skips this and writes `none: <why>`'
has "$IMPL" 'Do not end the turn or push while the tests are red, except to stop with `NEEDS_CONTEXT` or `BLOCKED`'
has "$IMPL" 'In a fix round, a finding that needs a new test gets its own test commit before the fix'
has "$IMPL" 'never use `--no-verify`'
has "$IMPL" 'never rewrite commits to make the order look right'

# card, architect and report say the same
has "$CARD" 'see **red**; commit it alone: `T<nnn>: test <what>`'
has "$ARCH" '(failing test → red → test commit → implement → green → commit)'
has "$REPORT" '- Red commit `<sha7>`: `<test command>` → `<failing lines>` (or `none: <why>`)'

# review: the list from the reviewed SHA, the path for qa, when and how the lead sees red, a green run is a finding
has "$REVIEW" "git log --reverse --no-renames --name-status --format='commit %H %s' <default_branch>..<sha> > .delix/commits.txt"
has "$REVIEW" 'Also the path of `.delix/commits.txt` when step 1 wrote it'
has "$REVIEW" 'only for the tests this round added (none added: skip)'
has "$REVIEW" '`git archive <base>` and over it `git archive <sha> <test files and their fixtures>`'
has "$REVIEW" 'All green: the tests do not prove the change'

# qa: reads the list, a wrong order alone is P2, weakening stays P0, still read-only
has "$QA" 'tools: Read, Grep, Glob'
has "$QA" 'the commit list `.delix/commits.txt`'
has "$QA" '**Red commit** (only when the lead names `.delix/commits.txt`)'
has "$QA" 'is **P2**, never more for the order alone'
has "$QA" 'weakened there is item 2, **P0**'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
```
   Run it and see **red** (1 `ok`, 18 `FAIL `, `FAILED`). Commit it alone: `T115: test the failing test is its own commit`.

2. **Implement.** Make only these edits.

   **I1** `plugins/delixcrew/skills/implement/SKILL.md`. Find:
```text
deleting an assert are **forbidden**). Run it, see red; note the output.
```
   Replace:
```text
deleting an assert are **forbidden**). Run it, see red; note the output.
- **Red commit:** commit these tests alone, before any implementation, as `T<nnn>: test <what>`: test files and their
  fixtures only. The implementation starts in the next commit. Put the failing lines into the report's `Red commit`
  line. A card without a failing test (docs, CI or release only, a refactor, or tests for behaviour that already exists)
  skips this and writes `none: <why>` there.
  - Do not end the turn or push while the tests are red, except to stop with `NEEDS_CONTEXT` or `BLOCKED`: the Stop gate
    runs them at every stop, CI at every push.
  - In a fix round, a finding that needs a new test gets its own test commit before the fix.
  - If the project's own commit hook refuses red tests, never use `--no-verify`: make one commit and write why in the
    `Red commit` line. The same line says it when the order went wrong; never rewrite commits to make the order look
    right.
```

   **R1** `plugins/delixcrew/skills/review/SKILL.md`. Find:
```text
implementer finding but a `delix.json` fix (protected path, 🔐).
```
   Replace:
```text
implementer finding but a `delix.json` fix (protected path, 🔐).
- **Red commit** (a card with a failing test, implement §1): write the commit list, oldest first, from the same SHA:
  `git log --reverse --no-renames --name-status --format='commit %H %s' <default_branch>..<sha> > .delix/commits.txt`.
  See red yourself only in doubt, and only for the tests this round added (none added: skip): the report shows no red
  output for them, their commit is not tests alone, or a later commit of this round changes them. In a new temporary
  directory unpack `git archive <base>` and over it `git archive <sha> <test files and their fixtures>` (`<base>`: the
  merge base; in a fix round the SHA of the round before), and run only those tests. A file that holds both code and
  its tests: unpack the test commit alone instead. Red for the missing or wrong behaviour: go on. Red for a missing
  dependency or environment proves nothing. All green: the tests do not prove the change, a finding of this gate.
```

   **R2** `plugins/delixcrew/skills/review/SKILL.md`. Find:
```text
also the path of `.delix/evidence/app.md`, even when the file is missing.
```
   Replace:
```text
also the path of `.delix/evidence/app.md`, even when the file is missing.
  Also the path of `.delix/commits.txt` when step 1 wrote it.
```

   **Q1** `plugins/delixcrew/agents/qa.md`. Find:
```text
`.delix/evidence/app.md` (the implementer's try in the running app), a focus list.
```
   Replace:
```text
`.delix/evidence/app.md` (the implementer's try in the running app), for a card with a failing test the commit list
`.delix/commits.txt` (oldest first, with the files of each commit), a focus list.
```

   **Q2** `plugins/delixcrew/agents/qa.md`. Find:
```text
final `git status --short` that is missing or lists other work is **P2**.
```
   Replace:
```text
final `git status --short` that is missing or lists other work is **P2**.
8. **Red commit** (only when the lead names `.delix/commits.txt`): does the oldest commit hold tests alone (test files
   and their fixtures), with the implementation after it? No such commit, or other files in it, is **P2**, never more
   for the order alone: the lead can still see the tests fail without the change. A source file that also holds its
   tests is no finding: one line under `## Unsure about`. A later commit that changes a test of that commit: one line
   under `## Unsure about`; a test you can show was weakened there is item 2, **P0**.
```

   **A1** `plugins/delixcrew/agents/architect.md`. Find:
```text
(failing test →
red → implement → green → commit)
```
   Replace:
```text
(failing test →
red → test commit → implement → green → commit)
```

   **C1** `plugins/delixcrew/templates/task-card.md`. Find:
```text
run it, see **red**.
```
   Replace:
```text
run it, see **red**; commit it alone:
   `T<nnn>: test <what>`.
```

   **P1** `plugins/delixcrew/templates/report.md`. Find:
```text
## Evidence
```
   Replace:
```text
## Evidence
- Red commit `<sha7>`: `<test command>` → `<failing lines>` (or `none: <why>`)
```

3. **Green.** Run the Verification commands. Commit the six files by name:
   `T115: failing test as its own first commit, checked in the review`. Push, open the PR with `## How I tested` (the red
   and the green run).

## Verification command → expected output
1. `bash tests/red_commit_tests.sh | tail -n 1` → `ALL PASSED`; `bash tests/red_commit_tests.sh | grep -c '^ok '` → `19`
2. `bash tests/run_all.sh | tail -n 1` → `ALL PASSED: <n> test files, <s> s` (4 to 7 minutes: longer than the default Bash
   timeout)
3. `git log --reverse --name-status --format=%s origin/main..HEAD` → first `T115: test …` with only
   `A tests/red_commit_tests.sh`, then the implementation commit with the six `M` files
4. `claude plugin validate plugins/delixcrew` → exit 0

**App flow:** none: skill, agent and template text only; the project has no `verify-app` skill.

## Review Focus
- implement, the card template, architect, review and qa name the same rule; the exemption stands in implement only.
- The rule allows no change to an existing test; who may change one stays as it is (review §1, qa item 2).
- The order alone never opens a fix round. A test that also passes without the change does.
- Limit to accept: the commit order shows what was committed first, not what was written first.

## Don'ts
- Untouchable: `hooks/**`, `scripts/**`, `.github/**`, `docs/delix/**`, every existing test, README, site, CHANGELOG,
  `plugin.json`.
- If a test looks wrong, **do not change it**: stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (≤ 1K tokens): status token · the `Red commit` line · the four Verification outputs · PR number ·
assumptions · every hook denial of your own commands.

## Release card texts (not part of this card)
English and Turkish pairs, same place in both files. Line numbers against `1354a09`.
- `README.md:91` / `README.tr.md:91`, after "test-first": "the failing test as its own first commit" / "başarısız test
  ayrı ve ilk commit".
- `site/usage.html:97` / `site/tr/usage.html:97`: "writes a failing test first and commits it alone" / "önce başarısız bir
  test yazar ve onu ayrı commit'ler".
- `site/index.html:200` / `site/tr/index.html:200` (what qa reads): "Diff, commit list, card, SPEC, test output" /
  "Diff, commit listesi, kart, SPEC, test çıktısı".
- README Known limits, both languages: the order is checked in the review, no hook enforces it, and it shows what was
  committed first, not what was written first.
- The other "failing test first" lines (`site/index.html:50, 74, 257` and their Turkish twins) stay true.

CHANGELOG entry:

- **The failing test is a commit of its own** (T115): on a card with a failing test the implementer commits the test
  first, as `T<nnn>: test <what>`, and the implementation after it; the report has a `Red commit` line for the failing
  output. In the review the lead writes the commit list to `.delix/commits.txt` and `qa` reads it: a wrong order alone is
  P2, a test that also passes without the change is a finding that opens a fix round. No hook enforces it. Docs, CI and
  release cards, refactors and tests for existing behaviour are exempt.

## Lead check (prototype on `6966c55`, 2026-12-26)
An independent applier read this card's text and applied it to a copy of `6966c55`: 8 edits, every Find exactly once.
- Red (test only): 1 `ok`, 18 `FAIL `, exit 1. Green: 19 `ok`, `ALL PASSED`; the same on Python 3.13.13.
- Full suite with the edits: 40 files, no RED (3 min 46 s, 4 at a time). After that run only line breaks in Q2 changed;
  the new test and the 7 test files around it ran again, green.
- The real `bash_gate.py` with gitleaks lets the test commit, the implementation commit and one push of both through.
- The recipe in a scratch repository: red for the tests of round 1 and of round 2; the tests of round 1 on the base of
  round 2 are green, which is why it takes only the tests this round added.
- Architect: FIX (3 P1, 4 P2), all applied; no second read.
- Checked again on `1354a09` (2026-12-26, T112 to T114 merged): 8 edits, every Find exactly once; red 1 / 18, green 19,
  also on Python 3.13.13; `tests/run_all.sh`: 42 files, all passed, 222 s; the new `bash_gate.py` lets both commits and
  the push through. Only the hash of `skills/implement/SKILL.md` changed; the rule text did not.

After sha256 (16 hex); a difference is not a failure by itself, the Verification outputs decide:
- `4d014752fdc9298c` `tests/red_commit_tests.sh`
- `e766a1c445c94979` `plugins/delixcrew/skills/implement/SKILL.md`
- `bebab7e18437580c` `plugins/delixcrew/skills/review/SKILL.md`
- `433c2ce35e08485c` `plugins/delixcrew/agents/qa.md`
- `c102e91473061dee` `plugins/delixcrew/agents/architect.md`
- `a3bcf690e6ddf47d` `plugins/delixcrew/templates/task-card.md`
- `ffa18ff2cec2a751` `plugins/delixcrew/templates/report.md`

## Review findings (filled by the lead)
- Round 1 (`868619f`, PR #183): CI green. The card's own rule holds: `c5f1e17` has only the test, `868619f` the six
  files. The lead saw red (1 / 18) and green (19) from `git archive`; all seven files equal the lead's prototype byte for
  byte. The Stop gate ran the new parallel command on a card session for the first time: 42 files, 237 s, green.
  qa ACCEPT, security CLEAN, no finding.
- Unsure notes, no fix: the commit list uses the local `<default_branch>`, as the diff command already does, so a stale
  one can list foreign commits; "a finding of this gate" does not name its next step (qa). Three from security, in the
  off-repo note.
- Implementer tokens (one session, to the end of round 1): output 12.0K, cache read 2.19M, cache write 121K.
- Gate 2: maintainer 2026-12-27; merged as `517fd08`.
