# T092 — start, verify and the single-session brief: follow-up to the T091 security review

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T092 | S | 2 | docs | 54 | open |

> **Private until merged (K418, K532):** `SECURITY.md` asks for private reporting, so this public card names the files and
> the class of the change, and no form of a note. The exact text of every edit (A1–F3, T1–T7), what each one closes and
> what stays open are in the `## Private brief (K532)` section of the dispatch prompt. If the prompt has no such
> section, stop with `NEEDS_CONTEXT`.

**Goal (1 sentence):** The four notes the security review left on T091 are closed by changes to instruction text in two
skills and one template; the READMEs, the two usage pages, the CHANGELOG and the test of T091 follow that text.
· **Spec:** none (size S; gate 1 is this card's approval). Source: the maintainer's request in chat, 2026-12-12; K418,
K532, K644.

The one behaviour the user sees change: in `Mode: direct` the user's yes to the shown edits also covers a local commit
on the branch the lead names in the same message; after it the lead switches back. Push and merge stay as they are. No
script, hook, command or option changes. No file here is in `protected_paths` of `docs/delix/delix.json`.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `skills/start/SKILL.md` (A1, A2; section 2 only)
- Modify: `templates/single-session.md` (B)
- Modify: `skills/verify/SKILL.md` (C1, C2, C3)
- Modify: `README.md` (D1, D2; one Flow table row and one Known limits paragraph)
- Modify: `README.tr.md` (D3, D4; the same two in Turkish)
- Modify: `site/usage.html` (E1, E3; the start item and one Known limits item)
- Modify: `site/tr/usage.html` (E2, E4; the same two in Turkish)
- Modify: `CHANGELOG.md` (F1, F2, F3; the T091 item under Unreleased)
- Modify, existing test (listed so the write gate lets you edit it): `tests/start_mode_tests.sh` (T1–T7; only the lines
  the brief quotes). T091 wrote this test, and its needles quote sentences of the start skill that this card replaces:
  T1, T2 and T3 put the new sentences in their place, T4 and T6 raise two word ceilings, T5 and T7 add needles. No check
  is dropped: 68 checks become 77.

## Interfaces
- **Consumed, unchanged:** `/delixcrew:verify <branch> --request <file>` (`skills/verify/SKILL.md:4`); the brief at
  `docs/delix/verifications/<date>-<name>.request.md`; the labels `Size:`, `Tier:` and `Mode:`.
- **Produced:** no new name, option, file or STATE field. The new text is in the brief.

## Global Constraints
- The texts in the brief are final. Copy them as they are, the characters `·`, `…`, `–`, `≤`, `§` and the leading spaces
  included. Add no other text.
- CLAUDE.md site rule: the English and Turkish pages say the same, and every claim has a source in a repo file. No
  version or `data-version` change.
- Word ceilings after T4 and T6: the start skill 1,540, the single-session template 240. If a ceiling fails, look for a
  paste error; do not raise it.
- **What may go public:** the diff, the file names, commands, exit codes and counts. Not public: what a note is, what an
  edit closes, how to reproduce it, and any sentence of the brief outside the diff. This holds for the commit message,
  the PR title, the PR body and every comment. `.delix/` stays local.

## Base and result
Base: main `4204cd8`, full SHA `4204cd865c9f11d64e219bca580d96de39162e0f`. The card's own commit is later and touches none
of the 9 files. Every **Find** of the brief occurs exactly once in its file when the edits are made in the brief's order.

sha256 prefixes after all edits (12 hex, `shasum -a 256 <file>`):

| file | after |
|---|---|
| `skills/start/SKILL.md` | `47aaf80c252e` |
| `templates/single-session.md` | `cd302aea757d` |
| `skills/verify/SKILL.md` | `c1c18b6cf4a2` |
| `README.md` | `1c821140e7d3` |
| `README.tr.md` | `d26127686bcc` |
| `site/usage.html` | `042f6814475a` |
| `site/tr/usage.html` | `371c12a754bb` |
| `CHANGELOG.md` | `9edeae4effc8` |
| `tests/start_mode_tests.sh` | `beab4fd59252` |

## Steps
**Before every full suite run** (Steps 2 and 6): `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` must print nothing,
whatever project that gate belongs to, because the timing tests are sensitive to load (I050). If it prints a process,
wait until it ends and say so in the report.

1. **Base check.** One command per call:
   - `git fetch origin`
   - `git merge --ff-only origin/main`
   - `git diff --quiet 4204cd865c9f11d64e219bca580d96de39162e0f HEAD -- skills/start/SKILL.md templates/single-session.md skills/verify/SKILL.md README.md README.tr.md site/usage.html site/tr/usage.html CHANGELOG.md tests/start_mode_tests.sh`
     → exit 0.

   If the merge fails or the last command is not exit 0, stop with `NEEDS_CONTEXT`.
2. **Baseline.** Run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` in the foreground with `timeout` `600000`
   → exit 0, 28 files. If one timing test is red, run that file once alone; if it is red again, stop with `BLOCKED`.
3. **Red.** Make T1–T7 only, with the Edit tool. Then:
   - `bash tests/start_mode_tests.sh` → last line `FAILED`, exit 1
   - `bash tests/start_mode_tests.sh | grep -c '^FAIL '` → `14`
   - `bash tests/start_mode_tests.sh | grep -c '^ok '` → `63`

   With any other count, stop with `NEEDS_CONTEXT`. Do not end your turn between Steps 3 and 5: the Stop hook runs the
   suite and is red there on purpose.
4. **Edit.** Make A1, A2, B, C1, C2, C3, D1–D4, E1–E4, F1, F2, F3 with the Edit tool, in the brief's order. If a Find
   does not occur exactly once, stop with `NEEDS_CONTEXT`.
5. **Green.** Run `shasum -a 256` on the 9 files: each first 12 hex equal the table. If one differs, find the paste error
   before you go on. Then `bash tests/start_mode_tests.sh` → `ALL PASSED`.
6. **Full suite** again, as in Step 2 → exit 0. Then `claude plugin validate .` → exit 0.
7. **Look at the pages.** Open `site/usage.html` and `site/tr/usage.html` in a browser and look at the two changed items
   (the `/delixcrew:start` step, and `Mode: direct` under Known limits): the text is whole and the `<code>` parts are
   closed. Without a browser write "pages not rendered" in the report.
8. **Evidence.** Write the Verification outputs to `.delix/evidence/verification.txt`, one block per command:
   `$ <command>`, its output, `[exit <code>]`.
9. **Commit and PR.** One call each:
   - `git add` with the 9 paths by name;
   - `git commit -m "T092: start, verify ve tek oturum brief'inde metin düzeltmeleri (T091 sonrası)"`;
   - `git push -u origin HEAD`, alone, from the worktree root;
   - write `.delix/pr-body.md` with the Write tool: the card link, one sentence "Text changes in the 9 files the card
     lists", `## How I tested` (the commands with exit codes and counts; not the `ok` and `FAIL` lines, which quote the
     text) and the assumptions;
   - `gh pr create --title "<the commit subject>" --body-file .delix/pr-body.md`.

