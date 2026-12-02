# T070: Docs for the finished-marker deny's `Cause:` sentences and the dispatch `file` and origin/HEAD steps (I002)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T070 | S | 2 | docs | 38 | open |

**Tier:** 2 (K458). The card touches five files, and the text describes behaviour that T069 added (#97, `05989b8`). None of the files is protected and none matches `test_paths` (`docs/delix/delix.json:7-24`). Review: qa + security.

**Goal (1 sentence):** With no version change, README, README.tr, both usage pages and CHANGELOG document these behaviours:
- the two `Cause:` sentences of the finished-marker deny;
- the `file` field that dispatch writes;
- the dispatch origin/HEAD check, with `default_branch` read from the main checkout;
- what to do when `default_branch` is missing.

**Source:** intake I002 (F033). T069 Review findings S1 (`docs/delix/tasks/T069-hooks-finished-marker-cause.md:470-478`). The two reviewer notes (`STATUS.md:974`). K455, K456, K457, K458, K459.

**Docs/site:** this card is the CLAUDE.md "hook rule … added" update for T069. T069's CHANGELOG item already exists (`CHANGELOG.md:46-52`) and this card does not repeat it (K457).

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `README.md` (A1 line 71, A2 line 180)
- Modify: `README.tr.md` (A3 line 71, A4 line 180)
- Modify: `site/usage.html` (A5 line 95, A6 line 104, A7 after line 238, A8 line 243)
- Modify: `site/tr/usage.html` (A9 line 95, A10 line 104, A11 after line 238, A12 line 243)
- Modify: `CHANGELOG.md` (A13 line 5)
- Test: none new. `tests/site_tests.sh` already checks the pages.

## Interfaces
- **Consumed** (text only, base main `0597f85`):
  - `scripts/write_gate.py:20-22` (MARKER_DENY), `:96-97` (deny + cause)
  - `scripts/common.py`:
    - `:43-51` (`card_id`)
    - `:93-107` (`_finished_at`: `file` equals the marker)
    - `:134-139` (`_safe_branch`)
    - `:142-175` (`marker_cause`: H1 `:153-160`, H2 `:161-172`, none `:173-175`)
    - `:213-216` (`delix_json(cwd)` reads the worktree's own copy)
  - `skills/dispatch/SKILL.md:12-19, 41-44, 74-78`
  - `skills/implement/SKILL.md:21-26`
  - `skills/start/SKILL.md:14`
  - `templates/delix.json:13`
  - `tests/finished_marker_tests.sh:79-105`
  - `docs/delix/tasks/T069-hooks-finished-marker-cause.md:13-15, 39-43, 470-478`
  - `STATUS.md:974, 988-999`
- **Produced:** a new `## Unreleased` section in `CHANGELOG.md` with one item. Its first line is:
  `- **README, README.tr and the site explain the finished-marker deny and the dispatch check** (K458, K459): the hook`
  After the merge, the lead adds `; #<pr>` after `K459`.

## Lead decisions
- **D1 · Placeholders:**
  - `T<nnn>` stands for the card id. The code inserts `card_id`, which is `T` plus digits (`common.py:43-51, 159`). README already uses `<card>` for a card *path* (`README.md:72`), so `<card>` would mislead.
  - `<branch>` stands for the code's `{y}`, which a reader would not understand.
  - Everything else in both sentences is verbatim from `common.py:159-160` and `:170-172`.
- **D2 · Long lines:** each `Cause:` sentence stands whole on its own line in backticks. Each is over 120 characters, like the verbatim messages at `README.md:118` and `:170`, and stays grep-able. Every other new README and CHANGELOG line is at most 120 characters. Flow rows are one table line, like rows 69-78.
- **D3 · Placement:**
  - Point 1 (the two sentences) goes into the hook paragraph, right after the deny sentence (`README.md:179-180`). It describes a message, not a limit, so it does not go in Known limits.
  - Points 2-5 (`file`, the origin/HEAD check, `default_branch` from the main checkout, a missing `default_branch`) go into Flow row 3.
  - Points 2-4 go into the site dispatch step, and a new Troubleshooting item covers the deny.
  - Point 5 stays in the READMEs only: the site's `delix.json` example already shows `"default_branch": "main"` (`site/usage.html:171`).
- **D4 · Tone:** README.tr uses "siz" and the TR site uses "sen", as each file already does. The lead is "ekip lideri", as in `README.tr.md:78`.
- **D5 · Source lines:**
  - First job gets `scripts/common.py`.
  - Limits/Troubleshooting gets `scripts/write_gate.py · scripts/common.py · skills/dispatch/SKILL.md · skills/implement/SKILL.md`.
- **D6 · CHANGELOG:** one item under the new `## Unreleased`, with no PR number yet (K457).
- **D7 · Missing-`default_branch` advice (K459), derived from the code:**
  - The template sets `"main"`.
  - The dispatch check compares origin/HEAD with `origin/<default_branch>`, so it needs the field.
  - With no safe name, H2 gives no sentence (`common.py:161-164`).
  - "Commit and push the file before the first session": card worktrees branch from the default branch (`dispatch:74-78`, `:43`), and their hooks read their own copy (`common.py:161, 213-216`).
  - The skill itself has no fallback, and the text claims none. The text names no other component's fallback.
- **D8 · Bash-gate-safe commands:** no command in this card holds `git` together with `push` on one line, `trust.py allow`, or `git remote`.
- **D9 · No version change:** no `data-version`, footer date or `plugin.json` edit.

## Edit anchors (base main `0597f85`)
- Line numbers are from the base. The five files are expected to be unchanged up to the commit that adds this card (Step 1 checks this).
- Edit by content. If a Find text does not match exactly once, stop with `NEEDS_CONTEXT`.
- "Replace in the line": replace only the Find text. Copy every line exactly, including leading spaces on the continuation lines. No Find or Replace text begins or ends with a blank.
- After A7 or A11, the line numbers below them shift by 1; edit by content.

**A1 · `README.md` line 71 · replace in the line.**

Find:
```text
typing `TRUST <hash>` (see [What this plugin does on your machine](#what-this-plugin-does-on-your-machine)). |
```
Replace:
```text
typing `TRUST <hash>` (see [What this plugin does on your machine](#what-this-plugin-does-on-your-machine)). Every card record in `STATE.json` gets `file`, the card path exactly as the implementer writes it into `.delix/card`; the hooks count a card as finished only through it. Before the first session the lead checks that `git symbolic-ref --short refs/remotes/origin/HEAD` prints `origin/<default_branch>`, reading `default_branch` from the main checkout's `docs/delix/delix.json`, never from a card worktree's copy, which a card branch can change. Otherwise it stops and gives you `git remote set-head origin <default_branch>` to run in the main checkout. If that file has no `default_branch` (the template sets `"main"`), add it with your remote's default branch, then commit and push the file before the first session: the check needs it, and without it the write hook gives no `Cause:` sentence for an origin/HEAD that points elsewhere. |
```

**A2 · `README.md` line 180 · replace in the line (1 → 11 lines).**

Find:
```text
and any other tool on it. Without `python3` both `PreToolUse` hooks block (see [Requirements](#requirements)).
```
Replace:
```text
and any other tool on it. When that card is in fact finished but a gap on the lead's side hides it, the deny
  adds one `Cause:` sentence (T069; at most one, H1 first). H1: the card's record in the STATE on origin/HEAD, not an
  archive one, is `accepted` or has a `merged` record but no string `file`:
  `Cause: the record of T<nnn> in the STATE on origin/HEAD is finished but has no file field; the lead sets file to the card path in .delix/card and pushes.`
  H2: the card is finished in the STATE on `origin/<branch>`, `<branch>` being the `default_branch` in the
  worktree's `delix.json`, while `refs/remotes/origin/HEAD` is not a symbolic ref to it:
  `Cause: the card is finished in the STATE on origin/<branch>, the default_branch in the worktree delix.json, but refs/remotes/origin/HEAD does not point at it; the lead runs the origin/HEAD check of /delixcrew:dispatch step 4 with default_branch from the main checkout.`
  That check reads `default_branch` from the main checkout's `docs/delix/delix.json` (see [Flow](#flow)).
  The sentence names the branch but gives no command: a card branch can change its own `delix.json`. H2 needs a
  `default_branch` that is a plain branch name. With neither cause no sentence follows; what counts as finished
  does not change. Without `python3` both `PreToolUse` hooks block (see [Requirements](#requirements)).
```

**A3 · `README.tr.md` line 71 · replace in the line.**

Find:
```text
sonra `TRUST <hash>` yazarak (bkz. [Bu plugin makinende ne yapar](#bu-plugin-makinende-ne-yapar)). |
```
Replace:
```text
sonra `TRUST <hash>` yazarak (bkz. [Bu plugin makinende ne yapar](#bu-plugin-makinende-ne-yapar)). `STATE.json`'daki her kart kaydı `file` alır: uygulayıcının `.delix/card`'a yazdığı kart yolunun aynısı; hook'lar bir kartı yalnız bununla bitmiş sayar. İlk oturumdan önce ekip lideri `git symbolic-ref --short refs/remotes/origin/HEAD` komutunun `origin/<default_branch>` yazdığını denetler; `default_branch`'i ana checkout'taki `docs/delix/delix.json`'dan okur, kart dalının değiştirebileceği kart worktree'si kopyasından asla. Yazmıyorsa durur ve ana checkout'ta çalıştırmanız için size `git remote set-head origin <default_branch>` komutunu verir. O dosyada `default_branch` yoksa (şablon `"main"` yazar) onu remote'unuzun varsayılan dalıyla ekleyin, sonra dosyayı ilk oturumdan önce commit edip push edin: denetim ona dayanır, o olmadan da yazma hook'u başka yeri gösteren bir origin/HEAD için `Cause:` cümlesi eklemez. |
```

**A4 · `README.tr.md` line 180 · replace in the line (1 → 11 lines).**

Find:
```text
reddeder. `python3` yoksa iki `PreToolUse` hook'u da engeller (bkz. [Gereksinimler](#gereksinimler)).
```
Replace:
```text
reddeder. Kart aslında bitmiş ama ekip lideri tarafındaki bir eksik bunu gizliyorsa ret mesajına tek bir `Cause:`
  cümlesi eklenir (T069; en çok bir tane, önce H1). H1: origin/HEAD'deki STATE'te kartın kaydı (arşiv kaydı değil)
  `accepted` durumundadır ya da bir `merged` kaydı taşır, ama `file` alanı yoktur ya da metin değildir:
  `Cause: the record of T<nnn> in the STATE on origin/HEAD is finished but has no file field; the lead sets file to the card path in .delix/card and pushes.`
  H2: kart `origin/<branch>` üzerindeki STATE'te bitmiştir (`<branch>`, worktree'deki `delix.json`'daki
  `default_branch` değeri), ama `refs/remotes/origin/HEAD` ona sembolik ref değildir:
  `Cause: the card is finished in the STATE on origin/<branch>, the default_branch in the worktree delix.json, but refs/remotes/origin/HEAD does not point at it; the lead runs the origin/HEAD check of /delixcrew:dispatch step 4 with default_branch from the main checkout.`
  Bu denetim `default_branch`'i ana checkout'taki `docs/delix/delix.json`'dan okur (bkz. [Akış](#akış)). Cümle
  dalı adlandırır ama komut vermez: kart dalı kendi `delix.json`'unu değiştirebilir. H2 için `default_branch` düz
  bir dal adı olmalıdır. İki neden de yoksa cümle eklenmez; neyin bitmiş sayılacağı değişmez. `python3` yoksa
  iki `PreToolUse` hook'u da engeller (bkz. [Gereksinimler](#gereksinimler)).
```

**A5 · `site/usage.html` line 95 · replace in the line.**

Find:
```text
typing <code>TRUST &lt;hash&gt;</code>.</p></li>
```
Replace:
```text
typing <code>TRUST &lt;hash&gt;</code>. Every card record in <code>STATE.json</code> gets <code>file</code>, the card path exactly as the implementer writes it into <code>.delix/card</code>; the hooks count a card as finished only through it. Before the first session the lead checks that <code>origin/HEAD</code> points at <code>origin/&lt;default_branch&gt;</code>, reading <code>default_branch</code> from the main checkout's <code>docs/delix/delix.json</code>, never from a card worktree's copy, which a card branch can change. Otherwise it stops and gives you <code>git remote set-head origin &lt;default_branch&gt;</code> to run in the main checkout.</p></li>
```

**A6 · `site/usage.html` line 104 · replace in the line:** `scripts/trust.py · scripts/intake.py</p>` → `scripts/trust.py · scripts/intake.py · scripts/common.py</p>`

**A7 · `site/usage.html` · insert after line 238.** Find (end of line 238):
```text
command from its report in that checkout, from your own terminal.</li>
```
Replace: the Find text, then a newline, then this line (8 leading spaces):
```text
        <li>The implementer reports <code>BLOCKED</code> and quotes <code>.delix/card names T&lt;nnn&gt;, which is not finished on origin/HEAD</code>: its worktree still belongs to that older card. When that card is in fact finished but one of two gaps on the lead's side hides it, the message ends with one <code>Cause:</code> sentence. <code>Cause: the record of T&lt;nnn&gt; in the STATE on origin/HEAD is finished but has no file field</code>: the lead sets <code>file</code> in that record to the card path in <code>.delix/card</code> and pushes. <code>Cause: the card is finished in the STATE on origin/&lt;branch&gt;</code>, the branch in the worktree's <code>delix.json</code>: the lead runs the origin/HEAD check of <code>/delixcrew:dispatch</code> with <code>default_branch</code> from the main checkout, not from the sentence; when the check fails, you run the <code>git remote set-head origin &lt;default_branch&gt;</code> command it gives, in the main checkout. Without a <code>Cause:</code> sentence the lead opens a new worktree for the new card, as the message says. What counts as finished does not change.</li>
```

**A8 · `site/usage.html` line 243 · replace in the line:** `scripts/trust.py · README.md (What this plugin does on your machine)</p>` → `scripts/trust.py · README.md (What this plugin does on your machine) · scripts/write_gate.py · scripts/common.py · skills/dispatch/SKILL.md · skills/implement/SKILL.md</p>`

**A9 · `site/tr/usage.html` line 95 · replace in the line.**

Find:
```text
sonra <code>TRUST &lt;hash&gt;</code> yazarak.</p></li>
```
Replace:
```text
sonra <code>TRUST &lt;hash&gt;</code> yazarak. <code>STATE.json</code>'daki her kart kaydı <code>file</code> alır: uygulayıcının <code>.delix/card</code>'a yazdığı kart yolunun aynısı; hook'lar bir kartı yalnız bununla bitmiş sayar. İlk oturumdan önce ekip lideri <code>origin/HEAD</code>'in <code>origin/&lt;default_branch&gt;</code>'i gösterdiğini denetler; <code>default_branch</code>'i ana checkout'taki <code>docs/delix/delix.json</code>'dan okur, kart dalının değiştirebileceği kart worktree'si kopyasından asla. Göstermiyorsa durur ve ana checkout'ta çalıştırman için sana <code>git remote set-head origin &lt;default_branch&gt;</code> komutunu verir.</p></li>
```

**A10 · `site/tr/usage.html` line 104 · replace in the line:** `scripts/trust.py · scripts/intake.py</p>` → `scripts/trust.py · scripts/intake.py · scripts/common.py</p>`

**A11 · `site/tr/usage.html` · insert after line 238.** Find (end of line 238):
```text
komutunu o checkout'ta kendi terminalinden çalıştır.</li>
```
Replace: the Find text, then a newline, then this line (8 leading spaces):
```text
        <li>Uygulayıcı <code>.delix/card names T&lt;nnn&gt;, which is not finished on origin/HEAD</code> mesajını aktarıp <code>BLOCKED</code> bildiriyorsa worktree'si hâlâ o eski karta aittir. O kart aslında bitmiş ama ekip lideri tarafındaki iki eksikten biri bunu gizliyorsa mesajın sonunda tek bir <code>Cause:</code> cümlesi vardır. <code>Cause: the record of T&lt;nnn&gt; in the STATE on origin/HEAD is finished but has no file field</code>: ekip lideri o kayıttaki <code>file</code>'ı <code>.delix/card</code>'daki kart yoluna ayarlar ve push eder. <code>Cause: the card is finished in the STATE on origin/&lt;branch&gt;</code> (dal, worktree'deki <code>delix.json</code>'dan gelir): ekip lideri <code>/delixcrew:dispatch</code>'in origin/HEAD denetimini <code>default_branch</code>'i cümleden değil ana checkout'tan alarak çalıştırır; denetim tutmazsa verdiği <code>git remote set-head origin &lt;default_branch&gt;</code> komutunu ana checkout'ta sen çalıştırırsın. <code>Cause:</code> cümlesi yoksa ekip lideri, mesajın dediği gibi, yeni kart için yeni bir worktree açar. Neyin bitmiş sayılacağı değişmez.</li>
```

**A12 · `site/tr/usage.html` line 243 · replace in the line:** same Find and Replace as A8.

**A13 · `CHANGELOG.md` line 5 · replace.** Current: `## 0.8.0 — 2026-11-24`. Replace it with these 11 lines; the last line is the current line:
```text
## Unreleased

- **README, README.tr and the site explain the finished-marker deny and the dispatch check** (K458, K459): the hook
  section of both READMEs quotes the two `Cause:` sentences that the write gate adds when a finished card's
  `.delix/card` blocks the next card, and says what each means, what the lead does and that no sentence follows when
  neither applies. The `/delixcrew:dispatch` Flow row and the usage page's dispatch step say that every card record
  gets `file` and that before the first session the lead checks origin/HEAD with `default_branch` from the main
  checkout's `docs/delix/delix.json`, never from a card worktree's copy; the READMEs also say what to do when that
  file has no `default_branch`. The usage page's Troubleshooting has an item for an implementer blocked by that deny.

## 0.8.0 — 2026-11-24
```

## Claim → source
| # | Claim (anchors) | Source |
|---|---|---|
| 1 | Every card record gets `file`, the path as the implementer writes it into `.delix/card` (A1, A3, A5, A9) | `skills/dispatch/SKILL.md:12-13, 17-19` |
| 2 | The hooks count a card as finished only through it | `skills/dispatch/SKILL.md:19`; `scripts/common.py:105` |
| 3 | Before the first session the lead checks that `git symbolic-ref --short refs/remotes/origin/HEAD` prints `origin/<default_branch>` | `skills/dispatch/SKILL.md:41-42` |
| 4 | Otherwise it stops and gives `git remote set-head origin <default_branch>` to run in the main checkout | `skills/dispatch/SKILL.md:42-43` |
| 5 | `default_branch` is read from the main checkout's `docs/delix/delix.json` | `scripts/common.py:172`; `STATUS.md:974, 993-995` (K456) |
| 6 | Never from a card worktree's copy, which a card branch can change, so the sentence gives no command | `docs/delix/tasks/T069-…:470-478` (S1); `STATUS.md:993-995` |
| 7 | The template sets `"main"` | `templates/delix.json:13`; `skills/start/SKILL.md:14` |
| 8 | The check needs the field | `skills/dispatch/SKILL.md:41-42` |
| 9 | Without a usable `default_branch`, no H2 sentence | `scripts/common.py:161-164` |
| 10 | Commit and push the file before the first session | `skills/dispatch/SKILL.md:43, 74-78`; `scripts/common.py:161, 213-216` |
| 11 | The deny adds one `Cause:` sentence when the card is finished but a lead-side gap hides it | `scripts/write_gate.py:96-97`; `docs/delix/tasks/T069-…:13-15` |
| 12 | At most one sentence, H1 first | `scripts/common.py:144-145, 157-160`; `tests/finished_marker_tests.sh:96` |
| 13 | H1 condition: the live record at origin/HEAD (not an archive one) is `accepted` or has a `merged` record but no string `file` | `scripts/common.py:153-158`; tests `:81-88` |
| 14 | H1 sentence text | `scripts/common.py:159-160` |
| 15 | H2 condition: finished on `origin/<branch>`, with `<branch>` from the worktree `delix.json`; origin/HEAD is not a symbolic ref to it | `scripts/common.py:161-169`; tests `:91-94` |
| 16 | H2 sentence text | `scripts/common.py:170-172` |
| 17 | H2 needs a plain branch name | `scripts/common.py:134-139, 163-164`; tests `:98-105` |
| 18 | With neither cause, no sentence | `scripts/common.py:173-175` |
| 19 | What counts as finished does not change | `scripts/common.py:144`; `STATUS.md:988-992` (K455) |
| 20 | The deny text; "this worktree belongs to that card"; "the lead opens a new worktree" | `scripts/write_gate.py:20-22` |
| 21 | The implementer reports `BLOCKED` and quotes the deny | `skills/implement/SKILL.md:24-26` |

## Global Constraints
- K455: what counts as finished and the single trust anchor (origin/HEAD) do not change. The text says so and claims nothing more.
- K456 / S1: the docs give `git remote set-head origin <default_branch>` only with `default_branch` from the main checkout. They give no command with the branch from the H2 sentence or from a worktree's `delix.json`.
- K457: T069's CHANGELOG item stays as it is. T070 writes only its own item.
- Every new sentence describes only what the Consumed files do on `0597f85` (claim table).
- CLAUDE.md site rules apply:
  - no script, event handler or form;
  - every claim's file is named in its section's `Source:` / `Kaynak:` line;
  - the TR and EN twins carry the same content;
  - `<`, `>` and `&` are escaped;
  - one line per `<li>`.
- New README and CHANGELOG lines are at most 120 characters, measured in characters (`python3 len`). Exceptions: the two Flow rows and the four verbatim `Cause:` lines (D2).
- No raw invisible character and no trailing blank. Turkish letters, `—` and `·` appear only where the files already use them. Add no new `…` and no curly quotes.

## Steps
1. **Baseline:**
   - `git diff --stat 0597f85 HEAD -- README.md README.tr.md CHANGELOG.md site/usage.html site/tr/usage.html` gives no output. If it gives any, stop with `NEEDS_CONTEXT`.
   - `bash tests/site_tests.sh` gives 23 `✔`, exit 0.
   - `grep -n '^## ' CHANGELOG.md | head -1` gives `5:## 0.8.0 — 2026-11-24`.
   - Each of these `grep -cF` checks gives `1`:
     - `README.md`:
       - 'typing `TRUST <hash>` (see [What this plugin does on your machine](#what-this-plugin-does-on-your-machine)). |'
       - 'and any other tool on it. Without `python3` both `PreToolUse` hooks block'
     - `README.tr.md`:
       - 'sonra `TRUST <hash>` yazarak (bkz. [Bu plugin makinende ne yapar](#bu-plugin-makinende-ne-yapar)). |'
       - 'reddeder. `python3` yoksa iki `PreToolUse`'
     - `site/usage.html`:
       - 'typing <code>TRUST &lt;hash&gt;</code>.</p></li>'
       - 'command from its report in that checkout, from your own terminal.</li>'
     - `site/tr/usage.html`:
       - 'sonra <code>TRUST &lt;hash&gt;</code> yazarak.</p></li>'
       - "komutunu o checkout'ta kendi terminalinden çalıştır.</li>"
     - both usage pages:
       - 'scripts/trust.py · scripts/intake.py</p>'
       - 'scripts/trust.py · README.md (What this plugin does on your machine)</p>'
     - `CHANGELOG.md`:
       - '## 0.8.0 — 2026-11-24'
   - Record the `wc -l` of the five files.
2. Apply A1 to A13 with the Edit tool. Change nothing else.
3. Run the Verification commands. Write their output to `.delix/evidence/verification.txt`, one block per command: `$ <command>`, the output, `[exit <code>]`.
4. Open both usage pages in a browser. Save one screenshot of the dispatch step and one of Troubleshooting per page to `.delix/evidence/`.
5. **Commit and push.** Run each command in a call of its own:
   - `git add README.md README.tr.md CHANGELOG.md site/usage.html site/tr/usage.html`
   - `git commit -m "T070: bitmiş kart işareti reddinin Cause cümleleri ve dispatch origin/HEAD denetimi belgelendi (I002)"`
   - `git push -u origin HEAD`
   - Write `.delix/pr-body.md` with the Write tool. It holds `## How I tested`. Then run `gh pr create --title "<commit subject>" --body-file .delix/pr-body.md`.

## Verification command → expected output
- `bash tests/site_tests.sh` → exit 0, 23 lines with `✔`, no `✘`. The last line is `✔ analytics tag: all 4 pages use the same website id`.
- Each `grep -cF '<text>' <file>` gives `1`:
  - **`README.md`:**
    - 'Every card record in `STATE.json` gets `file`, the card path exactly as the implementer writes it into `.delix/card`;'
    - 'reading `default_branch` from the main checkout'
    - 'If that file has no `default_branch` (the template sets `"main"`), add it with your remote'
    - 'Cause: the record of T<nnn> in the STATE on origin/HEAD is finished but has no file field; the lead sets file to the card path in .delix/card and pushes.'
    - 'Cause: the card is finished in the STATE on origin/<branch>, the default_branch in the worktree delix.json, but refs/remotes/origin/HEAD does not point at it; the lead runs the origin/HEAD check of /delixcrew:dispatch step 4 with default_branch from the main checkout.'
    - 'That check reads `default_branch` from the main checkout'
    - 'The sentence names the branch but gives no command: a card branch can change its own `delix.json`. H2 needs a'
    - '`default_branch` that is a plain branch name. With neither cause no sentence follows; what counts as finished'
  - **`README.tr.md`:**
    - 'her kart kaydı `file` alır: uygulayıcının'
    - 'kart dalının değiştirebileceği kart worktree'
    - 'O dosyada `default_branch` yoksa (şablon `"main"` yazar) onu remote'
    - the two `Cause:` strings above
    - 'Bu denetim `default_branch`'
    - 'dalı adlandırır ama komut vermez: kart dalı kendi'
    - 'İki neden de yoksa cümle eklenmez; neyin bitmiş sayılacağı değişmez.'
  - **`site/usage.html`:**
    - 'Every card record in <code>STATE.json</code> gets <code>file</code>'
    - 'never from a card worktree'
    - '<li>The implementer reports <code>BLOCKED</code> and quotes <code>.delix/card names T&lt;nnn&gt;, which is not finished on origin/HEAD</code>'
    - '<code>Cause: the record of T&lt;nnn&gt; in the STATE on origin/HEAD is finished but has no file field</code>'
    - '<code>Cause: the card is finished in the STATE on origin/&lt;branch&gt;</code>'
    - 'from the main checkout, not from the sentence'
    - 'scripts/trust.py · scripts/intake.py · scripts/common.py</p>'
    - 'README.md (What this plugin does on your machine) · scripts/write_gate.py · scripts/common.py · skills/dispatch/SKILL.md · skills/implement/SKILL.md</p>'
  - **`site/tr/usage.html`:**
    - 'her kart kaydı <code>file</code> alır: uygulayıcının'
    - 'kart dalının değiştirebileceği kart worktree'
    - '<code>.delix/card names T&lt;nnn&gt;, which is not finished on origin/HEAD</code> mesajını aktarıp'
    - the two `<code>Cause: …</code>` strings of `site/usage.html`
    - 'cümleden değil ana checkout'
    - the two Source strings of `site/usage.html`
  - **`CHANGELOG.md`:**
    - '- **README, README.tr and the site explain the finished-marker deny and the dispatch check** (K458, K459): the hook'
    - 'K456; #97)'
- **S1 checks:**
  - `grep -c 'set-head origin <branch>' README.md README.tr.md CHANGELOG.md` → `0` for each file.
  - `grep -c 'set-head origin &lt;branch&gt;' site/usage.html site/tr/usage.html` → `0` for each.
  - `grep -c 'set-head origin <default_branch>' README.md README.tr.md` → `1` for each.
  - `grep -c 'set-head origin &lt;default_branch&gt;' site/usage.html site/tr/usage.html` → `2` for each.
- `grep -n '^## ' CHANGELOG.md | head -2` → `5:## Unreleased`, then `15:## 0.8.0 — 2026-11-24`.
- `git diff -U0 origin/main...HEAD -- site | grep -c data-version` → `0`.
- `git diff --numstat origin/main...HEAD` → exactly the 5 Files paths:
  - `README.md` 12/2, `README.tr.md` 12/2, `CHANGELOG.md` 10/0;
  - `site/usage.html` and `site/tr/usage.html` 4/3 each.

  If they differ, report the actual numbers.
- `wc -l` → each file equals its Step 1 count plus: README.md 10, README.tr.md 10, CHANGELOG.md 10, each usage page 1.
- **Line length:** `git diff -U0 origin/main...HEAD -- README.md README.tr.md CHANGELOG.md | python3 -c "import sys; [print(len(l), l[:60]) for l in sys.stdin.buffer.read().decode('utf-8').splitlines() if l.startswith('+') and not l.startswith('+++') and not l.startswith('+|') and 'Cause: the' not in l and len(l) > 121]"` → no output.
- **Invisible characters:** `git diff -U0 origin/main...HEAD | python3 -c "import sys, unicodedata as u; [print(ascii(l)) for l in sys.stdin.buffer.read().decode('utf-8').splitlines() if l.startswith('+') and not l.startswith('+++') and any(u.category(c) in ('Cf', 'Zl', 'Zp') for c in l)]"` → no output.
- **Trailing blanks:** `git diff -U0 origin/main...HEAD | grep -cE '^\+.*[[:blank:]]$'` → `0`.
- **Lead's prototype:** an independent applier applied A1 to A13 to a copy of `0597f85` and got every result above (`site_tests` 23 `✔` / 0 `✘`; longest new README/CHANGELOG line outside the Flow rows and `Cause:` lines 117 characters). `shasum -a 256 <file> | cut -c1-12` after the edits: `README.md` `764c86d57008`, `README.tr.md` `fc0ad70a20bd`, `CHANGELOG.md` `e4a22a7fe407`, `site/usage.html` `d2b5fa47be35`, `site/tr/usage.html` `0d75746dcc37`. A different prefix means a byte differs from an anchor: find it before you push.

## Review Focus
- **TR/EN equality:** README A1/A3 and A2/A4, and site A5/A9 and A7/A11 say the same thing. The tone is "siz" in README.tr and "sen" on the TR site.
- **Verbatim sentences:** the four `Cause:` lines equal `common.py:159-160` and `:170-172`, with `{cid}`→`T<nnn>` and `{y}`→`<branch>` (D1) and no other difference.
- **Every claim sourced:** check the claim table. Nothing claims that `/delixcrew:dispatch` has its own fallback for a missing `default_branch`. The site Source lines name the new files.
- **S1:** no text gives a command that moves origin/HEAD to the H2 sentence's branch or to a worktree's `default_branch`.
- **CHANGELOG:** no second T069 item. The new item cites K458 and K459 and has no PR number yet.
- **Version:** no `data-version`, footer or `plugin.json` change.

## Don'ts
- Do not touch:
  - `docs/delix/**`, `scripts/**`, `skills/**`, `templates/**`, `tests/**`, `hooks/**`, `.claude-plugin/**`, `agents/**`;
  - `site/index.html`, `site/tr/index.html`, any SVG;
  - any `data-version` mark, any footer date.
- Do not reword text the anchors do not change. If an anchor looks wrong, stop with `NEEDS_CONTEXT`.
- In Bash, do not put the words `git` and `push` in one command line except `git push -u origin HEAD`, and do not write `trust.py allow` or `git remote` (the Bash hook denies them).

## Out of scope (each with the reason)
- **Index pages:** the deny message is a usage detail, so the usage page carries it.
- **README Known limits and Files sections, and the site Known limits item `usage.html:223`:** the definition of "finished" does not change (K455). The Flow row already says what `file` is.
- **A fallback in the dispatch skill for a missing `default_branch`:** it would be a code change; the lead can open an intake item if wanted.
- **The PR number in CHANGELOG:** the lead adds it after the merge or at release.

## Report contract
`.delix/report.md` holds:
- the status token;
- the Verification outputs (also in `.delix/evidence/verification.txt`);
- `python3 --version`;
- the screenshot paths;
- the PR number in the `**PR:**` line, and the branch;
- assumptions;
- every hook denial of your own commands.

Do not write STATE.json. Read only this card.

## Review findings (filled by the lead)

### Round 1 (head `dc3b25e109e386965eb9f4c158ab258f3277f127`): qa ACCEPT, security CLEAN
Deterministic gates: the five files' sha256 prefixes equal the lead's prototype; CI `check` and `test` pass on
`dc3b25e`; the lead's full suite from `git archive dc3b25e` gives exit 0 in all 23 test files (Python 3.9.6, load
average about 21). The implementer's Stop gate record ends in `[exit 1]` from one wall-clock check under load
(`tests/argv_gate_tests.sh` `growth comma values`, t(40000)=3.315 s against 3 s, ratio 4.97); the diff touches no
script or test, and that file passes in the lead's run and in CI.

- No P0, P1 or P2; no security finding.
- Notes, no fix (not findings):
  - qa and security unsure: `skills/dispatch/SKILL.md` step 4 does not name which `delix.json` gives
    `default_branch`; the docs' "from the main checkout" rests on `scripts/common.py:172` and K456. A skill wording
    change is outside this card.
  - security unsure: the H1 sentence (T069 code text) tells the lead to set `file` to the card path in
    `.delix/card`; for a reused card number the lead should first check that this path is the record's own card.
    Code or skill text, not this card.
