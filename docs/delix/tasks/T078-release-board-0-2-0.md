# T078 — Release delix-board 0.2.0: version, three CHANGELOG items, doc alignment (Spec H)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T078 | S | 3 | devops | 45 | open |

**🔐 Approved:** 2026-12-02 tahircengiz

> 🔐 Tier 3: `plugins/delix-board/.claude-plugin/plugin.json` is a protected path (`plugins/*/.claude-plugin/**`,
> `docs/delix/delix.json:17`). After the maintainer's item-specific yes in chat, the lead adds the dated 🔐 Approved line
> here and commits and pushes it to main before the session. Base: main `d2fd5b5292389e3514aafd68ec1c54f801fac665`;
> T074 #103 (`00785b4`), T076 #107 (`33ca45f`) and T075 #109 (`c1c8d8c`) are merged. If any placeholder is in this
> card, stop with `NEEDS_CONTEXT`.

**Goal (1 sentence):** Ship Spec H as delix-board **0.2.0** with its manifest version, the pane spec's two version lines, three CHANGELOG items under `## Unreleased`, and three doc alignments (intake I046's sentence, "başka dosya yolu" in §5, the `project` fallback). · **Spec:** `docs/delix/specs/H-board-ci-status.md` §2 (last bullet), §6, §7 DoD, REQ-6, K493, K511, K518, K520, K554, K555; STATUS §19 K563, K564.

## Files (base `d2fd5b5`; these four only)
- Modify 🔐: `plugins/delix-board/.claude-plugin/plugin.json` (A1, line 4)
- Modify: `docs/spec/delix-board.md` (A2 line 3, A3 line 268, A4 line 102, A5 line 106, A6 line 108, A7 line 247)
- Modify: `plugins/delix-board/README.md` (A8 line 74, A9 line 79)
- Modify: `CHANGELOG.md` (A10, insert after line 13)
- Test: none new (version and prose only; no behaviour changes).

## Interfaces
- Consumed: the merged behaviour as the plugin README (lines 62–110) and the pane spec (§5, §6, §8) describe it; code facts `plugins/delix-board/hooks/gate.ts:44-45`, `register.tsx:57`, `data.ts:76-79,183-184`, `views.tsx:409`; `README.md:479-480`, `README.tr.md:483`, `site/usage.html:229`, `site/tr/usage.html:229` (T075's `githubChecks` sentence).
- Produced: delix-board version `0.2.0`; a GitHub install updates because the version changes (`.claude-plugin/marketplace.json:6`).

## Lead decisions
- **D1 · Version (K493, K563):** delix-board `0.1.7` → `0.2.0`, H alone. The root `.claude-plugin/plugin.json` stays `0.8.0` (K564), so no site file and no `data-version` mark changes.
- **D2 · Pane spec version (T053 D7 pattern):** lines 3 and 268 follow the manifest.
- **D3 · CHANGELOG (K511, K564):** three items after the T070 item; the T070 item and the heading stay byte for byte. Only the T075 item carries 🔐 (U+1F510 with no variation selector, as on line 43). Sources:
  - item 1: README:55, 66-74 and spec §5:90-102;
  - item 2: README:76-90 and spec §5:103-118, §8:245-250;
  - item 3: README:92-110, README.md:479-480, README.tr.md:483 and both usage pages, line 229.
  - K520 appears only as the rule (K554).
- **D4 · I046 (K555, K518):** a gate command with a line break gives state `none` (`gate.ts:44-45`), and `none` shows nowhere (`views.tsx:409`). One sentence goes in the README and one in spec §5.
- **D5 · §5 wording:** "dosya yolu" becomes "başka dosya yolu", as §8:248 and README:81 already say.
- **D6 · `project` fallback:** `register.tsx:57` uses `common_dir ?? top`. It goes in README:79, spec §5:106 and §8:247.
- **D7 · After the merge:** no tag (the root version is unchanged) and no Stop gate approval step (`docs/delix/delix.json` is unchanged).
- **D8 · Tracked run (K525):** Step 4 gives the lead a card-worktree run to see in its band. It runs in the foreground: a background run would leave the turn free to end, and the Stop gate would then start a second full run beside it.

## Edit anchors (base `d2fd5b5`)
- Use the Edit tool for every anchor; `plugin.json` must use it, because the hook denies shell writes to protected paths.
- Each Find occurs once in its file and is the Edit tool's `old_string`; the Replace is `new_string`.
- No Find or Replace starts or ends with a space. Inside a block, a line that starts with two spaces keeps them.

**A1** `plugins/delix-board/.claude-plugin/plugin.json` line 4 (current: `  "version": "0.1.7",`). Find `"version": "0.1.7"` → Replace `"version": "0.2.0"`.

**A2** `docs/spec/delix-board.md` line 3 (current: `Tarih: 2026-11-02 · Durum: **onaylandı** (2026-11-02, "Onayla, kodla") · Sürüm: delix-board 0.1.7 (ilk onay 0.1.1;`). Find `Sürüm: delix-board 0.1.7` → Replace `Sürüm: delix-board 0.2.0`.

**A3** `docs/spec/delix-board.md` line 268 (current: `  .claude-plugin/plugin.json      name delix-board, version 0.1.7, types ./types/index.d.ts, userConfig.extraPatterns`). Find `name delix-board, version 0.1.7,` → Replace `name delix-board, version 0.2.0,`.

**A4** `docs/spec/delix-board.md` line 102 (current: `  kapı sürüyor sayılmaz, yarım kaldı görünür (K520).`). Find:
```text
kapı sürüyor sayılmaz, yarım kaldı görünür (K520).
```
Replace (2 lines):
```text
kapı sürüyor sayılmaz, yarım kaldı görünür (K520). Kapı komutlarından biri (`test_command` ya da bir `extra_checks`
  girdisi) satır sonu içeriyorsa o worktree'nin yerel kapı satırı yoktur (K518).
```

**A5** `docs/spec/delix-board.md` line 106 (current: ``  yeni git çağrısı yok, K528), `where` oturumun kartı, yoksa klasör adı; `runs` en çok 5 koşu, her biri yalnız``). Find:
```text
yeni git çağrısı yok, K528), `where` oturumun kartı, yoksa klasör adı;
```
Replace (2 lines):
```text
yeni git çağrısı yok, K528), `git rev-parse --git-common-dir` bir şey vermezse oturumun kendi checkout'unun
  mutlak yolu; `where` oturumun kartı, yoksa klasör adı;
```