## Lead prototype (2026-12-12)
The brief, replayed by a parser on a fresh clone of `4204cd8`, gives the hashes of the table. Red with T1–T7 alone: 14
`FAIL`, 63 `ok`. Green: 77 `ok`. On that tree the full suite (28 files, 5 min 37 s) and `claude plugin validate .` give
exit 0.

## Verification command → expected output
- `bash tests/start_mode_tests.sh` → 77 `ok`, no `FAIL` line, last line `ALL PASSED`, exit 0.
- `bash tests/site_tests.sh` → no `✘` line, exit 0.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, 28 files (the run of Step 6).
- `claude plugin validate .` → exit 0.
- `shasum -a 256` on the 9 files → the prefixes of the table.
- `git diff --name-only origin/main...HEAD` → exactly the 9 Files.

## Lead steps before gate 2 (not the implementer's)
- The eval `evals/size-tier-classification` (`README.md:51` has the command). It calls the model and costs money, so the
  lead asks the maintainer first.
- The committed dispatch file holds only the public part; the private brief is added to the prompt when the session
  starts. The reviewers get the brief as a local file path.

## Review Focus
- Every point under "What is closed" in the brief is closed by the new text. The points under "Left open on purpose" are
  known and are not findings.
- Section 2 of the start skill does not contradict itself, the opening of the skill, or the dispatch, review, intake and
  verify skills; a lead can carry out each step as written.
