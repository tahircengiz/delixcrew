# T112 🔐 — Hooks: close a gap in the implementer gates

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T112 | S | 3 | backend | 71 | open |

**🔐 Approved:** 2026-12-26 tahircengiz (again on 2026-12-26 for fix round 1, which adds `bash_gate.py`)

> 🔐 Tier 3: four of the files below are protected (`docs/delix/delix.json`). The lead adds the Approved line after the
> user's item-specific yes in chat and commits it to main before the session starts; the session branches from that
> commit.
> - **Private until released (K418, K532):** `SECURITY.md` asks for private reporting, so this public card names only
>   the class. The exact edits, the test file, the case table and the PR body are in the private brief that the dispatch
>   prompt carries below its public part. If the prompt has no `## Private brief (K532)` section, stop with
>   `NEEDS_CONTEXT`.

**Goal (1 sentence):** The card rules of an implementer session are enforced completely where today they are enforced
incompletely, and a case the hooks cannot judge fails closed; sessions without a card keep their behaviour,
except in the two cases that the brief names.
· **Spec:** none (size S; gate 1 is this card's approval).

**Docs/site:** none in this card; they go with T113.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `plugins/delixcrew/hooks/hooks.json`
- Modify: `plugins/delixcrew/scripts/write_gate.py`
- Modify: `plugins/delixcrew/scripts/common.py`
- Modify: `plugins/delixcrew/scripts/bash_gate.py` (fix round 1)
- Create: `tests/gate_coverage_tests.sh`

## Interfaces
- **Consumed, unchanged:** `find_card`, `gate_config`, `deny`, `git_budget`, `CardUnknown` of `common.py`.
- **Produced:** the messages and behaviour in the brief. No signature changes.

## Global Constraints
- Python 3.9 standard library only; no new dependency; no network. Added script lines have at most 120 characters.
- Any error, timeout or unreadable configuration in a card worktree denies.
- Existing rules keep their order and result. Existing messages change only where the brief quotes them.

## Base and result
Base: main `6966c55d1f5b68cc2677fbe49c13544e81a2ba0c`. sha256 prefixes (16 hex). Match the brief's current text before
each edit; if it differs, stop with `NEEDS_CONTEXT`. Use the Edit tool.

| file | base | after |
|---|---|---|
| `plugins/delixcrew/hooks/hooks.json` | `e0eb3cfcb4fed7f4` | `73d4b006cb014cc2` |
| `plugins/delixcrew/scripts/write_gate.py` | `4f4b1de1b8b30482` | `41b8d38b27c70ab4` |
| `plugins/delixcrew/scripts/common.py` | `e63e92f18975b8e6` | `54327d1943cd6462` |
| `tests/gate_coverage_tests.sh` | (new) | `599b909959d51216` |

### Fix round 1 (before the push)
Base: commit `773029561514719cd94bff989c8148a31b3f09d3`. The edits are in the private fix-round message; without it, stop
with `NEEDS_CONTEXT`.

| file | base | after |
|---|---|---|
| `plugins/delixcrew/scripts/bash_gate.py` | `65f30ba3b1c65311` | `c834428b433c48e0` |
| `plugins/delixcrew/scripts/write_gate.py` | `41b8d38b27c70ab4` | `2cc8008bb06d67c5` |
| `plugins/delixcrew/scripts/common.py` | `54327d1943cd6462` | `7e779528c493953f` |
| `tests/gate_coverage_tests.sh` | `599b909959d51216` | `979f6ba3f1f9efc5` |

Rebase on origin/main first (it carries this card). Test first: red 58 `✔`, 10 `✘`, exit 1; green 68 `✔`, no `✘`, exit 0,
on Python 3.9 too. Then the full suite, 40 files, in the two ways the private message names.
Commit by name: `T112: düzeltme turu 1`. Stop before the push again.

## Steps
1. Baseline: `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → 39 files, exit 0.
2. Write the new test from the brief and run it on the base code; see **red**: 19 `✔`, 34 `✘`, exit 1.
3. Apply the brief's edits; run the new test; see **green**: 53 `✔`, no `✘`, exit 0. Repeat it on Python 3.9: put a folder
   whose `python3` is `/usr/bin/python3` (3.9.6 here) first on `PATH`.
4. Compare the four sha256s with the table.
5. Commit the four files by name: `T112: uygulayıcı kapılarındaki boşluk kapatıldı`. **Stop and report. Push only after
   the lead says T113 is ready.** Then `git push -u origin HEAD`, and open the PR with the brief's neutral body.

## Verification command → expected output
- `bash tests/gate_coverage_tests.sh` → 53 `✔`, no `✘`, exit 0.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → 40 files, exit 0.
- `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0.

**App flow:** none: the project has no `.claude/skills/verify-app/SKILL.md`; the lead checks it in a real session.

## Review Focus
- Every row of the brief's case table, in both directions: denied and still allowed.
- Fail closed: malformed configuration, unexpected input, git without an answer, no `python3`.
- Sessions without a card behave as before, except in the brief's two cases. Older Claude Code versions still load every existing gate.

## Don'ts
- Untouchable: every other hook script, `.github/**`, `docs/delix/**`, the docs, the site, skills, templates and every
  existing test file. If a test looks wrong, stop with `NEEDS_CONTEXT`.
- Nothing from the brief goes into the branch name, the commit message, the PR title, the PR body or a comment (K532).

## Report contract
`.delix/report.md` (at most 1K tokens): the status token; red and green counts; the Verification outputs; tool versions;
the four sha256s; the `**PR:**` line (at the stop before the push:
`none (<branch> @ <sha>)`, the number after it); assumptions; every hook denial of your own commands.

## Review findings (filled by the lead)
- Fix round 1 came before the push (table above); the five files on the PR head have the card's hashes.
- Review round 1 (`0eaaff5`, PR #180): CI green. qa first gave REJECT (1 P1) and withdrew it after the lead's live probe:
  ACCEPT_WITH_NOTES, no P0 or P1; its one P2 was met by the green CI. security 🔐 HUMAN_APPROVAL for the protected paths,
  nothing above Low; one Low, in the off-repo note (K418).
- Gate 2: maintainer 2026-12-26; merged as `4725390`.