**A6** `docs/spec/delix-board.md` line 108 (current: ``  çünkü `extraPatterns` etiketi komut metninin kendisidir; komut metni, çıktı ve dosya yolu yazılmaz. Anahtar``). Find `komut metni, çıktı ve dosya yolu yazılmaz.` → Replace `komut metni, çıktı ve başka dosya yolu yazılmaz.`

**A7** `docs/spec/delix-board.md` line 247 (current: ``  sayı ve zamanların yanında projenin git common dir mutlak yolunu (`project`) ve kart kimliğini ya da klasör adını``). Find:
```text
mutlak yolunu (`project`) ve kart kimliğini ya da klasör adını
```
Replace (2 lines):
```text
mutlak yolunu (`project`; o yoksa oturumun checkout'unun
  mutlak yolunu) ve kart kimliğini ya da klasör adını
```

**A8** `plugins/delix-board/README.md` line 74 (current: `stalled, not running.`). Find `stalled, not running.` → Replace (2 lines):
```text
stalled, not running.
A worktree whose gate command (`test_command` or an `extra_checks` entry) holds a line break gets no local gate line.
```

**A9** `plugins/delix-board/README.md` line 79 (current: `of the project's git directory, the card id or folder name, and per run the label, the start time, the pass and`). Find:
```text
of the project's git directory, the card id or folder name,
```
Replace (2 lines):
```text
of the project's git directory (or, when `git rev-parse --git-common-dir` gives nothing, of the session's own
checkout), the card id or folder name,
```

