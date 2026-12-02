# T089 — /delixcrew:lead skill, README and site

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T089 | M | 2 | docs | 51 | open |

**Goal (1 sentence):** The new `/delixcrew:lead [takeover [--force]]` skill shows the registered lead or takes it over
and pins the new lead, and README (Flow, Files, Known limits) and the four site pages describe it (K584, CLAUDE.md site
rule).
**Spec:** `docs/delix/specs/I-single-lead.md` REQ-2, REQ-6 (scenario "Devirde sabitleme"), §7 DoD (docs); K573, K575,
K584, K589.

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `skills/lead/SKILL.md`
- Modify: `README.md`
- Modify: `README.tr.md`
- Modify: `site/usage.html`
- Modify: `site/tr/usage.html`
- Modify: `site/index.html`
- Modify: `site/tr/index.html`
- Create: `tests/lead_skill_tests.sh`

## Interfaces
- **Consumed:** the T085 CLI (`show`; `takeover` with exit codes 0, 2, 4, 5 and its stdout lines `ok`,
  `previous lead: ...`, `finish notes of ...`); `get_session` and `set_pinned`.

## Edit anchors (base main `d2fd5b5`, full SHA `d2fd5b5292389e3514aafd68ec1c54f801fac665`)
- README.md:76 and README.tr.md:76: the `/delixcrew:status` Flow row (the new row goes after it).
- README.md:94 and README.tr.md:94: the Files line that names `docs/delix/STATE.json` (its parenthesis changes).
- README.md:408 is ``note is appended to `.delix/warnings.log`.``; README.tr.md:410 ends
  ``yoksa `.delix/warnings.log`'a not düşer.`` (the Known limits paragraph goes after each, with a blank line before).
- site/usage.html:98 and site/tr/usage.html:98: the Gate 2 `<li class="gate">` item.
- site/usage.html:124 and site/tr/usage.html:124: the `/delixcrew:status` table row (the new row goes after it).
- site/usage.html:131 and site/tr/usage.html:131: the commands section's `Source:` / `Kaynak:` line.
- site/usage.html:227 and site/tr/usage.html:227: the Agent Teams `<li>` (the new item goes after it).
- site/usage.html:244 and site/tr/usage.html:244: the Known limits section's `Source:` / `Kaynak:` line.
- site/index.html:73 and site/tr/index.html:73: the paragraph that starts "The lead stays in the main checkout" /
  "Ekip lideri ana checkout'ta durur".
- site/index.html:194 and site/tr/index.html:194: that section's `Source:` / `Kaynak:` line.

## Text
**L1** `skills/lead/SKILL.md`:
```
---
name: lead
description: Shows or moves the project's registered lead session (Claude Desktop, Code tab). Without an argument it shows the lead that docs/delix/STATE.json records; `takeover` makes this session the lead when no card session is open; `takeover --force` only after the user names the open cards in chat and says yes. Use when the user says "who is the lead", "take over the lead", or "/delixcrew:lead".
argument-hint: [takeover [--force]]
---

You are the `delix` lead; this step reads or moves the lead record and writes no code. Argument: $ARGUMENTS. The record
is `lead` in the main checkout's `docs/delix/STATE.json`; only `scripts/lead.py` writes it here (Spec I REQ-1, REQ-2).

## Show (no argument)
Run `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lead.py" show`. Exit 0 with `none`: no lead is registered; the next
`/delixcrew:dispatch`, `/delixcrew:review` or `/delixcrew:close` in Claude Desktop registers its session. Exit 0 with a
JSON line: give its title, session id and `since`. Any other exit: show the script's stderr line as it is.

## takeover
1. Without the `get_session` tool (terminal): write `Lead check: skipped (terminal)` and stop.
2. Call `get_session` with `self`, then run
   `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lead.py" takeover --session <id> --title '<title>'`
   (the title in single quotes; write each `'` in it as `'\''`).
3. Exit 0: call `set_pinned("self", true)` (REQ-6). Stdout `ok`: this session already is the lead. Otherwise tell the
   user, from the `previous lead:` line, to unpin the old lead session and archive it themselves. The new `lead` goes
   into the next STATE record commit.
4. Exit 4: show the stderr line. A forced takeover is only for a lost lead (deleted, cannot be reopened): ask the user
   to name every open card in chat and say yes. Only after that yes run the same command with
   `--force --confirm <the cards the user named, comma-separated>`. Never run `--force` on your own. Exit 0: as step 3,
   and tell the user that those cards' finish notes go to the old lead, so you follow them with `/delixcrew:status`.
   Exit 4 again: show the stderr line and stop.
5. Exit 2 or 5: show the stderr line as it is and stop.

