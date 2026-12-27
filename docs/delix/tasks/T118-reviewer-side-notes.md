# T118 🔐 — Hooks and texts: close the remaining security notes on the reviewer side

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T118 | S | 3 | backend | 76 | open |

**🔐 Approved:** 2026-12-27 tahircengiz

> 🔐 Tier 3: `plugins/delixcrew/scripts/bash_gate.py` is a protected path (`docs/delix/delix.json`). The maintainer
> approved the card in chat. Applied in the lead's side session, without an implementer session (K852).
> - **Private until released (K418, K532):** `SECURITY.md` asks for private reporting, so this public card stays
>   general. The exact edits, the tests and the case table are in the private brief outside the repository. Without it, stop
>   with `NEEDS_CONTEXT`.

**Goal (1 sentence):** Close the remaining notes of the Spec L security reviews in the hook, its texts and the tests.
· **Spec:** none (size S; gate 1 is this card's approval).

**Docs/site:** none in this card; they go with the release card.

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `tests/reviewer_shell_tests.sh`
- Modify: `tests/contrarian_tests.sh`
- Modify 🔐: `plugins/delixcrew/scripts/bash_gate.py`
- Modify: `plugins/delixcrew/agents/security.md`
- Modify: `plugins/delixcrew/templates/contrarian-brief.md`

## Interfaces
- **Consumed, unchanged:** `read_input`, `deny`, `REVIEWERS`, `find_call_card` of `common.py`.
- **Produced:** the behaviour in the brief. No signature changes; `common.py` and `hooks.json` do not change.

## Global Constraints
- Python 3.9 standard library only; no new dependency; no network. Added lines have at most 120 characters.
- Except for the brief's fix 2, the rules for implementer sessions and for every session keep their result.

## Base and result
Base: main `65716fe`. sha256 prefixes (16 hex). If a base differs, stop with `NEEDS_CONTEXT`.

| file | base | after |
|---|---|---|
| `tests/reviewer_shell_tests.sh` | (new) | `87b7ca292386eafe` |
| `tests/contrarian_tests.sh` | `2d19bc4cf00734aa` | `9fb0d9b4ee72fc46` |
| `plugins/delixcrew/scripts/bash_gate.py` | `0301da6cd3427500` | `243ee1c9ffc122b6` |
| `plugins/delixcrew/agents/security.md` | `64fd8285418739f7` | `a0612597ab0db698` |
| `plugins/delixcrew/templates/contrarian-brief.md` | `0c1b9a26d7e8b6dc` | `33ef8255faf8ba7e` |

## Steps
0. No Approved line for T118 on this card: stop with `NEEDS_CONTEXT`.
1. Apply the brief's test part; run both test files on the base code; see **red** as the brief says. Commit the two
   files alone: `T118: tests`.
2. Apply the brief's fix part; see **green**. Compare the sha256s. Commit the three files by name:
   `T118: hook ve metin güncellemesi`.
3. **Stop. Push only when the release card is ready and the maintainer says so (as K811).** Both commits go in one push.

## Verification command → expected output
1. `bash tests/reviewer_shell_tests.sh | tail -n 1` → `ALL PASSED: 283`
2. `bash tests/contrarian_tests.sh | tail -n 1` → `ALL PASSED`
3. `bash tests/run_all.sh | tail -n 1` → `ALL PASSED: 45 test files, <s> s` (longer than the default Bash timeout)
4. `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0
5. `git log --reverse --name-status --format=%s origin/main..HEAD` → first the commit with only the two test files

**App flow:** none: hook script, texts and tests; the project has no `verify-app` skill.

## Review Focus
- In the brief.

## Don'ts
- Untouchable: every other file under `plugins/**`, `.github/**`, `docs/delix/**`, every other existing test, README,
  site, CHANGELOG, `plugin.json`.
- If a test looks wrong, **do not change it**: stop with `NEEDS_CONTEXT`. Do not widen a list.
- Nothing from the brief goes into the branch name, the commit message, the PR title, the PR body or a comment (K532).

## Report contract
`.delix/report.md` (≤ 1K tokens): status token · the `Red commit` line · the Verification outputs · PR number ·
assumptions · every hook denial of your own commands.

## Review findings (filled by the lead)
- Round 1, local, before the push (`6ce85fe`, with T119): qa ACCEPT, security 🔐 HUMAN_APPROVAL for the protected path only,
  no finding. No fix round. Gate 2: the maintainer, 2026-12-27; squash merge `16fa453` (PR #191).
