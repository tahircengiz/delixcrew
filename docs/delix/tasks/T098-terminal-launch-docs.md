# T098 — Terminal branch of dispatch and review through `run_card.py`; README and site (Spec J)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T098 | M | 2 | docs | 59 | open |

> **Lead prototype (2026-12-18, base `5e51df2`):** an independent applier applied E1–E21 to a scratch copy from this
> card's text (v2). Every single-line Find counted 1; the multi-line Finds of E2, E4 and the `⏎` anchors matched once.
> Baseline `lead_flow_tests.sh` 47 ✔; after E21 alone 51 ✔ / 24 ✘ (exit 1); after E1–E20 75 ✔, `site_tests.sh` 23 ✔
> (exit 0), `lead_skill_tests.sh` 16 ok, `ledger_tests.sh` 28 ✔, `gate_followup_tests.sh` 83 ✔, the same with
> `init.defaultBranch=master`. Full suite (v1 text, same files): 31 files, exit 0, 449 s. numstat: README.md 21/7,
> README.tr.md 21/6, site/index.html 2/2, site/tr/index.html 2/2, site/usage.html 4/4, site/tr/usage.html 4/4,
> skills/dispatch/SKILL.md 26/14, skills/review/SKILL.md 12/5, tests/lead_flow_tests.sh 33/0. Added `.md` lines over
> 120 characters: only `skills/dispatch/SKILL.md:99` (208, the single `run_card.py` command); no trailing space,
> Cc/Cf 0, `lead_flow_tests.sh` ASCII. Backticks pair in every paragraph of both skills; no span starts with `cd `.
> sha256 prefixes after E1–E21: dispatch `d1dd62b3eab1`, review `673f49220dc9`, README.md `a9e098b27e2f`,
> README.tr.md `5622e4b672f3`, site/index.html `dddc67d0b623`, site/tr/index.html `09a903cc0fc3`, site/usage.html
> `82f9f04b75f3`, site/tr/usage.html `198378a90188`, tests/lead_flow_tests.sh `3c8aee820cd5`. If the card changes,
> the lead runs the prototype again.

**Goal (1 sentence):** in a terminal or IDE extension, dispatch step 4 and the review fix round start Tier 1–2 cards through `scripts/run_card.py` after the user's yes in chat. Neither skill gives a top-level `cd <worktree>`. The READMEs and the four site pages describe the new path. · **Spec:** REQ-6, REQ-7, REQ-8, §8 (tier line :176-177). The interface (§4) comes from T097: interface-first, the script does not need to exist for this card.

## Files (base `5e51df2`; these nine only)
- Modify: `skills/dispatch/SKILL.md` (E1 after line 28; E2 lines 90–104)
- Modify: `skills/review/SKILL.md` (E3 line 42; E4 lines 76–79)
- Modify: `README.md` (E5 lines 222–223; E6 228–229; E7 237–238; E8 442–443; E9 after 445)
- Modify: `README.tr.md` (E10 line 218; E11 225–226; E12 234–235; E13 439–440; E14 after 441)
- Modify: `site/index.html` (E15 line 338; E16 line 353)
- Modify: `site/tr/index.html` (E15-TR line 338; E16 line 353)
- Modify: `site/usage.html` (E17 line 95; E18 line 104; E19 line 230; E20 line 249)
- Modify: `site/tr/usage.html` (E17-TR line 95; E18 line 104; E19-TR line 230; E20 line 249)
- Modify (existing test, append only): `tests/lead_flow_tests.sh`. E21 inserts 33 lines after line 96 (``has(C, "Never call `archive_session` with `self`")``). No existing line changes.

## Interfaces
- **Consumed (T097, §4):** the command line `python3 <plugin root>/scripts/run_card.py <worktree> <card> <prompt-file> --max-budget-usd <usd> [--max-turns <n>] [--plugin-dir <dir>]`, the `log:` / `pid:` / `result:` lines, exit codes 0/2/3/4/5, and the lock `<git-dir>/delix-run.lock` with the log `<git-dir>/delix-run.jsonl`.
- **Kept unchanged** (other tests read these):
  - dispatch:107, the implementer record (`tests/ledger_tests.sh:6,9`);
  - dispatch:114 and review:119-120 (`tests/gate_followup_tests.sh:324-326`);
  - review:120-121 "In a terminal, as before: …" (`tests/lead_flow_tests.sh:91`);
  - `Lead check: skipped (terminal)` in both READMEs (`tests/lead_skill_tests.sh:31-34`).

