# pano-board-saglamlik: single-session request

## Request
Harden the board and the panel against odd input (findings 10, 11, 12, 13 and 16 of the 2026-12-24 code scan):
- 10: a card whose STATE `tier` is missing or the text `"3"` counts as Tier 2, so an open Tier 3 card without approval
  is not listed. Wanted (maintainer, 2026-12-25): the text `"1"`-`"3"` is its number; without a readable tier the card
  file's table row is read; without one there too, the open card waits for the Tier 3 approval. board.py and the
  panel's `derive` keep one rule, pinned by `tests/fixtures/board_parity.json`.
- 11: the panel shows 0 GEÇTİ / 0 KALDI for `pytest -q` output and for `✔`/`✘` lines. Wanted: those are counted, and
  output with no recognised count shows no zero.
- 12: with two task notifications in one text both tasks get the first one's status. Wanted: each its own.
- 13: `board.py` ends in a traceback when STATE.json is not an object, `cards` is not an object, a card is not an
  object, or a card file is not UTF-8. Wanted: one `warning:` line on stderr, the rest of the board drawn, exit 0.
- 16: `board.py`, the panel, `lead.py` and `intake.py` read three digits of a card id, `run_card.py` three or more.
  Wanted: `T[0-9]{3,}` everywhere.

## Done when
- Each finding has a test that is red before the fix and green after it.
- Every `tests/*_tests.sh` and `claude plugin test plugins/delix-board` exit 0, on Python 3.9 and 3.12+.
- README, README.tr, the site and CHANGELOG say what changed in behaviour, and nothing else.

## Out of scope
- `common.py`, `write_gate.py`, `bash_gate.py`, `stop_gate.py`, `hooks.json`, `feedback.py`, `triage.py`.
- Findings 14 and 15 (their own branch and PR).

## How to build (not acceptance criteria)
- Work on a new branch `pano-board-saglamlik`, never on the default branch. Commit there; leave `docs/delix/` out of the commits.
- Before the first edit run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` and note the tests that are already red.
- For each criterion write a failing test first and see it red for the expected reason: the missing or wrong
  behaviour, not a typo or an error. Then make it green. Never change or weaken an existing test.
- For a bug: reproduce it first, then write the root cause in one sentence before you change code. Make one change at a
  time. After 3 failed fix attempts stop and report what you tried.
- Before you say done, run the full `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` fresh. Report per criterion the command and its result, the red
  and green lines included, then your assumptions and what you left out.
- Do not change this request or its file: the review takes its criteria from the file.
- Do not merge and start no reviewer of your own. The review is
  `/delixcrew:verify pano-board-saglamlik --request docs/delix/verifications/2026-12-25-pano-board-saglamlik.request.md`; the user runs it.