- The changed lines of the existing test are the ones this card orders: each replaced needle checks the sentence that
  replaces the old one, and no check is removed or loosened except the two word ceilings.
- English and Turkish say the same. Each changed claim in the READMEs, the usage pages and the CHANGELOG is in a skill or
  in the template.
- The commit message, the PR title and the PR body name no note and no reproduction.

## Don'ts
- Untouchable: every other skill, `agents/**`, `scripts/**`, `hooks/**`, `evals/**`, every other template,
  `.claude-plugin/**`, `plugins/**`, `.github/**`, `docs/**`, `site/index.html`, `site/tr/index.html`, `STATUS.md`,
  `CLAUDE.md`, `SECURITY.md`, every other test file, and every line of `tests/start_mode_tests.sh` that T1–T7 do not quote.
- Do not improve, shorten or rewrap a text of the brief. If one looks wrong, stop with `NEEDS_CONTEXT`.
- No new dependency, no version change, no tag, no merge.
- Do not quote the brief in anything that leaves this machine.

## Report contract
`.delix/report.md` (≤ 1K tokens):
- the status token (`DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`);
- the baseline result and the red and green counts;
- the sha256 comparison and the Verification outputs (also in `.delix/evidence/verification.txt`);
- `python3 --version`, `git --version`;
- pages looked at, or "pages not rendered";
- the `**PR:**` line and the branch;
- assumptions, waits for another Stop gate, and every hook denial.

Name edits by their id (A1, T3), not by what they close. The last message starts with the line
`DELIX T092 <STATUS> PR #<n>` (`PR none` without a PR). Do not write `STATE.json` or anything under `docs/delix/`. Read only
this card and the private brief in the prompt.

## Review findings (filled by the lead)
- Round 1 (PR 121, `7c05471`): the 9 files equal the lead's prototype byte for byte; CI `test` and `check` pass, Stop gate
  two `[exit 0]`, gitleaks on the commit clean. qa `ACCEPT_WITH_NOTES` (2 P2), security `CLEAN` (4 Low, text private, K418).
  Nothing blocks the merge; the maintainer chose one fix round first (K646). It changes `skills/start/SKILL.md`,
  `CHANGELOG.md` and `tests/start_mode_tests.sh` again, so their three hashes in the table above no longer hold. After it
  only Critical, High or Medium findings, P0 or P1 open another round.
- Round 2 (`fee1248`, the whole change): the 9 files equal the lead's prototype byte for byte; CI `test` and `check` pass,
  Stop gate two `[exit 0]`, gitleaks on both commits clean. qa `ACCEPT_WITH_NOTES` (2 P2), security `CLEAN` (1 Low, text
  private, K418). Eval `size-tier-classification` on `fee1248`: 3 of 3, score 1.00, 0.41 USD. No further round (K646).
  - P2: the READMEs and the usage pages say that the lead runs the tests and commits, without "when they pass"; the
    CHANGELOG and the skill state the condition. Goes to intake after the merge.
  - P2: for a start on a non-default branch qa reads "switch back to the branch you started on" and "be on the default
    branch before any later record" as a contradiction. The lead disagrees: the second applies only when a later record
    is written.
