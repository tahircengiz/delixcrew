# T106: delix-board README command table follows the Spec K opening rule

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T106 | S | 1 | docs | 65 | open |

**Goal (1 sentence):** Make the command table in `plugins/delix-board/README.md` match Spec K: the bare command opens the view chosen by the opening rule, not Pano, and the Özet row lists what the view actually shows. · **Spec:** `docs/delix/specs/K-board-session-scope.md#REQ-2`, `#REQ-4` (intake I092)

> **Lead prototype (2026-12-19, on `0b1055c`):** the Step 2 edits applied to a copy of the README give checks 1–6
> below exactly `0 1 1 1 1 6`; the diff is 2 lines removed, 3 added.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `plugins/delix-board/README.md` (the command table only, lines 54–60 on `0b1055c`)
- Test: none. No test reads this README: `tests/*.sh` has no match for `delix-board/README`, and `plugins/delix-board/tests/fixtures.ts:54` only holds the string `README.md` inside a synthetic card.

## Interfaces
- Consumed (read only, do not change): `ARG_VIEWS` (`plugins/delix-board/hooks/register.tsx:29`, `ozet` and `özet` both map to `ozet`); `defaultView` (`hooks/views.tsx:754-758`); `ozet()` (`hooks/views.tsx:719-751`).
- Produced: none.

## Global Constraints (verbatim from the request)
- Only `plugins/delix-board/README.md` changes. Out of scope: `docs/spec/delix-board.md` (I093, deferred), `CHANGELOG.md`, version fields.
- README prose stays English (this file is English).

## Steps
1. Red: run the Verification greps below. Checks 1, 3, 4 and 5 fail on the current file.
2. In the table (README:54–60), make exactly these edits. Copy the rows byte for byte:
   - **Replace** the first cell of the pano row, `` `/delix-board` or `/delix-board pano` ``, with `` `/delix-board pano` ``. Leave the rest of that row unchanged.
   - **Insert** a new row directly under the separator line `|---|---|---|` (above the pano row):
     ```
     | `/delix-board` | by checkout (see above) | the opening rule above: a card worktree opens Kart with its own card, a lead's checkout Pano, any other checkout Özet |
     ```
   - **Replace** the whole Özet row (the last table row) with:
     ```
     | `/delix-board ozet` or `/delix-board özet` | Özet (summary) | the live STATE's lead row (path and branch; `Lead satırı yok` when there is none); among the cards that are not archived, the counts in progress, in review and being fixed, and how many wait on a gate; this branch's last verify record (verdict, date, report), else `Bu dal için verify kaydı yok: <branch>`, or `Dal yok (detached)` on a detached HEAD |
     ```
   - Do not touch lines 47–53, the bekleme, kart and olcum rows, or anything outside the table.
3. Green: run the Verification greps, then `test_command`; save their output to `.delix/evidence/verification.txt`.
4. Commit `T106: delix-board README table follows the Spec K opening rule`. Open a PR whose body has a "How I tested" section with the commands and their output.

## Verification command → expected output
Run from the repo root:
1. `` grep -cF '`/delix-board` or `/delix-board pano`' plugins/delix-board/README.md `` → `0`
2. `` grep -cF '| `/delix-board pano` | Pano (board) |' plugins/delix-board/README.md `` → `1`
3. `` grep -cF '| `/delix-board` | by checkout (see above) |' plugins/delix-board/README.md `` → `1`
4. `` grep -cF '| `/delix-board ozet` or `/delix-board özet` | Özet (summary) |' plugins/delix-board/README.md `` → `1`
5. `grep -cF 'Dal yok (detached)' plugins/delix-board/README.md` → `1`
6. ``grep -c '^| `/delix-board' plugins/delix-board/README.md`` → `6`
7. `git diff --name-only origin/main...HEAD` → `plugins/delix-board/README.md` (that single line)
8. `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0

## Review Focus
- The Özet "Shows" text must match `views.tsx:723-746`: lead = `leads.find(l => l.source) ?? leads[0]`; the counts come from non-archived cards with status `in_progress`, `in_review` and `fixing`; the gate count is non-archived cards with `gates.length > 0`; the record is the last verification whose `input` or `name` equals the branch, shown as `verdict · date · report`.
- The new bare-command row must agree with README:50–52 and `defaultView` (`views.tsx:754-758`).
- No other row and no prose outside the table changed.

## Don'ts
- Untouchable: `docs/delix/**` (including `docs/delix/delix.json`), `tests/**`, `CHANGELOG.md`, `docs/spec/delix-board.md`, `plugins/delix-board/.claude-plugin/**`, all code under `plugins/delix-board/hooks/`.
- Do not fix README:4 ("four views"). It is out of scope.
- If a test looks wrong, **do not change it**: stop and explain with `NEEDS_CONTEXT` in the report.
- No new dependencies.

## Report contract
At the end, `.delix/report.md` (≤ 1–2K tokens): `DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED` · evidence (the outputs of all 8 verification commands) · PR number · assumptions · remaining work. Read only this card, README:47–61 and `hooks/views.tsx:719-758`.

## Review findings (filled by the lead)
- Round 1 (2026-12-19, `a0364dd`): deterministic gates green (Stop gate red 0, CI test pass 5m25s, diff = lead prototype 3/2); qa ACCEPT, 0 findings (note only: the Özet row leaves out the `rapor yok` fallback; no fix). Tier 1: no security review. Cost 1.08 USD, 27 turns, 912 s.
