# T079: README, README.tr and both usage pages name the `gate_open` case of intake consent (I049)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T079 | S | 2 | docs | 46 | open |

**Tier:** 2 (precedent T070, K458). `site/` is published to GitHub Pages by `.github/workflows/site.yml` on every push
to main (`CLAUDE.md:5-6`). None of the four files is in `protected_paths` or matches `test_paths`
(`docs/delix/delix.json:7-24`). Review: qa + security.

**Goal (1 sentence):** With no code, test, version or CHANGELOG change, the intake consent list in README, README.tr
and both usage pages also names a decision on a `gate_open` item, as `scripts/intake.py:269` and `CHANGELOG.md:31`
already do.

**Source:** intake I049 (ref F.close.3), accepted by the maintainer in chat. K610, K611, K612. Code:
`scripts/intake.py:269`. Already correct: `CHANGELOG.md:30-32`, `skills/intake/SKILL.md:3`.

**Docs/site:** this card adds no command, hook rule, role, gate or project file, so no other section changes
(`CLAUDE.md:9-12`).

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `README.md` (A1, line 78, Flow table, `intake` row)
- Modify: `README.tr.md` (A2, line 78, Akış table, `intake` row)
- Modify: `site/usage.html` (A3, line 127, commands table, `/delixcrew:intake` row)
- Modify: `site/tr/usage.html` (A4, line 127, commands table, `/delixcrew:intake` row)
- Test: none new. `tests/site_tests.sh` already checks the pages (twins, version marks, active content, links).

## Interfaces
- **Consumed** (text only, base main `d2fd5b5`):
  - `scripts/intake.py:269`: the consent rule
    (`d in ("accept", "wontfix") or it["evidence"]["gate_open"] or it["basis"] == "maintainer"`)
  - `scripts/intake.py:243-252` (`table`), `:266-268` (a `basis: table` decision must equal the table)
  - `skills/intake/SKILL.md:3` (no consent only for a table `duplicate`, `defer` or `needs-info` on an item that is
    not `gate_open`), `:35` (E1 `gate_open`), `:54-55` (table decisions without consent), `:63-68` (consent, `basis`)
  - `CHANGELOG.md:30-32`
  - `site/usage.html:131`, `site/tr/usage.html:131` (Source / Kaynak lines)
- **Produced:** none.

## Lead decisions
- **D1 · Why the case matters:**
  - For a `gate_open` item the table gives `duplicate` (with `covered_by` set), `needs-info` (not reproduced on main)
    or `accept` (`intake.py:247-252`).
  - The skill otherwise writes a table `duplicate` or `needs-info` without consent (`SKILL.md:54-55`), so the four
    places imply that such a decision needs no consent here.
  - `intake.py:269` requires consent for it.
- **D2 · Order and grammar:**
  - The order is that of `CHANGELOG.md:31-32`: accept, wontfix, a decision on a `gate_open` item, a decision other
    than the table's.
  - Each line keeps its own "or … is written" / "ya da … yazılır" grammar. Only the third item and its gloss are
    inserted; nothing else in the line changes.
- **D3 · Gloss** (`SKILL.md:35`, K612, 12 words in each language):
  - EN: `(a delix write, push, publish or secret constraint is open on main)`.
  - TR: `(main dalında bir delix yazma, push, yayın ya da sır kısıtı açıktır)`.
  - TR terms already in use: "kısıt" (`README.tr.md:406`, `site/tr/usage.html:226`), "sır" (`README.tr.md:23, 410`)
    and "yayın" (`README.tr.md:77`). `push` stays English. "main dalında" has no apostrophe, so every `grep` below
    runs in single quotes.
  - The TR noun phrase "bir `gate_open` öğesi" follows "bir intake öğesinde" (`README.tr.md:246`). It starts with
    "bir" so that `gate_open` cannot be read as a third decision value.
- **D4 · Find texts avoid the apostrophe of "table's",** so every `grep` below runs in single quotes and the
  backticks stay literal.
- **D5 · Source lines: no change.**
  - `site/usage.html:131` and `site/tr/usage.html:131` already name `skills/intake/SKILL.md · scripts/intake.py`,
    the two sources of the new text.
  - README has no Source line.
- **D6 · Numbering and scope:**
  - K610: T079, wave 46, K610–K619.
  - K611: CHANGELOG is not in this card (`CHANGELOG.md:31` already says this).
