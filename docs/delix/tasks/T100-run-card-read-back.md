# T100 — Harden the result read-back of `scripts/run_card.py` (K723)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T100 | S | 2 | backend | 60 | open |

**Goal (1 sentence):** close T097's accepted security Low (DoS class, K723); the requirement and the test design are in
the lead's message to this session, out of the repository (K418). · **Spec:**
`docs/delix/specs/J-terminal-card-launch.md` REQ-3 (:66-68), K723 (:247-249); card approved by the maintainer in chat
(K729).

## Files (base `669bdd6`; these two only)
- Modify: `scripts/run_card.py` (the import block at line 14; one module constant after line 41; `last_result`,
  lines 74-91)
- Modify (test, new checks only): `tests/run_card_tests.sh` (stub comment line 35; new stub modes after line 52; new
  checks G8-G10 after line 239; the 44 existing checks stay byte for byte)

## Interfaces
- Produced, as today: the CLI, the stdout lines (`log:`, `pid:`, `result: ...` or `result: missing`) and the exit codes
  0/2/3/4/5 of spec §4 stay exactly as they are.
- `last_result(log)` keeps its signature and contract: the parsed result object (a dict) or `None`; `main()` calls it
  as today.

## Global Constraints (verbatim from the spec)
- REQ-3 (:67-68): "The system SHALL child'ın stream-json çıktısını worktree'nin git dizinine yazmak, başlarken log
  yolunu, bitişte özet satırını basmak (K693)."
- K710, K717, K721 (spec §9, :233-246) stay in force as written: the open flags, the regular-file check, the 0600 log
  and the summary value filter are not modified.
- §8 (:180): the test stops before any run when `claude` does not resolve to the stub.
- Repository rules: Python 3.9 standard library (Mac 3.9.6, CI 3.12, 3.13 shim; no `match`, no `X | Y`); the test file
  stays ASCII (non-ASCII as `\uXXXX` through python); the test passes with `init.defaultBranch=master` and without
  gitleaks on PATH; no process group is killed; new lines at most 120 characters.

## Steps
1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `git diff --quiet 669bdd6 -- scripts/run_card.py tests/run_card_tests.sh` → exit 0;
   - `bash tests/run_card_tests.sh` → 44 ✔, `ALL PASSED`;
   - `ls tests/*_tests.sh | wc -l` → 32.
2. **Red.** Add the stub modes and the checks G8-G10 exactly as the lead's message gives them, then run
   `bash tests/run_card_tests.sh`. Expected: the red counts in the message, `FAILED`, exit 1. Do not end your turn
   between Steps 2 and 4, because the Stop hook is red there on purpose.
3. **Implement** in `scripts/run_card.py` exactly what the lead's message gives: `import io`, one constant and the new
   `last_result`. Nothing else in the file.
4. **Green.**
   - `bash tests/run_card_tests.sh` → **47 ✔**, `ALL PASSED`, exit 0.
   - Python 3.13: `P13="$(mktemp -d)" && ln -s /opt/homebrew/bin/python3.13 "$P13/python3" && PATH="$P13:$PATH" bash
     tests/run_card_tests.sh` → 47 ✔.
   - Master branch: `G="$(mktemp -d)/gc" && printf '[init]\n\tdefaultBranch = master\n' > "$G" &&
     GIT_CONFIG_GLOBAL="$G" bash tests/run_card_tests.sh` → 47 ✔.
5. **Full suite.** First, `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` must print nothing; if it prints a process,
   wait and say so in the report. Run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, 32 files.
   Then `claude plugin validate .` → exit 0, with the base's warnings.
6. **Evidence.** `.delix/evidence/verification.txt`, one block per command: `$ cmd`, its output, `[exit n]`.
7. **Commit and PR**, one call each:
   - `git add scripts/run_card.py tests/run_card_tests.sh`;
   - `git commit -m "T100: harden the result read-back (K723)"`;
   - `git push origin <branch>`, with the branch from `git branch --show-current`;
   - `.delix/pr-body.md` with `## How I tested`: the commands, the ✔ counts and the `ALL PASSED` line, not the G8-G10
     lines;
   - `gh pr create --title "T100: harden the result read-back (K723)" --body-file .delix/pr-body.md`.

## Verification command → expected output
- `bash tests/run_card_tests.sh` → 47 ✔, `ALL PASSED`, exit 0; the 3.13 and master runs give the same.
- `LC_ALL=C grep -c '[^ -~]' scripts/run_card.py tests/run_card_tests.sh` → `0` for each, `[exit 1]`.
- `grep -cE 'start_new_session|shell=True|preexec_fn|kill 0|kill -- -' scripts/run_card.py tests/run_card_tests.sh` →
  `0` for each.
- `git diff --name-only origin/main...HEAD` → exactly the 2 Files.
- Full suite → exit 0, 32 files; `claude plugin validate .` → pass.

## Review Focus
- The edit stays inside `last_result`, one constant and `import io`. The requirement in the lead's message is met word
  for word.
- The K710, K717 and K721 behaviour is the same: open flags, the regular-file check before any read, and the summary
  value filter.
- Semantics: "the last line that parses as a JSON object with `type` `result`" still holds within what the function
  reads.
- The CLI, the stdout lines and the exit codes are as in spec §4.
- The new checks fail within their time limit when the code regresses. They leave no process behind and never kill a
  process group.
- Python 3.9 / 3.12 / 3.13 parity.

## Don'ts
- Touch nothing outside Files. This includes `scripts/common.py`, `scripts/write_gate.py`, `scripts/bash_gate.py`,
  `scripts/stop_gate.py`, `hooks/**`, `.claude-plugin/**`, `skills/**`, `README*`, `site/**`, `CHANGELOG.md` and
  `docs/**` (`docs/delix/**` too). Do not touch any existing check or stub mode either.
- Do not describe the weakness in a commit message, the PR title, the PR body or a code comment. Comments say only what
  the lead's message gives. The commit message and the PR title are `T100: harden the result read-back (K723)`.
- No new option, no new dependency, no tag, no merge.
- Do not add `scripts/__pycache__/`.
- If a test looks wrong, do not alter it: stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (at most 1K tokens):
- the status token;
- the baseline, red, green, 3.13 and master counts, the full suite result and the evidence file;
- `python3 --version`;
- the `**PR:**` line and the branch;
- every hook denial and your assumptions.

Do not write STATE.json. Read only this card, the lead's message and `scripts/run_card.py`.

## Lead prototype (2026-12-19)
A scratch copy of `669bdd6` with the lead's message applied gave the red and green counts the message names, the same
with Python 3.13 and with `init.defaultBranch=master`; four code mutations each turned a new check red or slower as
expected. The numbers and hashes are in the lead's out-of-repo note (K418).

## Review findings (filled by the lead)
- Round 1 (`9238e72`, PR #129): Stop gate run 1 hit its 540 s limit under load with no failing check, run 2
  `[exit 0]`; CI green. Lead, from `git archive`: sha256 of both Files equal to the prototype, `run_card_tests.sh`
  47 ✔ on Python 3.9.6 and 3.13. qa ACCEPT (no finding), security CLEAN; the security notes and the lead's
  measurement for them are in the out-of-repo note (K418). No fix round.
