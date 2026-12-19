# T102 — Site tier matrix names both implementer session environments (I079)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T102 | S | 2 | docs | 61 | open |

**Goal (1 sentence):** the Tier 1 and Tier 2 cells of the "Implementer session" row in the tier matrix on both index pages describe two separate cases: in Claude Desktop the lead opens the card's app session in its own worktree, and in a terminal or IDE extension the session is headless `claude -p`, which the lead starts with `scripts/run_card.py` after the user's yes in chat. · **Spec:** no spec; intake I079 (`docs/delix/intake.json`, accept, maintainer 2026-12-19).

## Files (base `9e952c2`)
Exactly one line changes in each file. Every other line stays byte for byte.
- Modify: `site/index.html` (line 338 only)
- Modify: `site/tr/index.html` (line 338 only)
- Test: none (existing `tests/site_tests.sh`, unchanged)

## Interfaces
- Consumed (sources for the claim, read only): `skills/dispatch/SKILL.md` §4 lines 75–80 (Desktop: `start_session`, `use_worktree: true`, `user_asked` or a card the user starts with one click) and line 92 onward (terminal / IDE: Tier 1–2 started after the user's yes, `run_card.py`). Also `README.md` lines 445–449.
- Produced: none.

## Global Constraints (verbatim)
- CLAUDE.md (Site): "Every claim on the site comes from a repo file; each section names its sources in its `Source:` / `Kaynak:` line." "The English and Turkish pages carry the same content."
- I079 done-when: in both tables the Tier 1 and Tier 2 cells name the two environments separately. The Tier 3 cell stays as is.
- The `#tiers` Source lines (line 353 in both files) already name `skills/dispatch/SKILL.md §2, §4` and `scripts/run_card.py`. §4 holds both cases, so the Source lines **do not change**.

## Edits (base `9e952c2`)
**`site/index.html` line 338.** The current text, verbatim (8 leading spaces):
```html
        <tr><th>Implementer session</th><td>Headless <code>claude -p</code>; in a terminal or an IDE extension the lead starts it with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Headless <code>claude -p</code>; in a terminal or an IDE extension the lead starts it with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Interactive; the user opens the session and watches the work</td></tr>
```
Replace the whole line with this (the Tier 1 and Tier 2 cells are identical):
```html
        <tr><th>Implementer session</th><td>Claude Desktop: the lead opens the card's app session in its own worktree, or leaves a card the user starts with one click. Terminal or IDE extension: headless <code>claude -p</code>, started by the lead with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Claude Desktop: the lead opens the card's app session in its own worktree, or leaves a card the user starts with one click. Terminal or IDE extension: headless <code>claude -p</code>, started by the lead with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Interactive; the user opens the session and watches the work</td></tr>
```
**`site/tr/index.html` line 338.** The current text, verbatim:
```html
        <tr><th>Uygulayıcı oturumu</th><td>Headless <code>claude -p</code>; terminalde ve IDE eklentisinde lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Headless <code>claude -p</code>; terminalde ve IDE eklentisinde lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Etkileşimli; oturumu kullanıcı açar, iş gözünün önünde yürür</td></tr>
```
Replace with:
```html
        <tr><th>Uygulayıcı oturumu</th><td>Claude Desktop: lead kartın uygulama oturumunu kendi worktree'siyle açar ya da kullanıcının tek tıkla başlattığı bir kart bırakır. Terminal ve IDE eklentisi: headless <code>claude -p</code>; lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Claude Desktop: lead kartın uygulama oturumunu kendi worktree'siyle açar ya da kullanıcının tek tıkla başlattığı bir kart bırakır. Terminal ve IDE eklentisi: headless <code>claude -p</code>; lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Etkileşimli; oturumu kullanıcı açar, iş gözünün önünde yürür</td></tr>
```
Apostrophes are the ASCII `'`, as in the current lines. Add no invisible or non-breaking character.

## Steps
1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `git diff --quiet 9e952c2 -- site/` → exit 0
   - `sed -n 338p site/index.html | grep -cF '<th>Implementer session</th><td>Headless'` → `1`
   - `sed -n 338p site/tr/index.html | grep -cF '<th>Uygulayıcı oturumu</th><td>Headless'` → `1`
   - `bash tests/site_tests.sh` → exit 0
2. **Red check.** `grep -oF 'Claude Desktop: the lead opens' site/index.html | wc -l` → `0`.
3. **Implement** the two Edits (only line 338 in each file).
4. **Green.** Run the Verification commands below.
5. **Evidence** in `.delix/evidence/verification.txt`: each command with its output.
6. **Commit and PR:**
   - `git add site/index.html site/tr/index.html`
   - `git commit -m "T102: tier matrix names the Desktop and terminal implementer sessions (I079)"`
   - `git push origin <branch>`, with the branch from `git branch --show-current`
   - write `.delix/pr-body.md` with `## How I tested`
   - `gh pr create --title "T102: tier matrix names the Desktop and terminal implementer sessions (I079)" --body-file .delix/pr-body.md`

## Verification command → expected output
- `bash tests/site_tests.sh` → exit 0, no line starting with `✘`.
- `grep -oF 'Claude Desktop: the lead opens the card' site/index.html | wc -l` → `2`.
- `grep -oF 'Claude Desktop: lead kartın uygulama oturumunu' site/tr/index.html | wc -l` → `2`.
- `grep -cF 'Interactive; the user opens the session and watches the work</td></tr>' site/index.html` → `1`.
- `grep -cF 'Etkileşimli; oturumu kullanıcı açar, iş gözünün önünde yürür</td></tr>' site/tr/index.html` → `1`.
- `git diff -U0 9e952c2 -- site/ | grep '^@@'` → two lines, each `@@ -338 +338 @@`.
- `git diff --name-only HEAD` (before the commit) → exactly `site/index.html` and `site/tr/index.html`.

## Review Focus
- EN and TR say the same thing: two environments, Desktop first. Desktop: an app session in its own worktree, opened by the lead or started by the user with one click. Terminal / IDE: headless `claude -p` via `scripts/run_card.py` after the user's yes in chat.
- Each claim traces to `skills/dispatch/SKILL.md` §4 (lines 75–80, 92–99), which the unchanged Source line already names.
- The Tier 3 cell, the other rows and line 353 are byte for byte the same.

## Don'ts
- Untouchable: `site/usage.html`, `site/tr/usage.html` (usage.html:95 already limits headless to terminal / IDE), `site/assets/**`, `.claude-plugin/plugin.json` (no version bump), `tests/**`, `README*`, `CHANGELOG.md`, `scripts/**`, `hooks/**`, `skills/**`, `.github/**`, `docs/**`.
- No script, event handler, form, asset or third-party change. Do not touch the Umami tag.
- Do not edit any other row or table, or the Source / Kaynak lines.
- If a test looks wrong, do not change it: stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (at most 1K tokens): the status token (`DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`), the Verification outputs, the evidence path, the `**PR:**` line and branch, assumptions, hook denials. Do not write STATE.json.

## Review findings (filled by the lead)
- Round 1 (116eec9): deterministic gates green (CI check + test pass, site_tests exit 0, line 338 of both files equals the card text, all other lines unchanged). qa ACCEPT (0 P0/P1), security CLEAN.
  - [P2] security "unsure", confirmed by the lead: the Desktop clause does not say that the lead opens the session itself only when the user asked in chat (`skills/dispatch/SKILL.md:76`); otherwise it leaves a one-click card. Not a fix item (P2); the maintainer decides at gate 2.