- **D7 · No version change:** no `data-version`, footer date or `plugin.json` edit.
- **D8 · Bash-hook-safe commands:**
  - `git commit` runs in a call of its own.
  - `git push -u origin HEAD` runs alone on its line (`scripts/bash_gate.py:804-812, 828-834`).
  - No command starts with `cd`.

## Edit anchors (base main `d2fd5b5`)
- Line numbers are from the base; edit by content. Each Find text occurs exactly once in its file (checked on base).
- If a Find text does not match exactly once, stop with `NEEDS_CONTEXT`.
- "Replace in the line": replace only the Find text and keep the rest of the line byte for byte. No Find or Replace
  text begins or ends with a blank. Add no line break.

**A1 · `README.md` line 78 · replace in the line.**

Find:
```text
an `accept`, a `wontfix` or a decision other than
```
Replace:
```text
an `accept`, a `wontfix`, a decision on a `gate_open` item (a delix write, push, publish or secret constraint is open on main) or a decision other than
```

**A2 · `README.tr.md` line 78 · replace in the line.**

Find:
```text
`accept`, `wontfix` ya da tablodan farklı bir karar
```
Replace:
```text
`accept`, `wontfix`, bir `gate_open` öğesi için verilen karar (main dalında bir delix yazma, push, yayın ya da sır kısıtı açıktır) ya da tablodan farklı bir karar
```

**A3 · `site/usage.html` line 127 · replace in the line.**

Find:
```text
an <code>accept</code>, a <code>wontfix</code> or a decision other than
```
Replace:
```text
an <code>accept</code>, a <code>wontfix</code>, a decision on a <code>gate_open</code> item (a delix write, push, publish or secret constraint is open on main) or a decision other than
```

**A4 · `site/tr/usage.html` line 127 · replace in the line.**

Find:
```text
<code>accept</code>, <code>wontfix</code> ya da tablodan farklı bir karar
```
Replace:
```text
<code>accept</code>, <code>wontfix</code>, bir <code>gate_open</code> öğesi için verilen karar (main dalında bir delix yazma, push, yayın ya da sır kısıtı açıktır) ya da tablodan farklı bir karar
```

## Claim → source
| # | Claim (anchors) | Source |
|---|---|---|
| 1 | An `accept` or a `wontfix` is written only after consent (unchanged) | `scripts/intake.py:269` |
| 2 | A decision on a `gate_open` item is written only after consent, whatever the decision (new, A1–A4) | `scripts/intake.py:269`; `skills/intake/SKILL.md:3`; `CHANGELOG.md:31` |
| 3 | A decision other than the table's is written only after consent (unchanged) | `scripts/intake.py:266-269` (`basis == "maintainer"`); `skills/intake/SKILL.md:67` |
| 4 | Gloss: `gate_open` means a delix write, push, publish or secret constraint is open on main | `skills/intake/SKILL.md:35` |
| 5 | Order of the four cases | `CHANGELOG.md:31-32` |

## Global Constraints
- The new text claims only what `scripts/intake.py:269` and `skills/intake/SKILL.md:35` say on `d2fd5b5`.
- CLAUDE.md site rules apply:
  - the TR and EN twins carry the same content;
  - no script, event handler or form;
  - every claim's file is named in its section's `Source:` / `Kaynak:` line (already true, D5);
  - `<`, `>` and `&` are escaped outside tags.
- Each README Flow row and each `<tr>` stays one line (`wc -l` unchanged). Table rows are exempt from the
  120-character line limit.
- README.tr uses "siz" and the TR site uses "sen". The new text has no personal verb form.
- No raw invisible character and no trailing blank. Turkish letters appear only in the TR files. Add no new `…` and
  no curly quotes.