Reply in the user's language; keep status values and the script's lines as written.
```

**README.md**
- Flow row after line 76:
  `` | lead | `/delixcrew:lead [takeover [--force]]` | In the Claude Desktop Code tab one lead session per project runs in the main checkout; `docs/delix/STATE.json` records it under `lead` (`scripts/lead.py`). `/delixcrew:dispatch`, `/delixcrew:review` and `/delixcrew:close` first check that they run in that session and stop otherwise; the first of them registers the session and pins it. Without an argument the command shows the registered lead; `takeover` makes this session the lead when no card is `in_progress`, `in_review` or `fixing`; `--force` only after you name the open cards in chat and say yes. Card sessions tell the lead when they finish; after your merge at gate 2 the lead archives the card's session and, if you approved the waves, opens the next card. The lead never archives itself: when the project is finished, unpin it and archive it yourself. | ``
- Line 94: the parenthesis becomes
  `` (cards with their `agents` ledger, `merged` record, `session_id` and `archived_at` + `verifications` records + the registered `lead`) ``.
- Known limits paragraph after line 408:
  ``The single lead (`/delixcrew:lead`) is skill text and a script, not a hook (K571): a session that does not run the skills is not stopped, and the check runs only in Claude Desktop (Code tab). In a terminal (`claude -p`, `claude -w`) the flow is as before: the skills write `Lead check: skipped (terminal)`, and nothing is archived or pinned (K575). That a pinned session is kept out of the app's automatic archiving comes from the app's documentation and was not measured (K574).``

**README.tr.md** (same places)
- Flow row after line 76:
  `` | lead | `/delixcrew:lead [takeover [--force]]` | Claude Desktop'un Code sekmesinde projede ana checkout'ta çalışan tek bir lead oturumu olur; `docs/delix/STATE.json` onu `lead` altında kaydeder (`scripts/lead.py`). `/delixcrew:dispatch`, `/delixcrew:review` ve `/delixcrew:close` önce o oturumda çalıştıklarını denetler, değilse durur; ilki oturumu kaydeder ve sabitler. Argümansız komut kayıtlı lead'i gösterir; `takeover` hiçbir kart `in_progress`, `in_review` ya da `fixing` değilken bu oturumu lead yapar; `--force` yalnız açık kartları sohbette adıyla sayıp evet dedikten sonra. Kart oturumları bitince lead'e haber verir; kapı 2'deki merge'inden sonra lead kartın oturumunu arşivler ve dalgaları onayladıysan sıradaki kartı açar. Lead kendini arşivlemez: proje bitince sabitlemeyi kaldırıp sen arşivle. | ``
- Line 94: `` (`agents` kaydı, `merged` kaydı, `session_id` ve `archived_at` ile kartlar + `verifications` kayıtları + kayıtlı `lead`) ``
- Known limits paragraph after line 410:
  ``Tek lead (`/delixcrew:lead`) skill metni ve bir betiktir, hook değildir (K571): skill'leri çalıştırmayan bir oturum durdurulmaz ve kontrol yalnız Claude Desktop'ta (Code sekmesi) çalışır. Terminalde (`claude -p`, `claude -w`) akış eskisi gibidir: skill'ler `Lead check: skipped (terminal)` yazar, hiçbir şey arşivlenmez ve sabitlenmez (K575). Sabitlenmiş oturumun uygulamanın otomatik arşivinden muaf olduğu uygulama belgesinden gelir, ölçülmedi (K574).``

**site/usage.html** (TR twin in `site/tr/usage.html`)
- Line 98: after `The card becomes <code>accepted</code> and the next wave opens.` add
  ` In Claude Desktop the lead then archives the card's session, which the gate 2 screen names.`
  TR: after `Kart <code>accepted</code> olur ve sıradaki wave açılır.` add
  ` Claude Desktop'ta ekip lideri ardından kartın oturumunu arşivler; kapı 2 ekranı onu adıyla anar.`
- New row after line 124:
  `<tr><th><code>/delixcrew:lead</code></th><td>In Claude Desktop, when the lead moves</td><td>Shows the project's registered lead session. <code>takeover</code> makes this session the lead when no card session is open; <code>--force</code> only after you name the open cards in chat and say yes. Dispatch, review and close run only in the registered lead session, in the main checkout.</td></tr>`
  TR: `<tr><th><code>/delixcrew:lead</code></th><td>Claude Desktop'ta, lead değişince</td><td>Projenin kayıtlı lead oturumunu gösterir. <code>takeover</code> açık kart oturumu yokken bu oturumu lead yapar; <code>--force</code> yalnız açık kartları sohbette adıyla sayıp evet dedikten sonra. Dispatch, review ve close yalnız kayıtlı lead oturumunda, ana checkout'ta çalışır.</td></tr>`