## Global Constraints (verbatim from the spec)
- REQ-6 (:86-98): "The system SHALL `skills/dispatch/SKILL.md` adım 4'ün terminal dalını şöyle tanımlamak (K690, K698, K700): Tier 1–2 için lead dalganın kartlarını bu sohbetteki evet'ten sonra açar: worktree'yi `git -C <main checkout> worktree add .claude/worktrees/delix-T<nnn> -b worktree-delix-T<nnn> <default_branch>` ile kurar, `run_card.py`'yi Bash `run_in_background: true` ile başlatır, kaydı (`in_progress`, implementer kaydı `session: "-p"`, `branch`) yazar; bitiş bildiriminde adım 5'e geçer. Metrikler (K707): her koşunun `cost_usd`'si (tur 0 ve her fix round) `cards.<T>.cost_usd`'ye eklenir; `turns` ve `duration_ms` lead'in kullanıcıya mesajında geçer; `cards.<T>.session_id` terminalde `null` kalır, `-p` oturum kimliği hiçbir STATE alanına yazılmaz. Çıkış 3'te kartı yeniden başlatmaz, kullanıcıya söyler; `in_progress` bir kartı kullanıcının sohbetteki evet'i olmadan yeniden başlatmaz. Var olan worktree yeniden kullanılır, ikinci `worktree add` yapılmaz. Tier 3 bugünkü gibi kullanıcının açtığı interaktif oturumdur. Fix round (`skills/review/SKILL.md:76-77`) aynı betikle, istem `${TMPDIR}` altındaki bir dosyada; dalganın evet'i `max_review_rounds`'a kadar fix round'ları da kapsar (masaüstünde review :72-75 gibi). Review kartı Tier 3'e çıkardıysa (`review:41-42`) betik çıkış 4 verir ve kart aynı worktree'de kullanıcının açtığı interaktif oturuma geçer (K706). `dispatch:100-104` uyarısı bu dalla değişir."
- REQ-7 (:105-106): "The system SHALL dispatch ve review skill'lerinde lead'e worktree komutlarını `git -C <worktree>` ya da alt kabukla `( cd <worktree> && … )` verdirmek; üst düzey `cd <worktree> &&` kalmaz (K691, K704)."
- REQ-8 (:113-120): "The system SHALL README (EN ve TR), dört site sayfası ve `README.md:237-238` ağ paragrafını yeni yola göre yazmak: K575 cümlesi (`README.md:441-443`) Tier 1–2'yi lead'in başlattığını, Tier 3'ü kullanıcının açtığını söyler; Known limits şunları yazar: elle çalıştırılan `claude -p` kilidi atlar; `--max-budget-usd` ilk turu sınırlamaz (K694); IDE'de bitişte uyanma ölçülmedi; `CLAUDE*` değişkenleri (`CLAUDE_CONFIG_DIR` dışında) child'a geçmez, sağlayıcı ayarı ayar klasöründeki `settings.json`'un `env` bloğunda verilir. Yeni cümle `Lead check: skipped (terminal)`'ı korur … README "Files it writes" (`README.md:217-229`, TR ikizi) kilit, log (oturumun tam akışı) ve `${TMPDIR}` altındaki fix round istemi için satır alır."
- §8 (:176-177): "Dispatch adım 1 (ve start'ın S yolu) her kart kaydına tam sayı `tier` yazar; yazmazsa betik çıkış 4 ile alanı anar (fail closed)."
- §2 (:29-30, :34): "Terminalde `lead.auto_open`: her dalga sohbette ayrıca sorulur (K700)." · "Masaüstü yolu (`start_session`, Spec I REQ-3/REQ-5): değişmez." · "sürüm artışı, `data-version` ve CHANGELOG maddesi (bekleyen sürüm kartına)."
- CLAUDE.md (site): the English and Turkish pages carry the same content, and every claim names its source in the section's `Source:` / `Kaynak:` line.
- Text rules:
  - you may rewrap prose, but do not change words (the tests normalise whitespace);
  - added `.md` prose lines are at most 120 characters;
  - no trailing space;
  - no raw control or format character;
  - `tests/lead_flow_tests.sh` stays ASCII (`\uXXXX` inside Python strings).

