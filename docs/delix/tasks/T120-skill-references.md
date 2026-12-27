# T120 — Two skills name the right section: the remote test recipe and the delix principles

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T120 | S | 1 | docs | 78 | open |

> Its CHANGELOG line goes with the next release card. It shares no file with T121.

**Goal (1 sentence):** The review skill sends the lead to the section of the verify skill that holds the remote unit-test
recipe, the intake skill names the architect section that holds the delix principles, and a test keeps both true. ·
**Spec:** none (size S; gate 1 is this card's approval). Source: intake I041 (F045) and I099 (L.close.4), both `accept`.

**Today** (reproduced on `d21650b`):
- `skills/review/SKILL.md:33` says "use the `/delixcrew:verify` step 3 recipe". The verify skill numbers its sections;
  section 3 is "Verdict and report" (`skills/verify/SKILL.md:75`). The recipe is item 3 of section 1, "Deterministic
  gates" (`:41`).
- `skills/intake/SKILL.md:43` cites `agents/architect.md:55-58` for the principles. These lines are the heading and the
  input of job D now; the principles are at `:65-68`, job D, **Feature**. The intake record already decided the fix:
  name the section, no line numbers.

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `tests/skill_refs_tests.sh`
- Modify: `plugins/delixcrew/skills/review/SKILL.md` (one sentence in §1)
- Modify: `plugins/delixcrew/skills/intake/SKILL.md` (E6 in "Evidence")

**Docs/site:** none. README and site do not name either reference. The CHANGELOG line goes with the next release card
(text at the end).

## Interfaces
- Produced: none.
- Consumed, unchanged: the heading `## 1. Deterministic gates` and its item `3. **Remote isolated unit test**` in the
  verify skill; the heading `## D) Triage` and its item `- **Feature:**` in the architect role. The test fails when one of
  them moves or is renamed.

## Global Constraints
- English; added lines have at most 120 characters. No new dependency. No rule of either skill changes, only where it points.

## Steps
Base `d21650b`; line numbers are against it. Use the Edit tool; every Find occurs exactly once. If one does not match, stop
with `NEEDS_CONTEXT`.

1. **Failing test.** Create the file with exactly this text:
<!-- NEWFILE tests/skill_refs_tests.sh -->
```bash
#!/usr/bin/env bash
# T120: a skill that sends its reader to another plugin file names the section, not a line number, and the section is
# there. Checks the two references that pointed to the wrong place (I041, I099).
# Run: bash tests/skill_refs_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
python3 - "$ROOT/plugins/delixcrew" <<'EOF'
import os, re, sys

root, failed = sys.argv[1], False


def read(name):
    with open(os.path.join(root, name), encoding="utf-8") as f:
        return f.read()


def flat(text):  # every run of spaces and newlines is one space, so wrapping does not matter
    return re.sub(r"\s+", " ", text)


def section(text, start):  # from the line that starts with `start` to the next heading of the same level
    m = re.search(r"^" + re.escape(start) + r".*?(?=^## |\Z)", text, re.M | re.S)
    return m.group() if m else ""


def check(good, text):
    global failed
    failed = failed or not good
    print(("ok   " if good else "FAIL ") + text)


review, intake = flat(read("skills/review/SKILL.md")), flat(read("skills/intake/SKILL.md"))
check("use the **Remote isolated unit test** recipe of `/delixcrew:verify` §1" in review,
      "review names the verify section that holds the remote test recipe")
check("\n3. **Remote isolated unit test**" in section(read("skills/verify/SKILL.md"), "## 1. "),
      "verify §1 holds the Remote isolated unit test recipe")
check("a principle in `agents/architect.md` (job D, **Feature**) fails" in intake,
      "intake names the architect section that holds the principles")
check("\n- **Feature:** does it fit the delix principles" in section(read("agents/architect.md"), "## D) "),
      "architect job D, Feature holds the principles")

print("FAILED" if failed else "ALL PASSED")
sys.exit(1 if failed else 0)
EOF
```

   Run it and see **red**: two `FAIL ` lines (the review and the intake sentence), two `ok`, last line `FAILED`. Commit it alone: `T120: test skill references name their
   section`.

2. **Implement.** Make only these two edits.

   **R1** (lines 33-36).
<!-- EDIT plugins/delixcrew/skills/review/SKILL.md -->
Find:
```text
  For the remote isolated unit test, if the `delix.json.verify` block exists, use the `/delixcrew:verify` step 3 recipe
  (separate directory and image, `{name}` = card number); **per-test env** comes from the `case $t in …` inside the
  `unit_test` command (K46), do not complete the command by hand; a test red only from a missing env is not an
  implementer finding but a `delix.json` fix (protected path, 🔐).
```
   Replace:
```text
  For the remote isolated unit test, if the `delix.json.verify` block exists, use the **Remote isolated unit test**
  recipe of `/delixcrew:verify` §1 (separate directory and image, `{name}` = card number); **per-test env** comes from
  the `case $t in …` inside the `unit_test` command (K46), do not complete the command by hand; a test red only from a
  missing env is not an implementer finding but a `delix.json` fix (protected path, 🔐).
```

   **R2** (lines 43-44).
<!-- EDIT plugins/delixcrew/skills/intake/SKILL.md -->
Find:
```text
- E6 `against_principle`: a principle in `agents/architect.md:55-58` fails (the simplest change, both human gates,
  a constraint in the harness, no rights beyond the role); for a feature item you may ask `delixcrew:architect`.
```
   Replace:
```text
- E6 `against_principle`: a principle in `agents/architect.md` (job D, **Feature**) fails (the simplest change,
  both human gates, a constraint in the harness, no rights beyond the role); for a feature item you may ask
  `delixcrew:architect`.
```

3. **Green.** Run Verification 1 to 3. Commit the two files by name:
   `T120: review and intake name the right sections (I041, I099)`. Run Verification 4, push,
   open the PR with `## How I tested` (the red and the green run).

## Verification command → expected output
1. `bash tests/skill_refs_tests.sh | tail -n 1` → `ALL PASSED`; `bash tests/skill_refs_tests.sh | grep -c '^ok '` → `4`
2. `bash tests/red_commit_tests.sh | tail -n 1` → `ALL PASSED`
3. `bash tests/run_all.sh | tail -n 1` → `ALL PASSED: <n> test files, <s> s` (4 to 7 minutes: longer than the default Bash
   timeout)
4. `git log --reverse --name-status --format=%s origin/main..HEAD` → first `T120: test …` with only the test file (`A`),
   then the second commit with only `M` for the two skills

**App flow:** none: two skill texts and a test; the project has no `verify-app` skill.

## Review Focus
- Both sentences say what they said before; only the pointer changed. R1 re-wraps the paragraph: compare it word by word.
- The test looks for the section by its text, so an edit above it does not break it.

## Don'ts
- Untouchable: `skills/verify/SKILL.md`, `agents/architect.md`, every other file under `plugins/**`, every existing test,
  README, site, CHANGELOG, `plugin.json`, `docs/delix/**`.
- If a test looks wrong, **do not change it**: stop with `NEEDS_CONTEXT`.
- Do not fix other references you notice; name them in the report.

## Report contract
`.delix/report.md` (≤ 1K tokens): status token · the `Red commit` line · the four Verification outputs · PR number ·
assumptions · other stale references seen, if any.

## Release card text (not part of this card)
CHANGELOG entry:

- **Two skill references point to the right section** (T120, I041, I099): the review skill named a step of the verify
  skill that holds no recipe; it now names the **Remote isolated unit test** gate in §1. The intake skill cited old line
  numbers of the architect role; it now names job D, **Feature**. `tests/skill_refs_tests.sh` checks both.

## Lead check (prototype on `d21650b`, 2026-12-27)
The card's text alone was applied to a fresh copy of the base: 2 edits, every Find exactly once.
- Red: two `FAIL `, two `ok`. Green: `ALL PASSED`, 4 `ok`; the same on Python 3.9.6 and 3.13, and on main before 0.13.1.
- Refreshed on `d21650b` (0.13.1) after gate 1: every Find still occurs exactly once at the same lines.
- Full suite with this card and T121 together: 46 files, all passed, 236 s (on `65716fe`).
- Architect: FIX (1 P1, 1 P2 for this card), both applied: the order after the release card of the day, and a wider check for line-number
  citations is out, because the two intake items do not ask for it.

After sha256 (16 hex); a difference is not a failure by itself, the Verification outputs decide:
- `7b415f521e8a9fa4` `tests/skill_refs_tests.sh`
- `93ffe94a1073a632` `plugins/delixcrew/skills/review/SKILL.md`
- `2dd6fc0e949a51e4` `plugins/delixcrew/skills/intake/SKILL.md`

## Review findings (filled by the lead)

**Round 1** (2026-12-27, PR 195 at `c4494e9`): qa ACCEPT, no findings. Lead: CI green, red commit alone and first, the three
files equal the prototype byte for byte.