- Line 131 (Source): append ` · skills/lead/SKILL.md · scripts/lead.py`.
- New item after line 227:
  `<li>The single lead is skill text and a script (<code>scripts/lead.py</code>), not a hook; it works only in Claude Desktop (Code tab). In a terminal (<code>claude -p</code>, <code>claude -w</code>) the flow is as before: the skills write <code>Lead check: skipped (terminal)</code>, and nothing is archived or pinned. That a pinned lead is kept out of automatic archiving comes from the app's documentation and was not measured.</li>`
  TR: `<li>Tek lead skill metni ve bir betiktir (<code>scripts/lead.py</code>), hook değildir; yalnız Claude Desktop'ta (Code sekmesi) çalışır. Terminalde (<code>claude -p</code>, <code>claude -w</code>) akış eskisi gibidir: skill'ler <code>Lead check: skipped (terminal)</code> yazar, hiçbir şey arşivlenmez ve sabitlenmez. Sabitlenmiş lead'in otomatik arşivden muaf olduğu uygulama belgesinden gelir, ölçülmedi.</li>`
- Line 244 (Source): append ` · skills/lead/SKILL.md`.

**site/index.html** (TR twin in `site/tr/index.html`)
- Line 73: before `</p>` add
  ` In Claude Desktop, <code>docs/delix/STATE.json</code> records one lead session per project; <code>/delixcrew:lead takeover</code> moves it.`
  TR: ` Claude Desktop'ta <code>docs/delix/STATE.json</code> projede tek bir lead oturumu kaydeder; <code>/delixcrew:lead takeover</code> onu başka oturuma taşır.`
- Line 194 (Source): append ` · skills/lead/SKILL.md`.

## Global Constraints
- CLAUDE.md site rule: the EN and TR pages say the same thing, and every claim has a source. No version,
  `data-version` or CHANGELOG change (spec §2: release card).
- README prose wraps at ≤ 120; table rows and site lines are exempt.
- Tests write non-ASCII as `\uXXXX` (`ı` = `ı`, `ğ` = `ğ`, `ü` = `ü`, `ç` = `ç`, `ş` = `ş`).

## Steps
1. Write `tests/lead_skill_tests.sh` with the `has()` harness of T088. Cases:
   - skills/lead/SKILL.md: `name: lead`; `scripts/lead.py" show`;
     `scripts/lead.py" takeover --session <id> --title '<title>'`; `set_pinned("self", true)`; `--force --confirm`;
     ``Never run `--force` on your own``; `Lead check: skipped (terminal)`.
   - both READMEs: `/delixcrew:lead [takeover [--force]]`; `Lead check: skipped (terminal)`.
   - both usage pages: `<code>/delixcrew:lead</code>`.
   - both index pages: `/delixcrew:lead takeover`.
   - **Red.**
2. Write L1 with the Write tool; make the README and site edits with the Edit tool.
3. **Green**; `bash tests/site_tests.sh` and the full suite on both Pythons.
4. Evidence file; commit `T089: /delixcrew:lead skill'i, README ve site (Spec I REQ-2, REQ-6, K584)`; push and open the
   PR.

## Verification command → expected output
- `bash tests/lead_skill_tests.sh` → `ALL PASSED`; `bash tests/site_tests.sh` → `ALL PASSED`; the full suite → exit 0.
- `claude plugin validate .` → exit 0; `git diff --name-only origin/main...HEAD` → the 8 Files.

## Review Focus
- `--force` runs only after the user names the open cards (K589). The skill never archives a session.
- The EN/TR twins match; each new claim has a matching source (README, skill, script).

## Don'ts
- Untouchable: every other skill, `agents/**`, `scripts/**`, `.claude-plugin/**` (protected; skills are discovered from
  `skills/`), `CHANGELOG.md`, `docs/delix/**`, every existing test file. No `data-version` change.

## Report contract
As T085 (`docs/delix/tasks/T085-lead-script.md`), without the K592 line.

## Review findings (filled by the lead)
- Round 1 (`6d556c58edcb85869461f4d2b848f2332a960c98`, 2026-12-02): PR #116. Deterministic gates: Stop gate
  `[exit 0]` (25 files, `claude plugin validate .`); the lead's run from the commit gives `lead_skill_tests` and
  `site_tests` passing on 3.9.6 and 3.13; the diff is the 8 Files; CI `test` and `check` pass. qa ACCEPT (0 P0,
  0 P1). security CLEAN, no finding; its notes (title quoting by the model, consent wording, raw title in
  `show`) go to the maintainer with the gate 2 screen.