## Edit anchors (base `5e51df2257180b19732f5642a8cc79aaf2e7fd13`)
Use the Edit tool for each anchor. Each Find occurs exactly once. No Find or Replace starts or ends with a space. A `⏎` means a line break followed by the indent shown. Inside double-backtick spans, `` \` `` stands for a plain backtick: copy it without the backslash.

**E1** dispatch, line 28. Find `the hooks count a card as finished only through it (K353).` → Replace: the same text, then a line break, then these two lines:
```text
Every card record also gets `tier`, the card's tier as the integer 1, 2 or 3, on the size S path too: in a terminal
`scripts/run_card.py` starts a card only when its `tier` is the integer 1 or 2 (Spec J REQ-4, K699).
```

**E2** dispatch, lines 90–104. Find the 15 lines from `- **Terminal:** Tier 1–2:` down to `  run \`cd\` + \`claude -p\`.`, copied exactly from the base. Replace with:
```text
- **Terminal or IDE extension (no `start_session`; Spec J REQ-6, K690):** Tier 1–2: you open the cards of a wave
  yourself, in the background, only after the user's yes in this chat for that wave (no `lead.auto_open` here,
  K700). For each card:
  1. Worktree:
     `git -C <main checkout> worktree add .claude/worktrees/delix-T<nnn> -b worktree-delix-T<nnn> <default_branch>`.
     When it exists already, reuse it and never run a second `worktree add` (K698, K706).
  2. Start it with the Bash tool and `run_in_background: true`, the shell staying in the main checkout:
     `python3 <plugin root>/scripts/run_card.py <main checkout>/.claude/worktrees/delix-T<nnn> T<nnn> <main checkout>/docs/delix/tasks/T<nnn>.dispatch.md --max-budget-usd <budget> --plugin-dir <plugin root>`.
     `--plugin-dir` is needed only when the plugin is not installed permanently (otherwise the implementer cannot find
     the `implement` skill and the hooks); `--bare` is not used. The script prints `log: <path>` and `pid: <n>` first
     (`tail -f <path>` follows the session) and one `result:` line at the end (`result: missing` when there is none).
  3. In one STATE write: status `in_progress` and the implementer record below with `"session": "-p"` and
     `"branch": "worktree-delix-T<nnn>"`.
  4. When the run ends, go to step 5. Add the `cost_usd` of each run that prints one (round 0 and every fix round) to
     `cards.<T>.cost_usd` and give `turns` and `duration_ms` to the user in your message; `cards.<T>.session_id`
     stays `null` in a terminal and the `-p` session id goes into no STATE field (K707). Exit 3: another session holds
     the worktree; do not start the card again and tell the user the stderr line. Exit 4: the card's `tier` in
     `STATE.json` is not the integer 1 or 2; check its record and tell the user. Exit 2 or 5: tell the user the stderr
     and `result:` lines.
  Never start an `in_progress` card again without the user's yes in this chat. Tier 3: as before, the user opens an
  interactive session: `claude -w delix-T<nnn> --plugin-dir <plugin root> --permission-mode auto`.
- The worktree branches from the default branch; if a card's dependency is not merged yet, work interface-first.
  **Caution (Tier 3):** `claude -w` may not branch from the current local `<default_branch>` (in T009 it opened one
  commit behind, the implementer fast-forwarded). Do not dispatch before committing the card; write
  "base: <main SHA>" in the dispatch.
```

**E3** review, line 42. Find `to Tier 3 and mark 🔐; if a test file was changed (other than adding new tests), **REJECT** directly.` → Replace `to Tier 3 (set \`STATE.json.cards.<T>.tier\` to 3) and mark 🔐; if a test file was changed (other than adding⏎  new tests), **REJECT** directly.`

