# T095 🔐 — 0.9.1: the Stop gate runs at every stop, Low security fixes in the Bash hook and the lead record

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T095 | S | 3 | backend | 57 | open |

**🔐 Approved:** 2026-12-16 tahircengiz

> 🔐 Tier 3: `scripts/bash_gate.py`, `scripts/stop_gate.py` and `.claude-plugin/plugin.json` are in `protected_paths` of
> `docs/delix/delix.json`. The lead adds the dated `🔐 Approved` line under the table after the maintainer's
> item-specific yes in chat and commits it to main before the session starts. Without that line, stop with `BLOCKED`.

> **Private until merged (K418, K532, K661):** `SECURITY.md` asks for private reporting, so this public card names the
> files and the class of the security fixes, and no form of a finding. The exact text of every edit, what each one
> closes and what stays open are in a private brief outside the repository; the dispatch prompt gives its path and
> sha256. If the prompt has no `## Private brief (K532)` section, or the file is missing or has another sha256, stop
> with `NEEDS_CONTEXT`.

**Goal (1 sentence):** The Stop gate runs the project's tests at every stop of a turn, the open Low findings of the
security reviews are fixed, the texts that 0.9.0 left behind are corrected, and the result ships as **0.9.1**.
· **Spec:** none (size S; gate 1 is this card's approval). Source: the maintainer's decisions in chat, 2026-12-16; K536,
K650, K652, K659–K662.

## Behaviour (what the maintainer approves at gate 1)
1. **Stop gate (K660).** Until now the commands ran only at the first stop of a turn: when a Stop hook had already
   continued the turn (`stop_hook_active`), the next stop passed without a run, so a turn could end on red tests.
   - Every stop of the turn runs the commands again.
   - After the third red run of a turn the gate asks the implementer to write `BLOCKED` and name the failing command;
     the next stop passes without a run. A new prompt starts the count again.
   - When a Stop hook has already continued the turn and the work tree is the one of the last green run, the stop passes
     without a run. "The same" means HEAD, `git status`, and the size and time of every file it lists.
   - `.delix/stop-gate.json` keeps the count and that tree. If it cannot be read, the count is taken as used up, so a
     red turn always has an end.
   - A command that runs longer than 540 s counts as a red run, as before. All commands of one stop share the hook's
     600 s, as before.
   - Commands that are not approved never run and stop the turn once, as before; now also when the approval is lost
     later in the turn (the command list changed).
   - Unchanged: `NEEDS_CONTEXT` and `BLOCKED` in the report let the session stop; without a card, or with a finished
     one, there is no gate.
2. **Security fixes.** Low findings; classes: process integrity and input validation. Files: `scripts/bash_gate.py`,
   `scripts/lead.py`, `skills/review/SKILL.md`, `skills/dispatch/SKILL.md`, `skills/start/SKILL.md`. What a user can
   notice: the scan before a commit needs gitleaks 8.19 or newer, like the scan before a push (an older one denies every
   commit); a commit during an unresolved merge conflict is denied with a message; one unusually long command form is
   denied with a message that says how to split it.
3. **Texts (K536, K652).** The deny message for a push that shares its line no longer lists `commit`. READMEs and site
   say that a secret scan runs before the commits and pushes the hook recognises, and only with gitleaks installed.
4. **Version 0.9.1 (K662)**, dated 2026-12-16, with its CHANGELOG section and the eight version marks of the site.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify, protected: `scripts/bash_gate.py`, `scripts/stop_gate.py`, `.claude-plugin/plugin.json`
- Modify: `scripts/lead.py`, `skills/review/SKILL.md`, `skills/dispatch/SKILL.md`, `skills/start/SKILL.md`,
  `skills/implement/SKILL.md`
- Modify: `README.md`, `README.tr.md`, `site/index.html`, `site/tr/index.html`, `site/usage.html`, `site/tr/usage.html`,
  `CHANGELOG.md`
- Create: `tests/stop_rerun_tests.sh`, `tests/gate_followup_tests.sh`
- Modify, existing tests (listed so the write gate lets you edit them): `tests/argv_gate_tests.sh`,
  `tests/parse_gate_tests.sh`, `tests/push_line_tests.sh`, `tests/push_scan_tests.sh`, `tests/push_gate_tests.sh`,
  `tests/start_mode_tests.sh` and `tests/hook_tests.sh`. In the first six only the quoted message texts, one needle of
  the start skill and comments change. In `hook_tests.sh` one check changes what it expects, because Behaviour 1 changes
  it: after a red run in the same turn, a continued stop whose commands are not approved says so once (exit 2) and then
  passes; the old check expected the silent pass. No check is removed.

## Interfaces
- **Produced:** `.delix/stop-gate.json` = `{"red": <int>, "green": <64 hex or null>}`, written only by
  `scripts/stop_gate.py`. The private brief names the new functions; none is used by another script.
- **Consumed, unchanged:** `common.find_card`, `common.git`, `common.is_trusted`, `common.stop_commands`; the arguments
  and exit codes of `scripts/lead.py`; `test_command` and `extra_checks` of `delix.json`.

## Global Constraints
- Python 3.9 standard library only; no new dependency, no network.
- The texts in the brief are final. Copy them as they are; add no other text.
- Use the Edit tool for every edit. The two new tests are files beside the brief: copy them with `cp` (they are not
  protected paths), then compare the sha256.
- CLAUDE.md site rule: the English and Turkish pages say the same. delix-board keeps its own version.
- **What may go public:** the diff, the file names, commands, exit codes, counts, and Behaviour 1–4 of this card. Not
  public: what a finding is, how to reproduce it, and any sentence of the brief outside the diff. This holds for the
  commit message, the PR title, the PR body and every comment. `.delix/` stays local.
- The hooks of your session are those of the main checkout, so the old Stop gate and the old Bash hook watch you. Commit
  and push are two separate Bash calls. Keep the shell at the worktree's root in every call.

## Base and result
Base: main `1c9f119`, full SHA `1c9f119cb633350b220fa1f01f10977ff760af6d`. Later commits on main touch
none of these files. sha256 prefixes (16 hex, `shasum -a 256 <file>`):

| file | base | after |
|---|---|---|
| `.claude-plugin/plugin.json` | `1b3f908bbc9f6f49` | `152ac3501211838d` |
| `CHANGELOG.md` | `03ddadaca6320208` | `5d3a6fc90116cfe7` |
| `README.md` | `8a034f94a14aac6d` | `f3b5f3dabd01a300` |
| `README.tr.md` | `828c25ee1e50ef66` | `9b5920c017709500` |
| `scripts/bash_gate.py` | `5363e978393de60d` | `d6fe7437bb54a7e2` |
| `scripts/lead.py` | `e786851df81d39c2` | `75f3203548c9cdd9` |
| `scripts/stop_gate.py` | `e5adcadd644be49d` | `426ab65dd2cbe2b4` |
| `site/index.html` | `bd3c6afd884d9762` | `c0e4f33c522ffa44` |
| `site/tr/index.html` | `37cb33829df9d624` | `4e73accadda0b608` |
| `site/tr/usage.html` | `9e29bf4bb0801476` | `b9df8fc2f962bb1e` |
| `site/usage.html` | `f1018a7534e19724` | `3b3bc4490ae5f2fc` |
| `skills/dispatch/SKILL.md` | `96160d05ea1c9d73` | `b897def27e47fd3b` |
| `skills/implement/SKILL.md` | `b9d781859e8eed76` | `bcc68e79d38a3338` |
| `skills/review/SKILL.md` | `e8b38769b6bed3a7` | `17b05ef9f9da16a7` |
| `skills/start/SKILL.md` | `27461a867d385bc7` | `018680f803f212b6` |
| `tests/argv_gate_tests.sh` | `94e6261b0e056060` | `977d7b39c24e8c1d` |
| `tests/gate_followup_tests.sh` | `(new)` | `5f94289b9acbec28` |
| `tests/hook_tests.sh` | `f4aab87e590e33fa` | `932fa08f1ce86200` |
| `tests/parse_gate_tests.sh` | `ee9065bacec2f71a` | `7bfd430469382e71` |
| `tests/push_gate_tests.sh` | `5dd547fe12cfebcd` | `80a63fbf7146b529` |
| `tests/push_line_tests.sh` | `f801695ea4d3788b` | `791b4f3c831bc092` |
| `tests/push_scan_tests.sh` | `e6bf44e9e88fcbdf` | `205d6bc895080211` |
| `tests/start_mode_tests.sh` | `9fd595f0ac5eb1da` | `b09fa6c77c6bb13f` |
| `tests/stop_rerun_tests.sh` | `(new)` | `cfcc729dc839da63` |

## Steps
**Before every full suite run:** `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` must print nothing, whatever project
that gate belongs to, because the timing tests are sensitive to load (I050). If it prints a process, wait until it ends
and say so in the report.

1. **Base check.** One command per call: `git fetch origin`; `git merge --ff-only origin/main`; then `shasum -a 256` on
   the 22 existing files: each equals the base column. Compare the sha256 of the brief and of the two test files with
   the dispatch prompt. Otherwise stop with `NEEDS_CONTEXT`.
2. **Red.** Copy the two new tests and make the T edits. Then run the eight tests of the table below, one call each: the
   counts equal the red column. With any other count, stop with `NEEDS_CONTEXT`. Do not end your turn between Steps 2
   and 4: the Stop hook runs the suite and is red there on purpose.
3. **Edit.** Make the other edits in the brief's order (A, B, D, E, F). If a Find does not occur exactly once, stop with
   `NEEDS_CONTEXT`.
4. **Green.** `shasum -a 256` on the 24 files equals the after column. If one differs, find the paste error before you
   go on. The eight tests give the green column and end with `ALL PASSED`.
5. **Full suite.** `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` as a background call (about 8
   minutes, near the limit of a foreground call) → exit 0, 31 files. Wait for its result inside this turn: if you end the
   turn while it runs, the Stop hook starts a second suite beside it. If one timing test is red, run that file once
   alone; if it is red again, stop with `BLOCKED`. If at the end the Stop hook reports only `[timeout]` (its limit is
   540 s) and this step gave exit 0, say so in the report and stop. Then `claude plugin validate .` → exit 0.
6. **Python 3.13.**
   `P13="$(mktemp -d)" && ln -s /opt/homebrew/bin/python3.13 "$P13/python3" && for t in gate_followup stop_rerun hook lead push_scan subdir_gate trust; do PATH="$P13:$PATH" bash "tests/${t}_tests.sh" || exit 1; done`
   → exit 0.
7. **Look at the pages.** Open the four site pages in a browser and read the changed places: the version mark, the
   `stop_gate.py` box on both overviews, and the changed items on both usage pages. The text is whole and the `<code>`
   parts are closed. Without a browser write "pages not rendered" in the report.
8. **Evidence.** Write the Verification outputs to `.delix/evidence/verification.txt`, one block per command:
   `$ <command>`, its output, `[exit <code>]`.
9. **Commit and PR.** One call each:
   - `git add` with the 24 paths by name;
   - `git commit -m "Sürüm 0.9.1: Stop gate her durmada koşar, hook ve lead kaydında Low düzeltmeler"`;
   - `git push -u origin HEAD`, alone, from the worktree root;
   - write `.delix/pr-body.md` with the Write tool: the card link, Behaviour 1–4 in short, `## How I tested` (the
     commands with exit codes and counts; not the `✔` and `✘` lines of `gate_followup`), `## Merge sonrası (kullanıcı)`
     (below) and the assumptions;
   - `gh pr create --title "<the commit subject>" --body-file .delix/pr-body.md`.

   `## Merge sonrası (kullanıcı)`: the tag `v0.9.1` on the merge commit, a GitHub Release from that tag, then
   `claude plugin marketplace update delixcrew` and `claude plugin update delixcrew@delixcrew`, then a restart. No new
   Stop gate approval: `docs/delix/delix.json` does not change.

## Red counts (Step 2) and green counts (Step 4)
| test | red `✔` / `✘` | green `✔` |
|---|---|---|
| `tests/gate_followup_tests.sh` | 26 / 55 (without gitleaks on PATH 19 / 48) | 81 (67 and one skip line) |
| `tests/stop_rerun_tests.sh` | 41 / 17 | 58 |
| `tests/argv_gate_tests.sh` | 108 / 2 | 110 |
| `tests/parse_gate_tests.sh` | 70 / 2 | 72 |
| `tests/push_line_tests.sh` | 24 / 34 | 58 |
| `tests/push_scan_tests.sh` | 56 / 3 (without gitleaks on PATH 41 / 2) | 59 (43 and one skip line) |
| `tests/start_mode_tests.sh` | 76 `ok` / 1 `FAIL` | 77 `ok` |
| `tests/hook_tests.sh` | 187 / 1 | 188 |

## Lead prototype (2026-12-16)
The brief, replayed by a parser on a fresh copy of the base, gives the sha256s of the table. On that tree the full
suite gives exit 0 twice: Python 3.9.6 (31 files, 2339 `✔`, 392 s; the base 383 s) and Python 3.13 with
`init.defaultBranch = master` (31 files, 2339 `✔`, 363 s). Under heavy load from other programs one run took 515 s. git 2.54.0,
gitleaks 8.30.1.

## Verification command → expected output
- The eight tests of the table → their green counts, `ALL PASSED`, exit 0.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, 31 files (the run of Step 5).
- The Python 3.13 line of Step 6 → exit 0.
- `claude plugin validate .` → exit 0 (the base gives the same warnings).
- `shasum -a 256` on the 24 files → the after column.
- `grep -rlF '0.9.0' site .claude-plugin` → no output.
- `git diff --numstat origin/main...HEAD` → exactly these 24 lines (added, removed, file):

```
1 1 .claude-plugin/plugin.json
25 0 CHANGELOG.md
32 13 README.md
30 16 README.tr.md
156 42 scripts/bash_gate.py
9 3 scripts/lead.py
88 21 scripts/stop_gate.py
7 7 site/index.html
7 7 site/tr/index.html
6 5 site/tr/usage.html
6 5 site/usage.html
4 4 skills/dispatch/SKILL.md
3 3 skills/implement/SKILL.md
3 3 skills/review/SKILL.md
5 5 skills/start/SKILL.md
1 1 tests/argv_gate_tests.sh
329 0 tests/gate_followup_tests.sh
2 1 tests/hook_tests.sh
1 1 tests/parse_gate_tests.sh
1 1 tests/push_gate_tests.sh
3 3 tests/push_line_tests.sh
2 2 tests/push_scan_tests.sh
1 1 tests/start_mode_tests.sh
181 0 tests/stop_rerun_tests.sh
```

## Review Focus
- **Stop gate:** can a red turn still end without `BLOCKED`, `NEEDS_CONTEXT` or three red runs? Can a turn never end?
  Does anything run without the user's approval?
- **What the brief calls closed is closed**, and the points under "Left open on purpose" are known, not findings. The
  reviewers get the brief as a local file path.
- **No new false denial** in ordinary work; the cases are in `tests/gate_followup_tests.sh`.
- The changed lines of six existing tests follow the new message texts, and the one changed check of `hook_tests.sh`
  follows Behaviour 1; no check is removed.
- English and Turkish say the same; each changed claim is in the code or in a skill.
- The commit message, the PR title and the PR body name no finding and no reproduction.

## Don'ts
- Untouchable: `scripts/common.py`, `scripts/trust.py`, `scripts/write_gate.py`, every other script, `hooks/**`,
  `.github/**`, `.gitleaks.toml`, `plugins/**`, `agents/**`, `templates/**`, `evals/**`, every other test file,
  `SECURITY.md`, `docs/delix/**` (STATE.json too), and every line of the 24 files that the brief does not quote.
- No tag, no release, no `gh api` write, no merge. Add no option and no dependency.
- If a test looks wrong, stop with `NEEDS_CONTEXT`.

## Out of scope (each with the reason)
- Records under `docs/` that follow from this card: the lead writes them after the merge, because a card session does
  not write `docs/delix/**`.
- Intake I069 (deferred): it enters a card only with the maintainer's `accept I069`.
- `git -C <dir> commit` skips the scan before a commit, as before (a known limit); the scan before a push reads it.

## Report contract
`.delix/report.md` (at most 1K tokens): the status token, the red and green counts, the Verification results with the
evidence file, `python3 --version`, `git --version`, `gitleaks version`, the PR number in the `**PR:**` line, the
branch, assumptions, and every hook denial of your own commands. Name edits by their id only. Do not write STATE.json.
Read no other card and no spec; of the repository only the files you edit and what the implement skill names.

## Review findings (filled by the lead)
- Round 1 (`db99b48`, PR #124): the deterministic gates are green (CI `test` and `check` pass, the Stop gate gives
  `[exit 0]` twice, the 24 files equal the card's table). qa: ACCEPT_WITH_NOTES (0 P0, 0 P1, 2 P2). security:
  🔐 HUMAN_APPROVAL, one Low (class: process integrity); it stays private until the fix is merged (K418). The lead
  reproduced it on the branch; main does not have it. `/security-review` was not run: it reads the branch checked out in
  the lead's folder, which stays on main.
- **[fix, the maintainer's decision in chat]** One round for the Low finding, a time limit in the same script, and the two
  P2: `tree_id` read the old name of a rename without its status prefix (harmless), and the `stop_gate.py` item of both
  overview pages did not say that only a later stop of the same turn can skip the run. Five files; the exact edits are in
  the fix message to the session. After the fix (first 16 hex of the sha256), in place of the table above:
  `scripts/bash_gate.py` `49b3a37ae77f4a08`, `scripts/stop_gate.py` `96ece40f0f0163ea`, `site/index.html`
  `7a1b164278f538d5`, `site/tr/index.html` `2efb8fb3005b48ff`, `tests/gate_followup_tests.sh` `9b6026c58459d5c0`
  (83 `✔`; numstat 331 0). Full suite: 31 files, 2341 checks.
- Round 2 (`daa83e2`, whole diff): the deterministic gates are green (CI `test` and `check` pass, the Stop gate gives
  `[exit 0]` twice with 2341 checks, the five files equal the round 1 list and the other 19 the card's table). qa:
  ACCEPT_WITH_NOTES (0 P0, 0 P1, 1 P2). security: 🔐 HUMAN_APPROVAL, no finding; the round 1 finding is fixed. The lead
  also compared the old and the new Bash hook on 1500 generated commands: no crash, and no command that the old hook
  denies passes now.
- [P2, qa, not fixed] The limit of 16 directories counts the shell's own directory too, so 15 named directories pass
  and 16 are denied (measured). The README says it this way; the CHANGELOG line and the message do not. Intake I071
  (defer).
- Merged 2026-12-16 as `9c2b156`; the merged head is the reviewed `daa83e2`. Records of the lead after the merge:
  Spec I REQ-5 and the Stop hook lines of `docs/spec/ekip-tech-spec.md` follow the new behaviour; intake I070 is closed
  by this card, I065 keeps only its start skill half.