## Steps
1. **Baseline.** Run these and compare:
   ```bash
   git diff --stat d2fd5b5 HEAD -- README.md README.tr.md site/usage.html site/tr/usage.html
   ```
   → no output. If it gives any, stop with `NEEDS_CONTEXT`.
   ```bash
   bash tests/site_tests.sh
   ```
   → 23 lines with `✔`, no `✘`, exit 0.

   Each of these four (the Find texts) gives `1`:
   ```bash
   grep -cF 'an `accept`, a `wontfix` or a decision other than' README.md
   grep -cF '`accept`, `wontfix` ya da tablodan farklı bir karar' README.tr.md
   grep -cF 'an <code>accept</code>, a <code>wontfix</code> or a decision other than' site/usage.html
   grep -cF '<code>accept</code>, <code>wontfix</code> ya da tablodan farklı bir karar' site/tr/usage.html
   ```
   ```bash
   grep -c gate_open README.md README.tr.md site/usage.html site/tr/usage.html
   ```
   → `0` for each file.
   ```bash
   wc -l README.md README.tr.md site/usage.html site/tr/usage.html
   ```
   → record the counts (on base: 504, 508, 255, 255).
2. Apply A1 to A4 with the Edit tool. Change nothing else.
3. Run the Verification commands. Write their output to `.delix/evidence/verification.txt`, one block per command:
   `$ <command>`, the output, `[exit <code>]`. A `grep -c` that prints `0` exits 1; that is expected.
4. **Screenshots:**
   - Open `site/usage.html` and `site/tr/usage.html` from the worktree in a browser (a file URL; start no server).
   - Save one screenshot of the `/delixcrew:intake` row of the commands table per page to `.delix/evidence/`.
   - If the session has no browser tool, write `no browser tool` in the report.
5. **Commit, push, PR.** Run each command in a call of its own:
   - `git add README.md README.tr.md site/usage.html site/tr/usage.html`
   - `git commit -m "T079: intake onayı gerektiren durumlara gate_open kararı eklendi (I049)"`
   - `git push -u origin HEAD`
   - Write `.delix/pr-body.md` with the Write tool. It holds `## How I tested` with the Verification commands and
     their output.
   - Then run
     `gh pr create --title "T079: intake onayı gerektiren durumlara gate_open kararı eklendi (I049)" --body-file .delix/pr-body.md`.

## Verification command → expected output
- Site test → exit 0, 23 lines with `✔`, no `✘`; the last line is
  `✔ analytics tag: all 4 pages use the same website id`:
  ```bash
  bash tests/site_tests.sh
  ```
- **New text:** each command gives `1`:
  ```bash
  grep -cF 'an `accept`, a `wontfix`, a decision on a `gate_open` item (a delix write, push, publish or secret constraint is open on main) or a decision other than' README.md
  grep -cF '`accept`, `wontfix`, bir `gate_open` öğesi için verilen karar (main dalında bir delix yazma, push, yayın ya da sır kısıtı açıktır) ya da tablodan farklı bir karar' README.tr.md
  grep -cF 'an <code>accept</code>, a <code>wontfix</code>, a decision on a <code>gate_open</code> item (a delix write, push, publish or secret constraint is open on main) or a decision other than' site/usage.html
  grep -cF '<code>accept</code>, <code>wontfix</code>, bir <code>gate_open</code> öğesi için verilen karar (main dalında bir delix yazma, push, yayın ya da sır kısıtı açıktır) ya da tablodan farklı bir karar' site/tr/usage.html
  ```
- **Old text:** the four Find commands of Step 1 each give `0`.
- `gate_open` → `1` for each file:
  ```bash
  grep -c gate_open README.md README.tr.md site/usage.html site/tr/usage.html
  ```
- Line counts → equal to the Step 1 counts:
  ```bash
  wc -l README.md README.tr.md site/usage.html site/tr/usage.html
  ```
- Diff shape → exactly four lines, each `1`, a tab, `1`, for `README.md`, `README.tr.md`, `site/tr/usage.html`,
  `site/usage.html`; then `4 files changed, 4 insertions(+), 4 deletions(-)`; then `0`:
  ```bash
  git diff --numstat origin/main...HEAD
  git diff --stat origin/main...HEAD
  git diff -U0 origin/main...HEAD -- site | grep -c data-version
  ```
- **Trailing blanks** → `0`:
  ```bash
  git diff -U0 origin/main...HEAD | grep -cE '^\+.*[[:blank:]]$'
  ```
- **Invisible characters** → no output:
  ```bash
  git diff -U0 origin/main...HEAD | python3 -c "import sys, unicodedata as u; [print(ascii(l)) for l in sys.stdin.buffer.read().decode('utf-8').splitlines() if l.startswith('+') and not l.startswith('+++') and any(u.category(c) in ('Cf', 'Zl', 'Zp') for c in l)]"
  ```