**A10** `CHANGELOG.md`, insert 29 lines after line 13 (current line 13: ``  file has no `default_branch`. The usage page's Troubleshooting has an item for an implementer blocked by that deny.``). Find `Troubleshooting has an item for an implementer blocked by that deny.`. Replace it with the same text, a newline, then:
```text
- **delix-board 0.2.0 shows each card worktree's local Stop gate** (K490, K495, K505, K506, K518; #103): the board
  reads the delixcrew Stop gate's `.delix/test-result.txt` and the command list in the worktree's
  `docs/delix/delix.json`, and runs nothing. Bekleme lists each gate under Yerel kapılar (local gates) as running,
  passed, failed, stalled or not run (its commands are not approved). The band shows a running gate after the
  session's own run and before pending gates, as `T074 · yerel kapı 3:12`, and in a card worktree's own session
  only that card; a toast says when a gate seen running ends. A gate result dated more than 60 seconds in the
  future is not a running gate (K520; #109). A worktree whose gate command holds a line break gets no local gate
  line. The line is informational: the Stop gate still decides whether the card can close.
- **delix-board 0.2.0 shows the running Bash runs of the project's other sessions** (K521–K526, K529; #107): in a
  delix project each session writes its running Bash runs, not subagents, to one key of the plugin's store (a JSON
  file under your Claude Code configuration directory, mode 0600), `runs-1:<session id>`: the absolute path of the
  project's git directory (or, when git gives none, of the session's checkout), the card id or folder name, and
  per run the label, the start time, the pass and fail counts and the expected duration. A pattern of your own is
  written as `özel desen`; no command text, output or other file path is written. The project's other sessions
  (the main checkout and its worktrees) list these runs in Bekleme under Diğer oturumlar, and the band of a session
  that is not a card worktree's shows the newest after a running local gate, as `T076 · run_all.sh 0:42`. An entry
  older than 60 seconds is not shown, another session's run brings no toast and no history, and the line is
  informational. When the store cannot be read, no run history is written.
- **delix-board 0.2.0 can show GitHub CI for the open cards' pull requests** (🔐 K498, K503, K507, K508; #109): the
  new `githubChecks` option is off by default and read once when a session starts; only `true` turns it on, and a
  change applies after a restart. Off, the board runs no `gh` and does not read the repository id. On, it reads
  `remote.origin.url` from the shared git config file without includes and accepts only a github.com remote.
  Every 60 seconds it runs the read-only `gh pr checks <n> -R github.com/<owner>/<name> --json name,bucket,workflow`
  without a shell, from `/`, for at most 10 pull requests of open cards, with your own `gh` login, and reads no token.
  The band shows a failed check before a running one (`T075 · CI kaldı: test`, `T075 · CI 2/3 · 1 sürüyor`), Bekleme
  lists every result under GitHub CI, and a toast says once when a pull request's checks stop being pending. Check
  names are cut to 40 characters with control and format characters turned into spaces; the results are written
  to no file, store or log. README, README.tr and both usage pages say that delix-board runs `gh` only with the
  option on. The line is informational: merge decisions stay on GitHub.
```
The blank line 14 and `## 0.8.0 — 2026-11-24` follow unchanged. The middle dot is U+00B7 and the dash in `K521–K526` is U+2013, as elsewhere in the file. The longest added line is 118 characters.

## Global Constraints (verbatim)
- Spec §2: "delix-board sürüm artışı ve H'nin CHANGELOG maddesi: G ve H için ortak 🔐 sürüm kartı, ikisi kapandıktan sonra (K493, K511)." K493: "G kapı 1'de onaylanmazsa H beklemez." K563: "Sürüm kartı G'yi beklemez: delix-board 0.2.0 H ile tek başına çıkar … Spec G'nin, onaylı Spec I'nin ve §20.5'in sürüm maddeleri sonraki sürüm kartına kalır."
- K564: "Kök `plugin.json` 0.8.0 kalır … sitenin `data-version` işaretleri değişmez. CHANGELOG maddeleri `## Unreleased` altında delix-board 0.2.0'ı adıyla anar (0.7.1'deki "(0.1.7)" emsali)."
- K554: "K520 kartta, kodda, belgelerde, commit'te ve PR gövdesinde yalnız kural olarak ("60 sn'den fazla ileri tarihli mtime süren kapı değildir") ve testiyle geçer".
- K555: "I046 `needs-info` kalır; cümlesi sürüm kartının belge hizalamasına not edildi".
- §7: "`claude plugin test plugins/delix-board` yeşil, `claude plugin validate plugins/delix-board` hatasız"; "`for t in tests/*_tests.sh; do bash "$t" || exit 1; done` ve `claude plugin validate .` yeşil"; "PR gövdesinde "How I tested"".
- Text: added lines are at most 120 characters, with no trailing space and no raw control or format character (write any such character as `\uXXXX`). The public repository gets no folder name, user path, host or personal data. No visual change, so no DESIGN.md rule applies.

## Steps
1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `git diff --quiet d2fd5b5292389e3514aafd68ec1c54f801fac665 HEAD -- CHANGELOG.md docs/spec/delix-board.md plugins/delix-board/README.md plugins/delix-board/.claude-plugin/plugin.json` → exit 0;
   - `grep -cF '<Find>' <file>` → `1` for each Find of A1–A10;
   - `claude plugin test plugins/delix-board` → 102 pass, 0 fail, 4 files;
   - `bash tests/site_tests.sh` → 23 `✔`.
2. **Red.** On the base, `grep -cF 'gets no local gate line' plugins/delix-board/README.md` → `0` and `grep -cF 'delix-board 0.2.0' CHANGELOG.md` → `0`.
3. **Implement.** Apply A1–A10 with the Edit tool and nothing else.
4. **Tracked run for the lead (K525).** Run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done # upgrade_restore_drill` in the foreground, as one Bash call with the tool's `timeout` set to `600000` (it takes about 6–8 minutes; not `run_in_background`). Write its start and end time (UTC) and its exit code in the report. Its output is the evidence for Verification's first command. If a hook denies the comment form, run it without the comment and say so.
5. **Green.** Run the rest of Verification; do not run the full suite a second time (Step 4's run counts for it). Write the outputs, Step 4's included, to `.delix/evidence/verification.txt`, one block per command.
6. **Commit and open the PR**, each command in its own call:
   - `git add` with the 4 paths by name.
   - `git commit -m "T078: delix-board 0.2.0, CHANGELOG maddeleri ve belge hizalaması (Spec H; #103, #107, #109)"`
   - `git push -u origin HEAD`
   - Write `.delix/pr-body.md` with the Write tool. It holds `## How I tested` (commands and outputs) and `## Merge sonrası (kullanıcı, kendi terminali)`: `claude plugin marketplace update delixcrew`, then `claude plugin update delix-board@delixcrew`, then restart Claude; no tag, no Stop gate approval step.
   - `gh pr create --title "<commit subject>" --body-file .delix/pr-body.md`

## Verification command → expected output
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, 23 files, no `✘` (Step 4's run).
- `claude plugin validate .` → exit 0; `claude plugin validate plugins/delix-board` → passes. A warning the base also gives is fine; list it.
- `claude plugin test plugins/delix-board` → 102 pass, 0 fail, 4 files (unchanged).
- `bash tests/site_tests.sh` → exit 0, 23 `✔`, `version 0.8.0 (2 marks)` for each of the 4 pages, no `✘`.
- `python3 -c "import json; d=json.load(open('plugins/delix-board/.claude-plugin/plugin.json')); print(d['version'], sorted(d['userConfig']))"` → `0.2.0 ['extraPatterns', 'githubChecks']`; `grep -c '"version": "0.8.0"' .claude-plugin/plugin.json` → `1`.
- `grep -n '^## ' CHANGELOG.md | head -2` → `5:## Unreleased`, then `44:## 0.8.0 — 2026-11-24`.
- `grep -cF` checks:
  - `'delix-board 0.2.0' CHANGELOG.md` → `3`;
  - `'; #103):'`, `'; #107):'` and `'; #109):'` in CHANGELOG.md → `1` each;
  - `'line break' CHANGELOG.md` → `1`.
- `grep -cF` checks in `docs/spec/delix-board.md`:
  - `'Sürüm: delix-board 0.2.0'` → `1`; `'version 0.2.0,'` → `1`; `'0.1.7'` → `0`;
  - `'yerel kapı satırı yoktur (K518)'` → `1`; `'git rev-parse --git-common-dir'` → `2` (line 44 already has one);
  - `'ve dosya yolu'` → `0`; `'başka dosya yolu'` → `2`; `"o yoksa oturumun checkout'unun"` → `1`.
- `grep -cF` checks in `plugins/delix-board/README.md`:
  - `'gets no local gate line'` → `1`;
  - `'git rev-parse --git-common-dir'` → `1`;
  - `"of the session's own"` → `1`.
- `git diff --name-only origin/main...HEAD` → exactly the 4 Files paths.
- `git diff --numstat origin/main...HEAD` → exactly:
```text
29	0	CHANGELOG.md
9	6	docs/spec/delix-board.md
1	1	plugins/delix-board/.claude-plugin/plugin.json
3	1	plugins/delix-board/README.md
```
- `git diff -U0 origin/main...HEAD -- CHANGELOG.md docs/spec/delix-board.md plugins/delix-board/README.md | python3 -c "import sys; [print(len(l)-1, l[:50]) for l in sys.stdin.read().splitlines() if l.startswith('+') and not l.startswith('+++') and len(l) > 121]"` → no output. (Use python3, not awk, because awk counts bytes.)
- `git diff -U0 origin/main...HEAD | LC_ALL=C awk '/^\+/ && !/^\+\+\+/ && / $/'` → no output.
- `git diff -U0 origin/main...HEAD | python3 -c "import sys,unicodedata as u; print(sum(1 for l in sys.stdin.read().splitlines() if l.startswith('+') and not l.startswith('+++') for c in l if u.category(c) in ('Cc','Cf')))"` → `0`.

## Review Focus
- Only these change: the version, the two pane-spec version lines, the three items and the five sentences (A4–A9). Numstat must be exact, and the T070 item and older lines must be untouched.
- Check every CHANGELOG claim against its D3 source line. K520 must appear only as the rule. There must be no T077, Spec G or Spec I content, and no attack story.
- Check A4/A8 against `gate.ts:44-45`: only `\n` counts, within the first 20 commands, and `none` is hidden (`views.tsx:409`).
- Check A5/A7/A9 against `register.tsx:57`, `data.ts:183-184` and `data.ts:76-79`.
- Check that A6 matches §8:248 and README:81.
- The root version stays 0.8.0 and no site file changes.

## Don'ts
- Touch no path outside Files. In particular:
  - no `.ts` or `.tsx` file: `history-1` with a non-object value, the deny path at `register.tsx:146` and intake I050/I051 stay as they are;
  - not `README.md`, `README.tr.md`, `site/**` or the root `.claude-plugin/**`;
  - nothing under `docs/delix/**` (the lead writes STATE, STATUS and intake);
  - nothing under `tests/**`.
- Do not change the `## Unreleased` heading, the T070 item or any old CHANGELOG line, and do not rewrap.
- Add no item for T077, Spec G or Spec I (K563).
- No tag, no `gh release`, no push to main, no merge. Do not change `githubChecks` or any setting.
- Describe K520 only as the rule "a gate result dated more than 60 s in the future is not a running gate", in the commit message and the PR body too.
- If a Find is not unique, or a check differs after you re-check the anchor, stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (≤ 1K tokens) holds:
- the status token;
- the baseline and Verification outputs (also in `.delix/evidence/verification.txt`);
- Step 4's command, start and end time (UTC), exit code, and whether the comment form was denied;
- the `**PR:**` line and the branch;
- every hook denial, and your assumptions.

Do not write `STATE.json`. Read only this card and spec §2, §6, §7 and §9 (K493, K511, K518, K520–K529, K554, K555).

## Lead steps outside the card
1. **Before dispatch:** check origin/main and STATE `agents` for another lead; gate 1 🔐: the maintainer's item-specific
   yes in chat for T078; add the dated Approved line, commit the card and the STATE record (wave 45, `file`), and push
   before the session starts.
2. **Intake I046:** the decision needs the maintainer's consent in chat (for example `accept I046` with `work: T078`).
   Write nothing before that.
3. **Spec H §7 real-channel checks** while the session runs, with the copy the desktop app actually runs (the
   `directory` marketplace folder): the implementer session's band shows `T078 · yerel kapı …` while its Stop gate runs
   (screenshot); with `githubChecks` on and a session started after the change, the lead band shows T078's CI line
   (screenshot; T078 open with `pr` set); with the option off, no `gh pr checks` process across at least 2 rounds; the
   lead band shows `T078 · upgrade_restore_drill m:ss` from Step 4 (K525, screenshot); the real engine's class for a
   missing `gh` from its debug log (K552). K lines and STATUS §19.5.
4. **After the merge:** STATE `accepted`, close STATUS §19.5 and Spec H; the user runs the marketplace update and
   `claude plugin update delix-board@delixcrew`.

## Review findings (filled by the lead)
- Round 1 (2026-12-02, head `e3e618674f31299e476453ba2517d8218d4f4077`): deterministic gates green (Stop gate
  `[exit 0]` x2, three times; CI `check` and `test` passed after the GitHub Actions outage; the lead's run from
  `git archive e3e6186`: 102 pass 0 fail, both validates, site 23; the four files' sha256 equal the lead prototype).
  qa ACCEPT (P0 0, P1 0, P2 0). security 🔐 HUMAN_APPROVAL (no finding; protected path only). Tier 3 `/security-review`:
  no vulnerability. security's unsure note on the CHANGELOG store sentence: not a finding (K567). Real channel: K525
  holds only in a desktop session the maintainer has opened (K568, intake at close).
