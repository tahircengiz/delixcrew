# Verification — pano-board-saglamlik (2026-12-25)

| input | sha | base | tier | verdict | cost |
|---|---|---|---|---|---|
| pano-board-saglamlik (PR #151) | e078396 | e45e5d0 | 2 | FIX | not measured |

Request / acceptance criteria source: `docs/delix/verifications/2026-12-25-pano-board-saglamlik.request.md` · Patch: `docs/delix/verifications/2026-12-25-pano-board-saglamlik.patch` · Files touched: 16 (🔐: none)

Criteria checked, word for word:

### Request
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

### Done when
- Each finding has a test that is red before the fix and green after it.
- Every `tests/*_tests.sh` and `claude plugin test plugins/delix-board` exit 0, on Python 3.9 and 3.12+.
- README, README.tr, the site and CHANGELOG say what changed in behaviour, and nothing else.

## Deterministic gates
| gate | command | result | evidence (last lines) |
|---|---|---|---|
| gitleaks (diff) | `gitleaks git --log-opts=e45e5d0..e078396 -c .gitleaks.toml` | PASS | no leaks found, 1 commit |
| gitleaks (archive) | `gitleaks dir . -c .gitleaks.toml` | PASS | no leaks found, 5.78 MB |
| local tests | every `tests/*_tests.sh` in the archive, 4 at a time, Python 3.15.3 | PASS 34/34 | all exit 0 |
| pane tests | `claude plugin test plugins/delix-board` | PASS 131/131 | exit 0 |
| extra check | `claude plugin validate .` | PASS | Validation passed |
| GitHub CI | `gh pr checks 151` (Python 3.12) | PASS | test, check |
| remote isolated unit | — | not run: no delix.json.verify | — |
| full suite | — | not run: no --full | — |

Python 3.9.6 and 3.13: 34/34 on the same commit in the working session, before this verification; not repeated from the archive.

## Findings
Shortened from the reviewers' text; "reproduced" = run by the lead on the archive.
### qa — REJECT (0 P0 / 1 P1)
- [P1] board.py:550-552, parse.ts `deriveUnsafe` · an open card with neither `tier` nor `file` in STATE never has its card file read by the queue: the table shows tier 2 and no gate, Waiting on you lists `tier 3 approval`. Reproduced.
- [P2] parse.ts `runProgress` · with `-rA` / `-rP`, `PASSED path::test` lines are counted again by pytest's last line (1 passed gives 2). Reproduced.
- [P2] data.ts:385, parse.ts `num` · for a card without a ledger the pane's lock reads the tier by another rule than board.py and `derive`: `" 2 "`, `"4"`, `"0"` give no lock. Reproduced.
- Unsure: integer `tier: 0` shows no 🔐 in the table but waits in the queue. Not reproduced.
### security — CLEAN
- [Low] board.py `_file_tier`, parse.ts `fileTier` · the first `| T<nnn> |` row anywhere in the card file gives the tier, also another card's row in a later section, and any digit in the cell counts (`2 -> 3` reads as 2, `12` as 1). The approval is then not listed. A merge is not affected. Reproduced.
- Unsure: `<task-id>` pattern in parse.ts backtracks quadratically on a malformed notification. Measured: 40,000 spaces 1.35 s; 0 ms with `+` for `*`.
- Unsure, input validation, display only: not tried; in the note outside the repo (K418).
- Scanners: gitleaks on the patch, clean.
## Not run
- remote isolated unit: no delix.json.verify · full suite: no --full · the pane in a live Claude Code session
## Verdict
**FIX** · qa P1 (the queue and the card table disagree) · applying is the user's; after the fix run `/delixcrew:verify pano-board-saglamlik` again.

## Second pass (same day, after the fixes; user approved the fix round)
| sha | what was read | gates | qa | security |
|---|---|---|---|---|
| 3033452 | the fix diff | 37/37 on Python 3.9.6 and 3.13, pane 131/131, gitleaks PASS, CI PASS | ACCEPT_WITH_NOTES (1 P2) | CLEAN (1 Low, the same point) |
| b5cb40e | the diff that closes it | 37/37 on Python 3.9.6 and 3.13, pane 131/131, gitleaks PASS | ACCEPT_WITH_NOTES (0 P0 / 0 P1, 1 P2) | not run on this two-line diff; it applies its own suggestion |

All findings of the first pass are closed. Open, not blocking:
- [P2] board.py · the Markdown card table prints `None` for a tier it cannot read (before: the raw cell, or `None` without a row). Display only.
- Unsure (security, input validation, display only): not tried; in the note outside the repo (K418).

Suites ran from the worktree at the committed code, not from the archive.

**Verdict at b5cb40e: ACCEPT** · merged by the user's decision: PR #151, `eb72f8a`.