- **Lead's prototype:** `shasum -a 256 <file> | cut -c1-12` of each file after A1 to A4 → `README.md`
  `0cc15f133fc1`, `README.tr.md` `5984f925eaa1`, `site/usage.html` `847e0af1cef1`, `site/tr/usage.html`
  `8847f3fb43dd`. A different prefix means a byte differs from an anchor; find it before you push. (An independent
  applier parsed A1 to A4 from this card onto a copy of `d2fd5b5`: each Find matched once on its line, the eight
  `grep -cF` gave `0` ×4 and `1` ×4, `tests/site_tests.sh` 23 `✔` and exit 0, numstat `1 1` ×4, no trailing blank,
  no invisible character.)

## Review Focus
- **TR/EN equality:**
  - A1 and A2 say the same thing; so do A3 and A4.
  - The gloss means the same in both languages and matches `SKILL.md:35` (D3).
- **Claim:**
  - The four cases equal `intake.py:269`, in the order of `CHANGELOG.md:31-32`.
  - The `basis == "maintainer"` clause is covered by "a decision other than the table's" (`SKILL.md:67`).
- **HTML:**
  - `<code>gate_open</code>` is closed.
  - The site text holds no raw `<`, `>` or `&` outside tags. The parentheses and commas need no escape.
- **One line:** no line break inside the README table row or the `<tr>` (`wc -l` unchanged, numstat `1 1`).
- **Version:** no `data-version`, footer or `plugin.json` change.

## Don'ts
- Do not touch:
  - `docs/delix/**`, `tests/**`, `scripts/**`, `skills/**`, `templates/**`, `hooks/**`, `agents/**`, `.claude-plugin/**`;
  - `CHANGELOG.md`, `site/index.html`, `site/tr/index.html`, `site/assets/**`;
  - any `data-version` mark, any footer date.
- Do not reword text the anchors do not change. If a Find text does not match exactly once, stop with
  `NEEDS_CONTEXT`.
- If a test looks wrong, do not change it: stop, explain with `NEEDS_CONTEXT` in the report.
- In Bash:
  - do not start a command with `cd`;
  - run `git commit` in its own call;
  - run `git push -u origin HEAD` alone, with no other command on its line.

## Out of scope (each with the reason)
- **The `basis == "maintainer"` clause of `intake.py:269`:** README's "a decision other than the table's" already
  covers it (`SKILL.md:67`), and it is not part of I049.
- **CHANGELOG:** `CHANGELOG.md:31-32` already names the four cases (K611).
- **`skills/intake/SKILL.md`:** its description already says this (`:3`).
- **Index pages and Files sections:**
  - `site/index.html:185` names only the intake record, not the consent cases.
  - The README Files section (`README.md:96-98`) and the site project files item (`site/usage.html:149`) name the
    consent field, not its cases.

## Report contract
`.delix/report.md` (≤ 1–2K tokens) holds:
- the status token: `DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`;
- the Verification outputs (also in `.delix/evidence/verification.txt`);
- `python3 --version`;
- the screenshot paths, or `no browser tool`;
- the PR number in the `**PR:**` line, and the branch;
- assumptions;
- every hook denial of your own commands.

Do not write STATE.json. Read only this card.

## Review findings (filled by the lead)

### Round 1 (head `6a759faa58b0df691f884ed468484e9c13589ab0`): qa ACCEPT, security CLEAN
Deterministic gates: the four files at `6a759fa` (lead's `git archive`) are byte for byte the lead's prototype (same
sha256 prefixes); the eight Find/Replace greps give `0` ×4 and `1` ×4; `tests/site_tests.sh` 23 `✔`, exit 0; numstat
`1 1` ×4. CI `check` and `test` pass on `6a759fa`. The implementer's Stop gate record has `[exit 0]` for both
commands (the 23 test files and `claude plugin validate .`).

- No P0, P1 or P2; no security finding.
- Notes, no fix (not findings): qa and security read `.delix/test-result.txt` while the Stop gate was still running
  (0 bytes); the lead read it after the gate ended (both commands `[exit 0]`). Security's diff base was the card
  commit `e60dfb4`, which only adds lead records on top of `d2fd5b5`; the four files are the same at both.
