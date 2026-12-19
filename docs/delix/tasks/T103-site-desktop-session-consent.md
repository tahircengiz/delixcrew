# T103 — Site tier matrix says when the lead opens the Desktop session itself (I088)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T103 | S | 2 | docs | 62 | open |

**Goal (1 sentence):** the Tier 1 and Tier 2 cells of the "Implementer session" row on both index pages say that in Claude Desktop the lead opens the card's app session itself only when the user asks in chat, and otherwise leaves a card the user starts with one click. · **Spec:** no spec; intake I088 (`docs/delix/intake.json`, accept, maintainer 2026-12-19; follows up the T102.R1 P2).

## Files (base `cb5cf78` for `site/`)
Exactly one line changes in each file. Every other line stays byte for byte.
- Modify: `site/index.html` (line 338 only)
- Modify: `site/tr/index.html` (line 338 only)
- Test: none (the existing `tests/site_tests.sh` stays unchanged)

## Interfaces
- Consumed (the source for the claim, read only): `skills/dispatch/SKILL.md` §4 lines 75–78 (`initiation: user_asked` only when the user asked in this chat to open the sessions, otherwise `own_initiative`: a card the user starts with one click).
- Produced: none.

## Global Constraints (verbatim)
- CLAUDE.md (Site): "Every claim on the site comes from a repo file; each section names its sources in its `Source:` / `Kaynak:` line." "The English and Turkish pages carry the same content."
- I088 done-when: the EN and TR Tier 1 and Tier 2 Desktop sentences state the in-chat condition and say the same thing in both languages. Only the Desktop sentence changes. The terminal / IDE part and the Tier 3 cell stay byte for byte.
- Line 353 (the Source / Kaynak line) in both files already names `skills/dispatch/SKILL.md §2, §4`, so it **does not change**.

## Edits (base `cb5cf78`)
**`site/index.html` line 338.** The current text, verbatim (8 leading spaces):
```html
        <tr><th>Implementer session</th><td>Claude Desktop: the lead opens the card's app session in its own worktree, or leaves a card the user starts with one click. Terminal or IDE extension: headless <code>claude -p</code>, started by the lead with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Claude Desktop: the lead opens the card's app session in its own worktree, or leaves a card the user starts with one click. Terminal or IDE extension: headless <code>claude -p</code>, started by the lead with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Interactive; the user opens the session and watches the work</td></tr>
```
Replace the whole line with this (the Tier 1 and Tier 2 cells are identical):
```html
        <tr><th>Implementer session</th><td>Claude Desktop: when the user asks in chat, the lead opens the card's app session in its own worktree; otherwise it leaves a card the user starts with one click. Terminal or IDE extension: headless <code>claude -p</code>, started by the lead with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Claude Desktop: when the user asks in chat, the lead opens the card's app session in its own worktree; otherwise it leaves a card the user starts with one click. Terminal or IDE extension: headless <code>claude -p</code>, started by the lead with <code>scripts/run_card.py</code> after the user's yes in chat</td><td>Interactive; the user opens the session and watches the work</td></tr>
```
**`site/tr/index.html` line 338.** The current text, verbatim:
```html
        <tr><th>Uygulayıcı oturumu</th><td>Claude Desktop: lead kartın uygulama oturumunu kendi worktree'siyle açar ya da kullanıcının tek tıkla başlattığı bir kart bırakır. Terminal ve IDE eklentisi: headless <code>claude -p</code>; lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Claude Desktop: lead kartın uygulama oturumunu kendi worktree'siyle açar ya da kullanıcının tek tıkla başlattığı bir kart bırakır. Terminal ve IDE eklentisi: headless <code>claude -p</code>; lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Etkileşimli; oturumu kullanıcı açar, iş gözünün önünde yürür</td></tr>
```
Replace with:
```html
        <tr><th>Uygulayıcı oturumu</th><td>Claude Desktop: kullanıcı sohbette isterse lead kartın uygulama oturumunu kendi worktree'siyle açar; istemezse kullanıcının tek tıkla başlattığı bir kart bırakır. Terminal ve IDE eklentisi: headless <code>claude -p</code>; lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Claude Desktop: kullanıcı sohbette isterse lead kartın uygulama oturumunu kendi worktree'siyle açar; istemezse kullanıcının tek tıkla başlattığı bir kart bırakır. Terminal ve IDE eklentisi: headless <code>claude -p</code>; lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td><td>Etkileşimli; oturumu kullanıcı açar, iş gözünün önünde yürür</td></tr>
```
Apostrophes are the ASCII `'`, as in the current lines. Do not add any invisible or non-breaking character.