**E4** review, lines 76–79. Find, from `Default for a headless (\`claude -p\`) card:` through `step 4 command). Do not use \`--resume\`:` (four lines, exactly as on the base). Replace:
```text
Default for a headless (`claude -p`) card in a terminal (Spec J REQ-6): a **new** `-p` session in
  the same worktree, started like round 0 with `scripts/run_card.py` (Bash, `run_in_background: true`, the shell stays
  in the main checkout). Its prompt file is a new file under `${TMPDIR:-/tmp}`, never in the main checkout or a git
  directory (K705): the dispatch file + `Fix round n: the card is already implemented and committed (<sha>); fix only
  the P0/P1s below` + the card's "Review findings" section + a `git diff <default_branch>...<sha> --stat` summary. The
  wave's yes in this chat covers the fix rounds up to `max_review_rounds` (K706); add each run's `cost_usd` to
  `cards.<T>.cost_usd` (K707). When §1 raised the card to Tier 3, `run_card.py` exits 4 and the card moves to an
  interactive session that the user opens in the same worktree:
  `( cd <worktree> && claude --plugin-dir <plugin root> --permission-mode auto )`.
  Do not use `--resume`:
```

**E5** README.md, lines 222–223. Find `missing.⏎- In your home directory:` → Replace:
```text
missing. When the lead starts a card in a terminal with `scripts/run_card.py`, the card worktree's git directory
  (`git rev-parse --git-dir`) holds the lock `delix-run.lock` and the log `delix-run.jsonl`, the session's full stream
  with tool output; both stay out of commits and pushes and go with the worktree.
- In your home directory:
```

**E6** README.md, lines 228–229. Find ``\`${TMPDIR:-/tmp}/delix-verify-<name>/\`, and the issue or comment body⏎  that`` → Replace ``\`${TMPDIR:-/tmp}/delix-verify-<name>/\`; the fix round prompt of a card⏎  started in a terminal, a file the lead writes under \`${TMPDIR:-/tmp}\` for \`scripts/run_card.py\`; and the issue or⏎  comment body that``.

**E7** README.md, lines 237–238. Find ``headless implementer sessions with \`claude -p\`⏎  (\`/delixcrew:dispatch\`, and a fix round in \`/delixcrew:review\`).`` → Replace ``headless implementer sessions with \`claude -p\`,⏎  which the lead starts in a terminal through \`scripts/run_card.py\` after your yes in chat (\`/delixcrew:dispatch\`,⏎  and a fix round in \`/delixcrew:review\`).``

**E8** README.md, lines 442–443. Find ``In a terminal (\`claude -p\`, \`claude -w\`)⏎the flow is as before: the skills write \`Lead check: skipped (terminal)\`, and nothing is archived or pinned (K575).`` → Replace:
```text
In a terminal or an IDE extension the
skills write `Lead check: skipped (terminal)` and nothing is archived or pinned; after your yes in chat the lead starts
Tier 1–2 cards itself in the background with `scripts/run_card.py` and reads each result when the card ends, and Tier 3
cards run in an interactive session that you open (K575, K690).
```

**E9** README.md, after line 445. Find `documentation and was not⏎measured (K574).` → Replace: the same text, then a blank line, then:
```text
The card launcher `scripts/run_card.py` allows one card session per worktree through a lock in the worktree's git
directory; a `claude -p` that you or the lead run by hand skips the lock (K702). Its tier check reads `STATE.json` and
is a skill guard, not a security boundary. `--max-budget-usd` does not limit the first turn: Claude Code checks the
limit after a turn (measured with 2.1.334: with 0.07 USD the first turn cost 0.35 USD and the run then stopped with
`error_max_budget_usd`; K694). That the lead wakes up when the card ends was measured only in Claude Desktop, not in an
IDE extension or a plain terminal. Variables whose name starts with `CLAUDE` do not reach the card session, except
`CLAUDE_CONFIG_DIR` (K695, K708): give a provider setting in the `env` block of `settings.json` in your settings folder.
```

**E10** README.tr.md, line 218. Find ``\`.delix/evidence/\` ve \`gitleaks\` yoksa \`.delix/warnings.log\`.`` → Replace: the same text, then a line break, then:
```text
  Lead bir kartı terminalde `scripts/run_card.py` ile başlattığında kart worktree'sinin git dizini
  (`git rev-parse --git-dir`) kilidi `delix-run.lock`'u ve logu `delix-run.jsonl`'ı (oturumun araç çıktıları dahil
  tam akışı) tutar; ikisi de commit'e ve push'a girmez, worktree ile birlikte gider.
