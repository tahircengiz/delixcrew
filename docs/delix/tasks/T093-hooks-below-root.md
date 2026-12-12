# T093 🔐 — Hooks: the implementer gates find the card from any directory below the worktree's root

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T093 | S | 3 | backend | 55 | open |

**🔐 Approved:** 2026-12-12 tahircengiz

> 🔐 Tier 3: `scripts/common.py`, `scripts/write_gate.py`, `scripts/bash_gate.py` and `scripts/stop_gate.py` are in
> `protected_paths` of `docs/delix/delix.json`. The lead adds the Approved line under the table after the user's
> item-specific yes in chat and commits it to main before the session starts. Without that line, stop with `BLOCKED`.

**Goal (1 sentence):** The write gate, the Bash gate and the Stop gate stay active when the session's shell stands below
the card worktree's root, and judge every path, git command and test run from that root.
· **Spec:** none (size S; gate 1 is this card's approval). Source: the maintainer's request in chat, 2026-12-12; K647,
K648. The gap is a documented one: README "Known limits" names "a cwd below the worktree root" (T046, K361), so this card
is public in full.

**Why now:** the README lists the gap beside deliberate evasion, but it also happens by accident: the app keeps a
`cd web` for the next call, and the three hooks are off until the shell is back at the root.

## Behaviour (what the maintainer approves at gate 1)
1. The hooks look for the card from the shell's directory upward. A subdirectory, a submodule, a repository or a worktree
   made inside the card worktree is under its gates.
2. A linked worktree does not take the card of a main checkout above it, because card worktrees and ordinary ones lie in
   `<main checkout>/.claude/worktrees/`. The shell's directory decides, not the session: whoever stands in a card
   worktree, at any depth, is under its gates (until now only at its root); everywhere else nothing changes.
3. A relative path in Write or Edit counts from the shell's directory. A shell write (redirect, `cp`, `mv`, `tee`) is
   matched from both directories, since the command may start with `cd ..`; so in `web/` a redirect into `scripts/x.py`
   is denied when `scripts/**` is protected, also where it means `web/scripts/x.py`. Inside a protected directory every
   relative word after a redirect, `cp`, `mv` or `tee` counts as a path there, a source too; a file descriptor (`2>&1`)
   and an option do not. Accepted false denials.
4. A push is allowed only when the shell stands in the card worktree's own work tree; from a submodule, a repository or
   a worktree inside it is always denied. The scan before a commit runs at the root (the whole index) and, when the
   shell stands in another repository inside, there too.
5. The Stop gate runs the commands at the root. Its approval is still bound to that root's repository and list.
6. With the shell at the root nothing changes.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify, protected: `scripts/common.py` (A1), `scripts/write_gate.py` (A2–A5), `scripts/stop_gate.py` (A6–A8) and
  `scripts/bash_gate.py` (A9–A14)
- Create: `tests/subdir_gate_tests.sh`
- Modify, existing test: `tests/hook_tests.sh` (T1, one line: the "no card" directory lies inside a directory that holds
  a card, so it moves to a directory of its own; no check changes)
- Modify: `README.md` (D1–D6), `README.tr.md` (D7–D12), `site/usage.html` (E1–E3, E7),
  `site/tr/usage.html` (E4–E6, E8) and `CHANGELOG.md` (F1)

## Interfaces
- **Produced:** `common.find_card(cwd)` → `(root, card)`: the nearest directory, `cwd` itself or one above it, whose
  `card_path` gives a card; `(cwd, None)` when there is none. `common._linked_worktree(root)` → bool, private.
- **Consumed, unchanged:** `card_path` still decides what a card is (local, untracked, at a work tree root, not
  finished); `gate_config`, `matches`, `matches_both`, `trust_key`, `is_trusted`, `git`. No signature changes.
- **In the gates:** `cwd` is the card worktree's root after `find_card`; `shell` is the shell's directory; in
  `bash_gate.py`, `tree` is the work tree a git command acts on, `""` when git cannot name it or another repository
  claims the root.
- **Messages:** every existing text stays. One new text: `delixcrew: git rev-parse failed; commit blocked`.

## Global Constraints
- Python 3.9 standard library only; no new import from it, no new dependency, no network.
- The texts in `docs/delix/tasks/T093.edits.md` are final. Copy them as they are; add no other text.
- Use the Edit tool for the edits and the Write tool for the new test; no shell writes into these files.
- The hooks of your session are those of the main checkout, so the gap is open for you: keep the shell at the worktree's
  root in every call (no `cd`; use paths from the root).
- CLAUDE.md site rule: the English and Turkish pages say the same. No version or `data-version` change.

## Base and result
Base: main `efd9e4d`, full SHA `efd9e4d04265942dc8d81b6ae6e1058cb42efe68`. The card's own commit is later and
touches none of these files. sha256 prefixes (16 hex, `shasum -a 256 <file>`):

| file | base | after |
|---|---|---|
| `scripts/common.py` | `974a2e00b1acd5b8` | `04559b6b65745db0` |
| `scripts/write_gate.py` | `de601974e61d2518` | `072a52f99514bb1c` |
| `scripts/bash_gate.py` | `b72f8c943ea361c3` | `5363e978393de60d` |
| `scripts/stop_gate.py` | `e5c0971fbbdad006` | `e5adcadd644be49d` |
| `tests/subdir_gate_tests.sh` | (new) | `6b67f6131418a384` |
| `tests/hook_tests.sh` | `673d09b5a2bcdecb` | `f4aab87e590e33fa` |
| `README.md` | `1c821140e7d38b5d` | `ffef3d1e99c3ecb2` |
| `README.tr.md` | `d26127686bcc35f7` | `59fc9cc5f9b3851e` |
| `site/usage.html` | `042f6814475a43be` | `4f55d032a7115bb3` |
| `site/tr/usage.html` | `371c12a754bbe031` | `fa1aa0676c41b7ee` |
| `CHANGELOG.md` | `74c44f9ff470468b` | `47d8a049a02fd881` |

## Steps
**Before every full suite run:** `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` must print nothing, whatever project
that gate belongs to, because the timing tests are sensitive to load (I050). If it prints a process, wait until it ends
and say so in the report.

1. **Base check.** One command per call:
   - `git fetch origin`
   - `git merge --ff-only origin/main`
   - `git diff --quiet efd9e4d04265942dc8d81b6ae6e1058cb42efe68 HEAD -- scripts/common.py scripts/write_gate.py scripts/bash_gate.py scripts/stop_gate.py tests/hook_tests.sh README.md README.tr.md site/usage.html site/tr/usage.html CHANGELOG.md`
     → exit 0.

   If the merge fails or the last command is not exit 0, stop with `NEEDS_CONTEXT`.
2. **Baseline.** `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` in the foreground with `timeout` `600000`
   → exit 0, 28 files. If one timing test is red, run that file once alone; if it is red again, stop with `BLOCKED`.
3. **Red.** Write `tests/subdir_gate_tests.sh` and make T1. Then `bash tests/subdir_gate_tests.sh` → last line `FAILED`,
   exit 1, 33 `✔` and 49 `✘` (without gitleaks on PATH 31, 48 and one skip line). With any other count, stop with
   `NEEDS_CONTEXT`. Do not end your turn between Steps 3 and 5: the Stop hook runs the suite and is red there on purpose.
4. **Edit.** Make A1–A14, D1–D12, E1–E8 and F1, in the order of the edits file. If a Find does not occur exactly once,
   stop with `NEEDS_CONTEXT`.
5. **Green.** `shasum -a 256` on the 11 files: the first 16 hex equal the table. If one differs, find the paste error
   before you go on. Then `bash tests/subdir_gate_tests.sh` → 82 `✔`, no `✘`, `ALL PASSED`.
6. **Full suite** as in Step 2 → exit 0, 29 files. Then `claude plugin validate .` → exit 0.
7. **Python 3.13.**
   `P13="$(mktemp -d)" && ln -s /opt/homebrew/bin/python3.13 "$P13/python3" && for t in subdir_gate hook trust push_gate push_line push_scan gitdir_gate write_gate_case; do PATH="$P13:$PATH" bash "tests/${t}_tests.sh" || exit 1; done`
   → exit 0.
8. **Look at the pages.** Open `site/usage.html` and `site/tr/usage.html` in a browser and read the three changed items
   under Known limits: the text is whole and the `<code>` parts are closed. Without a browser write "pages not rendered"
   in the report.
9. **Evidence.** Write the Verification outputs to `.delix/evidence/verification.txt`, one block per command:
   `$ <command>`, its output, `[exit <code>]`.
10. **Commit and PR.** One call each:
    - `git add` with the 11 paths by name;
    - `git commit -m "T093: uygulayıcı hook'ları kartı worktree kökünün altından da bulur (K647)"`;
    - `git push -u origin HEAD`, alone, from the worktree root;
    - write `.delix/pr-body.md` with the Write tool: the card link, what changes (Behaviour 1–6 in short), `## How I
      tested` (the commands with exit codes and counts) and the assumptions;
    - `gh pr create --title "<the commit subject>" --body-file .delix/pr-body.md`.

## Lead prototype (2026-12-12)
The edits file, replayed by a parser on a fresh clone of `efd9e4d`, gives the hashes of the table. New test: red
33 `✔` and 49 `✘` (without gitleaks on PATH 31, 48 and one skip line);
green 82 `✔` on Python 3.9.6 and 3.13.13, and 79 `✔` with one skip line without gitleaks. Undoing the parts of
the fix one at a time (16 variants) turns the new test red each time. On that tree the full suite
(29 files) and `claude plugin validate .` give exit 0. In a session without a card the walk adds 0.4 ms per call in a directory 40 levels deep. git 2.54.0, gitleaks 8.30.1.
The design had one round of `architect` and `security`, the card one more of `architect`; the findings are in the edits.

## Verification command → expected output
- `bash tests/subdir_gate_tests.sh` → 82 `✔`, no `✘`, last line `ALL PASSED`, exit 0 (gitleaks on PATH).
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, 29 files (the run of Step 6).
- The Python 3.13 line of Step 7 → exit 0.
- `claude plugin validate .` → exit 0.
- `shasum -a 256` on the 11 files → the prefixes of the table.
- `git diff --numstat origin/main...HEAD` → exactly the 11 lines below (added, removed, file).

```
7 0 CHANGELOG.md
20 9 README.md
18 9 README.tr.md
38 11 scripts/bash_gate.py
26 0 scripts/common.py
4 4 scripts/stop_gate.py
7 4 scripts/write_gate.py
3 3 site/tr/usage.html
3 3 site/usage.html
1 1 tests/hook_tests.sh
181 0 tests/subdir_gate_tests.sh
```

## Review Focus
- **Still silent?** Any directory at or below the card worktree's root where one of the three hooks does not act, or acts
  on another repository, outside the limits the README names after D6.
- **New trust:** walking up accepts no card, `delix.json` or command list that `card_path` and `is_trusted` did not accept
  before; nothing runs at the Stop gate without the user's approval.
- **Fail closed:** git missing, a timeout, a deleted directory or a bare repository below the root deny a push and a
  commit.
- **Free sessions:** the main checkout without a card, an ordinary worktree, a directory outside a repository: no output
  and no git call that was not there before.
- **The one changed line of `tests/hook_tests.sh`** moves a fixture; no check is removed or loosened.
- The reviewers compare the changed files with Files by hand, because the session runs under the old hooks.

## Don'ts
- Untouchable: `scripts/trust.py`, every other script, `hooks/**`, `.github/**`, `.gitleaks.toml`, `.claude-plugin/**`,
  `plugins/**`, `skills/**`, `agents/**`, `templates/**`, `evals/**`, every other test file, `docs/delix/**` (STATE.json
  too), and every line of the 11 files that the edits file does not quote.
- Change no signature and no existing message. Add no option.
- If a test looks wrong, stop with `NEEDS_CONTEXT`.

## Out of scope (each with the reason)
- The version, the 0.9.0 release and its `data-version` marks: the release card (STATUS §27).
- A shell outside the card worktree, a repository inside it with its own untracked card, and a worktree made inside a main
  checkout that is itself the card worktree: the README names them as limits (D6, D12). Closing the last one would gate
  ordinary worktree sessions.
- `git -C <dir> commit` is not scanned before the commit, as before; the scan before a push reads every commit (K530).

## Report contract
`.delix/report.md` (at most 1K tokens): the status token, the red and green counts, the Verification results with the
evidence file, `python3 --version`, `git --version`, `gitleaks version`, the PR number in the `**PR:**` line, the branch,
assumptions, and every hook denial of your own commands. Do not write STATE.json. Read only this card, the edits file and
the dispatch prompt.

## Review findings (filled by the lead)
- Round 1 (deterministic gate; 85a8ad1, PR #122): CI `test` is red, no review was opened. The 11 files equal the lead
  prototype byte for byte, so the defect is in the card's own test text, not in the hooks.
- **[P1, fix] `tests/subdir_gate_tests.sh:35`.** The bare repository `o.git` takes its HEAD from the machine's
  `init.defaultBranch`. On the CI runner that is `master`, so the clone `P` has no files and five checks fail (D7 web, D7
  sm, N12 for the three gates). Reproduced on macOS with a `GIT_CONFIG_GLOBAL` that sets `init.defaultBranch = master`:
  the same five.
  - Fix: point that HEAD at `refs/heads/main` right after the `init` (one line split into two, +1 line).
  - After the fix: sha256 prefix of the test `310fc8c047d52016`, numstat `182 0`; this replaces the table and the
    numstat line above for this file. The other ten files do not change.
  - Lead prototype: 82 `✔` with `main` and with `master`, on Python 3.9.6 and 3.13.13; 79 `✔` and one skip line without
    gitleaks; on the old hooks still 33 `✔` and 49 `✘`.
- Round 2 (acd6427, PR #122): deterministic gates green. CI `test` and `check` pass; the 11 files equal the lead's
  prototype of the fix; the lead's own run of the full suite on the head gives exit 0 (29 files).
  - qa: ACCEPT (0 P0, 0 P1).
  - security: 🔐 HUMAN_APPROVAL, nothing above Low and nothing that blocks the merge. Two Low points, both measured by the
    lead on the head and on the base; the detail is in the out-of-repo lead note (K418). No fix in this card.