## Steps
1. **Baseline.** If any of these gives a different result, stop with `NEEDS_CONTEXT`:
   - `git diff --quiet cb5cf78 -- site/` → exit 0
   - `grep -oF 'Claude Desktop: the lead opens the card' site/index.html | wc -l` → `2`
   - `grep -oF 'Claude Desktop: lead kartın uygulama' site/tr/index.html | wc -l` → `2`
   - `bash tests/site_tests.sh` → exit 0
2. **Red check.** `grep -oF 'when the user asks in chat, the lead opens' site/index.html | wc -l` → `0`.
3. **Implement** the two Edits (only line 338 in each file).
4. **Green.** Run the Verification commands below.
5. **Evidence** goes in `.delix/evidence/verification.txt`: each command with its output.
6. **Commit and PR:**
   - `git add site/index.html site/tr/index.html`
   - `git commit -m "T103: tier matrix says when the lead opens the Desktop session itself (I088)"`
   - `git push origin <branch>`, using the branch from `git branch --show-current`
   - write `.delix/pr-body.md` with a `## How I tested` section
   - `gh pr create --title "T103: tier matrix says when the lead opens the Desktop session itself (I088)" --body-file .delix/pr-body.md`

## Verification command → expected output
- `bash tests/site_tests.sh` → exit 0, no line starting with `✘`.
- `grep -oF 'when the user asks in chat, the lead opens' site/index.html | wc -l` → `2`.
- `grep -oF 'Claude Desktop: the lead opens the card' site/index.html | wc -l` → `0`.
- `grep -oF 'kullanıcı sohbette isterse lead kartın' site/tr/index.html | wc -l` → `2`.
- `grep -oF 'Claude Desktop: lead kartın uygulama' site/tr/index.html | wc -l` → `0`.
- `grep -cF 'Interactive; the user opens the session and watches the work</td></tr>' site/index.html` → `1`.
- `grep -cF 'Etkileşimli; oturumu kullanıcı açar, iş gözünün önünde yürür</td></tr>' site/tr/index.html` → `1`.
- `git diff -U0 cb5cf78 -- site/ | grep '^@@'` → two lines, each `@@ -338 +338 @@`.
- `git diff --name-only HEAD` (before the commit) → exactly `site/index.html` and `site/tr/index.html`.

## Review Focus
- EN and TR give the same condition. The lead opens the Desktop session itself only when the user asks in chat. Otherwise it leaves a card the user starts with one click. This traces to `skills/dispatch/SKILL.md:76-78`, which the unchanged Source line already names (§4).
- In each cell only the Desktop sentence differs from `cb5cf78`. The terminal / IDE sentence, the Tier 3 cell, the other rows and line 353 are byte for byte the same.

## Don'ts
- Untouchable: `site/usage.html`, `site/tr/usage.html`, `site/assets/**`, `.claude-plugin/plugin.json` (no version bump), `tests/**`, `README*`, `CHANGELOG.md`, `scripts/**`, `hooks/**`, `skills/**`, `.github/**`, `docs/**`.
- No script, event handler, form, asset or third-party change. Do not touch the Umami tag.
- Do not edit any other row or table, or the Source / Kaynak lines.
- If a test looks wrong, do not change it: stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (at most 1K tokens): the status token (`DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`), the Verification outputs, the evidence path, the `**PR:**` line and branch, assumptions, hook denials. Do not write STATE.json.

## Review findings (filled by the lead)
- Round 1 (ac8e4e4): deterministic gates green (CI check + test pass, site_tests exit 0 from the branch SHA, line 338 of both files equals the card text, all other lines unchanged since cb5cf78). qa ACCEPT (0 P0/P1), security CLEAN.
  - Note (qa and security "unsure"): the cell leaves out that a lead started by another session always leaves a card (`skills/dispatch/SKILL.md:77`). Left out on purpose; the maintainer approved the wording with that omission in chat (2026-12-19). No intake item.