```

**E11** README.tr.md, lines 225–226. Find ``\`${TMPDIR:-/tmp}/delix-verify-<ad>/\` ve \`feedback.py send\` ile⏎  \`triage.py apply\`'ın`` → Replace ``\`${TMPDIR:-/tmp}/delix-verify-<ad>/\`; terminalde başlatılan bir kartın⏎  düzeltme turu istemi, lead'in \`scripts/run_card.py\` için \`${TMPDIR:-/tmp}\` altına yazdığı bir dosya; ve⏎  \`feedback.py send\` ile \`triage.py apply\`'ın``.

**E12** README.tr.md, lines 234–235. Find ``\`claude -p\` ile başsız uygulayıcı oturumları⏎  (\`/delixcrew:dispatch\` ve \`/delixcrew:review\`'daki düzeltme turu).`` → Replace ``\`claude -p\` ile başsız uygulayıcı oturumları;⏎  lead bunları terminalde sohbetteki evet'inizden sonra \`scripts/run_card.py\` ile başlatır (\`/delixcrew:dispatch\` ve⏎  \`/delixcrew:review\`'daki düzeltme turu).``

**E13** README.tr.md, lines 439–440. Find ``Terminalde (\`claude -p\`, \`claude -w\`) akış⏎eskisi gibidir: skill'ler \`Lead check: skipped (terminal)\` yazar, hiçbir şey arşivlenmez ve sabitlenmez (K575).`` → Replace:
```text
Terminalde ve IDE eklentisinde skill'ler
`Lead check: skipped (terminal)` yazar, hiçbir şey arşivlenmez ve sabitlenmez; sohbetteki evet'inizden sonra lead
Tier 1–2 kartları `scripts/run_card.py` ile arka planda kendisi başlatır ve kart bitince sonucunu okur, Tier 3 kartlar
sizin açtığınız etkileşimli oturumda çalışır (K575, K690).
```

**E14** README.tr.md, after line 441. Find `uygulama belgesinden gelir, ölçülmedi (K574).` → Replace: the same text, then a blank line, then:
```text
Kart başlatıcısı `scripts/run_card.py` worktree'nin git dizinindeki bir kilitle worktree başına tek kart oturumuna izin
verir; sizin ya da lead'in elle çalıştırdığı bir `claude -p` kilidi atlar (K702). Tier denetimi `STATE.json`'u okur;
bir skill korumasıdır, güvenlik sınırı değildir. `--max-budget-usd` ilk turu sınırlamaz: Claude Code sınırı turdan
sonra denetler (2.1.334 ile ölçüldü: 0,07 USD sınırla ilk tur 0,35 USD tuttu, koşu sonra `error_max_budget_usd` ile
durdu; K694). Kart bitince lead'in uyandığı yalnız Claude Desktop'ta ölçüldü; IDE eklentisinde ve düz terminalde
ölçülmedi. Adı `CLAUDE` ile başlayan değişkenler kart oturumuna geçmez, `CLAUDE_CONFIG_DIR` dışında (K695, K708):
sağlayıcı ayarını ayar klasörünüzdeki `settings.json`'un `env` bloğunda verin.
```

**E15** `site/index.html:338`. Find `<td>Headless <code>claude -p</code> in a terminal</td><td>Headless <code>claude -p</code> in a terminal</td>` → Replace with two identical cells: `<td>Headless <code>claude -p</code>; in a terminal or an IDE extension the lead starts it with <code>scripts/run_card.py</code> after the user's yes in chat</td>`.
**E15-TR** `site/tr/index.html:338`. Find `<td>Terminalde headless <code>claude -p</code></td><td>Terminalde headless <code>claude -p</code></td>` → Replace with two identical cells: `<td>Headless <code>claude -p</code>; terminalde ve IDE eklentisinde lead, kullanıcının sohbetteki evet'inden sonra <code>scripts/run_card.py</code> ile başlatır</td>`.
**E16** both index pages, line 353. Find `skills/close/SKILL.md §3</p>` → Replace `skills/close/SKILL.md §3 · scripts/run_card.py</p>`.
**E17** `site/usage.html:95`. Find `Tier 1–2 cards open headless with <code>claude -p</code> in a terminal, Tier 3 cards in an interactive session.` → Replace `In a terminal or an IDE extension the lead starts Tier 1–2 cards itself after your yes in chat, headless with <code>scripts/run_card.py</code> (<code>claude -p</code>), and reads each result when the card ends; Tier 3 cards run in an interactive session that you open.`
**E17-TR** `site/tr/usage.html:95`. Find `Tier 1–2 kartlar terminalde headless <code>claude -p</code> ile, Tier 3 kartlar etkileşimli bir oturumda açılır.` → Replace `Terminalde ve IDE eklentisinde lead, sohbetteki evet'inden sonra Tier 1–2 kartları <code>scripts/run_card.py</code> ile (<code>claude -p</code>) headless olarak kendisi başlatır ve kart bitince sonucunu okur; Tier 3 kartlar senin açtığın etkileşimli oturumda çalışır.`
**E18** both usage pages, line 104. Find `templates/single-session.md</p>` → Replace `templates/single-session.md · scripts/run_card.py</p>`.
**E19** `site/usage.html:230`. Find `In a terminal (<code>claude -p</code>, <code>claude -w</code>) the flow is as before: the skills write <code>Lead check: skipped (terminal)</code>, and nothing is archived or pinned.` → Replace `In a terminal or an IDE extension the skills write <code>Lead check: skipped (terminal)</code> and nothing is archived or pinned; after your yes in chat the lead starts Tier 1–2 cards itself in the background with <code>scripts/run_card.py</code> and reads each result when the card ends, and Tier 3 cards run in an interactive session that you open.`
**E19-TR** `site/tr/usage.html:230`. Find `Terminalde (<code>claude -p</code>, <code>claude -w</code>) akış eskisi gibidir: skill'ler <code>Lead check: skipped (terminal)</code> yazar, hiçbir şey arşivlenmez ve sabitlenmez.` → Replace `Terminalde ve IDE eklentisinde skill'ler <code>Lead check: skipped (terminal)</code> yazar, hiçbir şey arşivlenmez ve sabitlenmez; sohbetteki evet'inden sonra lead Tier 1–2 kartları <code>scripts/run_card.py</code> ile arka planda kendisi başlatır ve kart bitince sonucunu okur, Tier 3 kartlar senin açtığın etkileşimli oturumda çalışır.` (`site/tr/usage.html` addresses the reader as "sen"; the TR README stays formal.)
**E20** both usage pages, line 249. Find `skills/lead/SKILL.md</p>` → Replace `skills/lead/SKILL.md · scripts/run_card.py</p>`.

**E21** `tests/lead_flow_tests.sh`. Insert after line 96 (33 lines; the first is blank). The file stays ASCII: each `\uXXXX` below is written as those six characters, and Python reads it as the character:
```python

# T098, Spec J REQ-6: dispatch step 4 in a terminal and the review fix round start scripts/run_card.py.
has(D, "scripts/run_card.py")
has(D, "run_in_background: true")
has(D, "after the user's yes in this chat")
has(D, "worktree add .claude/worktrees/delix-T<nnn> -b worktree-delix-T<nnn> <default_branch>")
has(D, "never run a second `worktree add`")
has(D, "`cards.<T>.session_id` stays `null` in a terminal")
has(D, "`cards.<T>.cost_usd`")
has(D, "Never start an `in_progress` card again without the user's yes in this chat")
has(D, "Every card record also gets `tier`, the card's tier as the integer 1, 2 or 3")
has(R, "scripts/run_card.py")
has(R, "`run_card.py` exits 4")
has(R, "covers the fix rounds up to `max_review_rounds`")
has(R, "set `STATE.json.cards.<T>.tier` to 3")
has(R, "${TMPDIR:-/tmp}")

# Spec J REQ-7: the lead's shell stays in the main checkout; a `( cd ... )` subshell is allowed.
import re
for p in (D, R):
    lacks(p, "cwd = worktree")
    lacks(p, "run `cd` +")
    lacks(p, "claude -p --worktree")
    top = [s for s in re.findall(r"`([^`]*)`", text(p)) if s.lstrip().startswith("cd ")]
    report(not top, "%s has %d (want 0) backtick commands starting with cd" % (p, len(top)))

# Spec J REQ-8: the K575 sentence names the launcher; the old "as before" sentence is gone (EN and TR).
has("README.md", "the lead starts Tier 1\u20132 cards itself in the background with `scripts/run_card.py`")
has("README.tr.md", "lead Tier 1\u20132 kartlar\u0131 `scripts/run_card.py` ile arka planda kendisi ba\u015flat\u0131r")
for p in ("README.md", "site/usage.html"):
    lacks(p, "the flow is as before")
for p in ("README.tr.md", "site/tr/usage.html"):
    lacks(p, "ak\u0131\u015f eskisi gibidir")
```

## Steps
1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `git diff --quiet 5e51df2257180b19732f5642a8cc79aaf2e7fd13 HEAD -- <the 9 Files>` → exit 0;
   - `grep -cF` of each single-line Find → `1`;
   - `bash tests/lead_flow_tests.sh` → 47 ✔, `ALL PASSED`.
2. **Red.** Apply E21 and run `bash tests/lead_flow_tests.sh` → **51 ✔ / 24 ✘**, `FAILED`, exit 1. On the base, the four REQ-7 checks that already pass are: D lacks `cwd = worktree`, and R lacks ``run `cd` +``, lacks `claude -p --worktree`, and has no top-level `cd` span. Any other count: stop with `NEEDS_CONTEXT`. Do not end your turn between Steps 2 and 4.
3. **Edit.** Apply E1–E20.
4. **Green.**
   - `bash tests/lead_flow_tests.sh` → **75 ✔**, `ALL PASSED`;
   - `bash tests/site_tests.sh` → exit 0, 23 ✔, 0 ✘;
   - `bash tests/lead_skill_tests.sh` → 16 `ok`, `ALL PASSED`;
   - `bash tests/ledger_tests.sh` and `bash tests/gate_followup_tests.sh` → `ALL PASSED`.
5. **Full suite.** Before every full suite run, `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` must print nothing, whatever project that gate belongs to, because the timing tests are sensitive to load (I050); if it prints a process, wait until it ends and say so in the report. Run it in the background and wait inside this turn → exit 0, 31 files, or 32 when `tests/run_card_tests.sh` is in your worktree's base.
6. **Pages.** Open the four pages and read the changed places. Without a browser, write "pages not rendered" in the report.
7. **Evidence, commit, PR.**
   - `.delix/evidence/verification.txt`, one block per command;
   - `git add` with the 9 paths by name;
   - `git commit -m "T098: dispatch ve review terminal dalı run_card.py ile, README ve site (Spec J)"`;
   - `git push origin <branch>`;
   - `.delix/pr-body.md` with `## How I tested`;
   - `gh pr create --title "<subject>" --body-file .delix/pr-body.md`.

## Verification command → expected output
- The Step 4 commands → the counts given there.
- ``grep -cF '`cd <worktree>' skills/dispatch/SKILL.md skills/review/SKILL.md`` → `0` and `0` (the pattern starts with a plain backtick; a `grep -c` with no match exits 1).
- `LC_ALL=C grep -c '[^ -~]' tests/lead_flow_tests.sh` → `0` (ASCII; the grep exits 1 when it finds nothing).
- `grep -cF 'claude -p --worktree' skills/dispatch/SKILL.md` → `0`.
- `git diff --numstat origin/main...HEAD -- tests/lead_flow_tests.sh` → `33 0`. The 9 Files and nothing else appear in `--name-only`.
- Added `.md` prose lines are at most 120 characters (python3 `len()`), with no trailing space and no Cc/Cf character.

## Review Focus
- Every new sentence follows REQ-6 to REQ-8 and §4 and claims nothing the spec does not say. In particular, "measured" stays limited to §7 :161-164.
- English and Turkish say the same. Each changed site section names `scripts/run_card.py` in its Source / Kaynak line.
- The desktop path (dispatch §4 `start_session`, Next card, review session_id) is byte-identical.
- No backtick span starts with `cd `. The only `cd` left is inside the user's `( … )` subshell in E4.

## Don'ts
- Touch nothing outside Files. In particular, do not touch: scripts/** (T097 owns run_card.py), skills/start/SKILL.md (see Finding 5), skills/close/SKILL.md, hooks/**, .claude-plugin/**, CHANGELOG.md, docs/** (docs/delix/** and docs/spec/** too), and every other test file. In lead_flow_tests.sh, add only E21.
- No version, no `data-version` and no CHANGELOG change. Change no existing check. If a test looks wrong, stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (at most 1K tokens):
- the status token;
- the baseline, red, green and full suite results, with the evidence file;
- the `**PR:**` line and the branch;
- every hook denial and your assumptions.

Do not write STATE.json. Read only this card and spec §3.

## Review findings (filled by the lead)
- Round 1 (`cc912be`, PR #128): the Stop gate gave `[exit 0]` twice on its second turn (the first turn was red only on
  load-sensitive timing checks, I050); CI `test` and `check` pass; the nine files equal the lead's prototype (sha256
  prefixes and numstat as in the box). qa: ACCEPT (0 P0, 0 P1, 0 P2). security: FIX, one Low; the maintainer chose to
  fix it in this card (K720).
- **[fix, K720] The fix round prompt file has no unique name or mode.** `skills/review/SKILL.md:79` asks only for "a new
  file under `${TMPDIR:-/tmp}`". Where `TMPDIR` is unset (the shared `/tmp` of a multi-user host), another local user
  can create that name first, writable by them, and change the prompt before `run_card.py` reads it; the prompt starts
  an auto mode session. On macOS `$TMPDIR` is a per-user folder.
- Fix text (three files, nothing else changes; all lines stay within 120 characters):
  - `skills/review/SKILL.md`: the two lines
    `  in the main checkout). Its prompt file is a new file under `${TMPDIR:-/tmp}`, never in the main checkout or a git`
    and `  directory (K705): the dispatch file + `Fix round n: the card is already implemented and committed (<sha>); fix only`
    become the three lines
    ```text
      in the main checkout). Its prompt file is the new file that `mktemp "${TMPDIR:-/tmp}/delix-fix-T<nnn>.XXXXXX"`
      creates (a unique name, mode 0600), never in the main checkout or a git directory (K705): the dispatch file +
      `Fix round n: the card is already implemented and committed (<sha>); fix only
    ```
  - `README.md`: the two lines from `  started in a terminal, a file the lead writes under` to `deleted after the call.`
    become
    ```text
      started in a terminal, a file the lead creates with `mktemp` under `${TMPDIR:-/tmp}` for `scripts/run_card.py`; and
      the issue or comment body that `feedback.py send` and `triage.py apply` hand to `gh`, deleted after the call.
    ```
  - `README.tr.md`: the two lines from `  düzeltme turu istemi, lead'in` to `çağrıdan sonra silinir.` become
    ```text
      düzeltme turu istemi, lead'in `scripts/run_card.py` için `${TMPDIR:-/tmp}` altında `mktemp` ile oluşturduğu bir
      dosya; ve `feedback.py send` ile `triage.py apply`'ın `gh`'ye verdiği issue ya da yorum gövdesi; çağrıdan sonra
      silinir.
    ```
- Expected (lead prototype on `cc912be`): numstat `3 2 skills/review/SKILL.md`, `2 2 README.md`, `3 2 README.tr.md`
  against `cc912be` (the other six files unchanged); `lead_flow_tests.sh` 75 ✔ ALL PASSED; `site_tests.sh` 23 ✔, 0 ✘;
  `lead_skill_tests.sh` ALL PASSED. sha256 prefixes after the fix: `skills/review/SKILL.md` `727b8e5de04c`,
  `README.md` `22189d39a0f9`, `README.tr.md` `393c5a6f156b`. The site pages do not name the prompt file and do not
  change.
