# T090 — delix-board 0.2.1, CI toast after a failed check round, and doc alignment (I053, I055, I056)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T090 | S | 3 | backend | 52 | open |

**🔐 Approved:** 2026-12-02 tahircengiz

> 🔐 Tier 3: `plugins/delix-board/.claude-plugin/plugin.json` is a protected path (`plugins/*/.claude-plugin/**`, `docs/delix/delix.json:17`). After the maintainer's item-specific yes in chat, the lead adds a dated "🔐 Approved" line here, then commits and pushes it to main before the session starts. The maintainer confirmed D1 (0.2.1) with the same yes (K630). Base: main `a3db42bddcd3cac836715143e10f88f29c833991`. If this card holds any placeholder, stop with `NEEDS_CONTEXT`.

> **Lead prototype (2026-12-02, base `a3db42b`):** an independent applier applied A1–A27 to a scratch copy from this
> card's text. Every Find counted 1 before its edit. Step 2a gave 102 pass, 1 fail (C25: expected the toast, received `[]`);
> step 2b failed to load (`ciNext` not exported); step 3 and after A8–A27 gave 108 pass, 0 fail, 4 files. The numstat,
> greps, CHANGELOG headers, the long-line check (3 lines), no trailing space and Cc/Cf 0 are as in Verification.
> sha256 prefixes after A1–A27: `CHANGELOG.md` 6045eaae31ba, `docs/spec/delix-board.md` 03029c1849ed,
> `plugin.json` db54b1ac7f7a, `plugins/delix-board/README.md` 6b541ec23287, `ci.ts` f1908e3b9162, `data.ts` 5bf489495505,
> `register.tsx` 9462ed3a7516, `tests/ci.test.ts` 88834e03dd9d, `types/index.d.ts` 3f7f169bd988. If the card changes,
> the lead runs the prototype again.

**Goal (1 sentence):** A pull request that was pending gets its one result toast even after failed `gh` rounds (I055). The board README and pane spec state the desktop start-up limit (I053) and match the code on call count, hook and atom lists, gate history scope and the gate bar condition (I056). The work ships as delix-board 0.2.1. · **Source:** `docs/delix/intake.json` I053 (K568), I055 (H.close.1), I056 (H.close.2–5); no SPEC.

## Files (base `a3db42b`; these nine only)
- Modify 🔐: `plugins/delix-board/.claude-plugin/plugin.json` (A8, line 4)
- Modify: `plugins/delix-board/hooks/ci.ts` (A4, before line 123)
- Modify: `plugins/delix-board/hooks/register.tsx` (A5 line 10, A6 lines 124–126)
- Modify: `plugins/delix-board/hooks/data.ts` (A27, line 173; a comment only)
- Modify: `plugins/delix-board/types/index.d.ts` (A7 lines 190–191)
- Test: `plugins/delix-board/tests/ci.test.ts` (A1 after line 709, A2 lines 16–17, A3); new tests only
- Modify: `plugins/delix-board/README.md` (A9 lines 70–72, A10 line 85, A11 line 109, A12 lines 119–120)
- Modify: `docs/spec/delix-board.md` (A13–A24, A26)
- Modify: `CHANGELOG.md` (A25, after line 42)

## Interfaces
- **Produced:** `export function ciNext(t: CiTarget, row: CiRow | undefined, checks: CiSummary | null, now: number): { row: CiRow; toast: string | null }` in `ci.ts`; `CiRow = { pr: string; at: number; checks: CiSummary | null; last?: CiSummary }`; delix-board `0.2.1`.
- **Consumed, unchanged:**
  - `ciToast` (`ci.ts:118-121`), `ciDue` (`ci.ts:65-73`), `ciText` (`ci.ts:109-115`), `CiTarget` (`ci.ts:24`);
  - the test helpers `ciWorld`, `diskOf`, `DEFAULT`, `checks`, `out`, `sum`, `start`, `bekleme`, `T`, `NOW`, `ON` (`plugins/delix-board/tests/ci.test.ts:45-246`).

## Lead decisions
- **D1 · Version (K630, the maintainer confirmed it on 2026-12-02):** delix-board goes from `0.2.0` to `0.2.1`: a bug fix and doc alignment, no new feature. The root `.claude-plugin/plugin.json:4` stays `0.8.0`, so no site file or `data-version` mark changes (CLAUDE.md site rule: the site follows the root version).
- **D2 · Pane spec version lines:** lines 3 and 271 follow the manifest (T078 D2).
- **D3 · I055 design (K632):**
  - `ciNext` is pure. When the row exists and has the same PR, `before = row.checks ?? row.last ?? null`.
  - A null answer stores `last: before` (only when `before` is not null). The row's `checks` stays null, so `CI ?` still shows (`ci.ts:110`).
  - The toast comes from the unchanged `ciToast(t.id, before, checks)`.
  - A different PR starts with no memory. `register.tsx:118` already drops such rows; `ciNext` checks the PR itself as well.
  - Why `last` and not a boolean flag: a flag would need a fake pending summary or a change to `ciToast`. With `last`, `ciToast` and C6 stay as they are.
  - Facts read: `register.tsx:122-127` and `ci.ts:118-121`. Today `before` is null after a failed round, so no toast comes.
- **D4 · Shape (K632):**
  - `CiRow` gets an optional `last`.
  - The atom key `ci` and shape `ci-1` (`register.tsx:27`) stay the same.
  - Rule: a field added to a stored shape is optional, and its absence keeps the old meaning. Any change that makes an old value invalid, or makes it read differently, raises the shape key (as `snapshot-6` → `snapshot-7`, K513).
  - An old row without `last` reads as "nothing kept", which is today's behaviour. `last` stays in session memory like the rest of `ci` (README:110-111).
- **D5 · `ciDue` unchanged:** a null row is asked again after 5 minutes (`ci.ts:70`; C5 asserts it at `tests/ci.test.ts:360`). So the toast comes at the next successful round.
- **D6 · I053 facts:**
  - The board starts in `activate` only. That happens at `session.start` when `isInteractive` is set or a surface is attached (`register.tsx:183`), or at `session.attach` (`:187-190`).
  - Before that: `tool.call` passes through (`:208`), so a run that started earlier is never tracked. No timers run (`:146-149`), and the band passes through (`:325`).
  - The pane opens in `activate` (`:150`).
  - K568 is the real-channel record (STATUS.md:1159-1162).
- **D7 · I056(a):**
  - Every look makes four repository calls: `data.ts:183,185,192,196`.
  - The origin read is added only when `githubChecks` is on and the common dir is known, and it runs in `list[0]`, the main checkout: `data.ts:190`.
  - Each worktree adds at most 3 calls: `data.ts:204,209,213`. Total: 4 + 3N, or 5 + 3N with the option on.
  - Once at start: `data.ts:77`.
  - `gh`: `ci.ts:7-8,10,77`, `register.tsx:98`; the first 5 failed names: `ci.ts:12,98`.
  - README:23 and :96 and spec §8:236-245 are already right, so only §4:62 and the source table change.
- **D8 · I056(b):**
  - The hooks registered: `session.start` :177, `session.attach` :187, `command.run` :193, `tool.call` :207 and :261, `session.append` :309, `session.end` :314, `ui.render` :319 and :324. Spec 274 lacks `session.attach` and `session.end`.
  - The atoms: nine keys at `types/index.d.ts:196-204`; six of them are Shaped (`register.tsx:19-27`). Spec 286 lists four.
- **D9 · I056(c):**
  - In a card session, `ended` holds only `selfCard` (`wait.ts:152`). Both the toast (:158) and the `stop-gate:` history (:159-163) come from `ended`.
  - Spec §5:100 names only the band and the toast; README:71 names only the band.
- **D10 · I056(d):**
  - The bar needs two things (`views.tsx:778`):
    - `startedAt`: this run's start, seen while the file had 0 bytes (`gate.ts:87`);
    - `expectedMs`: from `stop-gate:<id>`, read when the gate turns running (`wait.ts:149-150`) and written only by a passed run whose start was known (`wait.ts:159-163`).
  - README:70-71 and spec §6:193 name only the earlier run.
- **D11:** README:109 and spec §5:138 say that one toast also comes across failed rounds.
- **D12 · CHANGELOG (K634):** one item after the last 0.2.0 item, in the same style. The refs are the three intake ids: they are the source of this work and name what the item covers.
- **D13 · After the merge:** no tag (the root version does not change) and no Stop gate approval step (`docs/delix/delix.json` does not change).
- **D14 · Neighbouring drift folded in (K633):** three lines say the same wrong thing as I053 and I056(a), so they change here too. README:119 says a headless session registers nothing, but `/delix-board` is registered in every session (`register.tsx:179-182`, spec §8:224-225): A12. Spec §10:295 starts the data flow only at `session.start` (`register.tsx:183,187-190`): A26. The `data.ts:173` comment counts 4 + 3N, while `data.ts:188-190` adds the fifth call: A27 (comment only).

## Edit anchors (base `a3db42b`)
- Use the Edit tool for every anchor; `plugin.json` must use it.
- Each Find occurs once in its file. Line numbers are base lines: find each anchor by its text.
- No Find or Replace starts or ends with a space; inside a block, leading spaces are kept.
- `·` is U+00B7, as already in these files.

**A1** `plugins/delix-board/tests/ci.test.ts` lines 708–709 (current: `  expect(gh()).toHaveLength(24)` / `})`). Find `expect(gh()).toHaveLength(24)\n})`. Replace it with the same text, a blank line, then:
```ts
test('C25 kayıp toast: pending, a failed gh round, then pass give one toast through the board, CI ? between (I055)', { ...ON, timeoutMs: 30_000 }, async ($, on) => {
  const t0 = T(13)
  let calls = 0
  const { gh, toasts, now } = ciWorld(on, {
    top: P,
    t0,
    disk: diskOf(DEFAULT, t0),
    gh: () => {
      calls += 1
      if (calls === 1) return checks([{ name: 'test', bucket: 'pending', workflow: 'ci' }], 8)
      if (calls === 2) return out('', 4)
      return checks([{ name: 'test', bucket: 'pass', workflow: 'ci' }])
    },
  })
  await start($, P, now)
  await now.advance(60_000)
  await now.advance(60_000)
  expect(gh()).toHaveLength(2)
  expect(toasts).toEqual([])
  await bekleme($, 'desktop', async ui => {
    expect(await ui.find({ type: 'Text', text: 'T075 · CI ?' })).toBeDefined()
  })
  await now.advance(240_000)
  expect(gh()).toHaveLength(2)
  await now.advance(60_000)
  expect(gh()).toHaveLength(3)
  expect(toasts).toEqual(['delix · T075 CI geçti (1/1)'])
  await bekleme($, 'desktop', async ui => {
    expect(await ui.find({ type: 'Text', text: 'T075 · CI geçti (1/1)' })).toBeDefined()
  })
  await now.advance(60_000)
  expect(toasts).toHaveLength(1)
})
```
**A2** `plugins/delix-board/tests/ci.test.ts` lines 16–17 (current: `  ciKind,` / `  ciTargets,`). Find `ciKind,\n  ciTargets,` → Replace `ciKind,\n  ciNext,\n  ciTargets,`.

**A3** `plugins/delix-board/tests/ci.test.ts` (after A1). Find `test('C25`. Replace it with the block below, a blank line, then `test('C25`:
```ts
const TARGET = { id: 'T075', pr: '103' }

test('C20 ciNext: pending, a failed round, then pass give one toast; the failed round still shows CI ? (I055)', () => {
  const a = ciNext(TARGET, undefined, sum(0, 0, 1), NOW)
  expect(a).toEqual({ row: { pr: '103', at: NOW, checks: sum(0, 0, 1) }, toast: null })
  const b = ciNext(TARGET, a.row, null, NOW + 60_000)
  expect(b.toast).toBeNull()
  expect(ciText('T075', b.row.checks)).toBe('T075 · CI ?')
  const c = ciNext(TARGET, b.row, sum(3, 0, 0), NOW + 360_000)
  expect(c).toEqual({ row: { pr: '103', at: NOW + 360_000, checks: sum(3, 0, 0) }, toast: 'delix · T075 CI geçti (3/3)' })
  expect(ciNext(TARGET, c.row, sum(3, 0, 0), NOW + 660_000).toast).toBeNull()
})

test('C21 ciNext: pending, two failed rounds, then a failed check give one toast (I055)', () => {
  const a = ciNext(TARGET, undefined, sum(1, 0, 2), NOW)
  const b = ciNext(TARGET, a.row, null, NOW + 60_000)
  const c = ciNext(TARGET, b.row, null, NOW + 360_000)
  expect([a.toast, b.toast, c.toast]).toEqual([null, null, null])
  expect(ciText('T075', c.row.checks)).toBe('T075 · CI ?')
  const d = ciNext(TARGET, c.row, sum(2, 1, 0, ['test']), NOW + 660_000)
  expect(d.toast).toBe('delix · T075 CI kaldı: test')
  expect(ciNext(TARGET, d.row, sum(2, 1, 0, ['test']), NOW + 960_000).toast).toBeNull()
})

test('C22 ciNext: pending then pass still give one toast (REQ-4)', () => {
  const a = ciNext(TARGET, undefined, sum(1, 0, 2), NOW)
  const b = ciNext(TARGET, a.row, sum(3, 0, 0), NOW + 60_000)
  expect([a.toast, b.toast]).toEqual([null, 'delix · T075 CI geçti (3/3)'])
  expect(ciNext(TARGET, b.row, sum(3, 0, 0), NOW + 360_000).toast).toBeNull()
})

test('C23 ciNext: no pending before a result gives no toast, failed rounds or not (I055)', () => {
  for (const result of [sum(3, 0, 0), sum(2, 1, 0, ['test'])]) {
    const a = ciNext(TARGET, undefined, result, NOW)
    const b = ciNext(TARGET, a.row, null, NOW + 300_000)
    const c = ciNext(TARGET, b.row, result, NOW + 600_000)
    expect([a.toast, b.toast, c.toast]).toEqual([null, null, null])
    expect(c.row).toEqual({ pr: '103', at: NOW + 600_000, checks: result })
  }
  const failed = ciNext(TARGET, undefined, null, NOW)
  expect(failed).toEqual({ row: { pr: '103', at: NOW, checks: null }, toast: null })
  expect(ciNext(TARGET, failed.row, sum(3, 0, 0), NOW + 300_000).toast).toBeNull()
})

test('C24 ciNext: another PR number starts empty and gives no toast (I055)', () => {
  const pending = ciNext(TARGET, undefined, sum(0, 0, 1), NOW).row
  const failed = ciNext(TARGET, pending, null, NOW + 60_000).row
  const other = { id: 'T075', pr: '104' }
  expect(ciNext(other, pending, sum(3, 0, 0), NOW + 60_000)).toEqual({ row: { pr: '104', at: NOW + 60_000, checks: sum(3, 0, 0) }, toast: null })
  expect(ciNext(other, failed, sum(3, 0, 0), NOW + 360_000).toast).toBeNull()
  expect(ciNext(other, failed, null, NOW + 360_000).row).toEqual({ pr: '104', at: NOW + 360_000, checks: null })
})
```
**A4** `plugins/delix-board/hooks/ci.ts` line 123 (current: ``/** The class of a rejected gh call: `enoent` when gh is not found, else `timeout`; never throws. */``). Find `/** The class of a rejected gh call:`. Replace it with the block below, a blank line, then the Find text:
```ts
/**
 * I055 (REQ-4): the row a round's answer leaves, and its toast. A failed round (null) still shows `CI ?` but keeps the
 * newest answer read before it in `last`, so pending, failed rounds, then a result give the one toast; a new PR starts empty.
 */
export function ciNext(t: CiTarget, row: CiRow | undefined, checks: CiSummary | null, now: number): { row: CiRow; toast: string | null } {
  const before = row !== undefined && row.pr === t.pr ? (row.checks ?? row.last ?? null) : null
  const next: CiRow = checks === null && before !== null ? { pr: t.pr, at: now, checks, last: before } : { pr: t.pr, at: now, checks }
  return { row: next, toast: ciToast(t.id, before, checks) }
}
```
**A5** `plugins/delix-board/hooks/register.tsx` line 10 (current: the `./ci` import). Find `ciDue, ciTargets, ciToast, parseChecks` → Replace `ciDue, ciNext, ciTargets, parseChecks`.

**A6** `plugins/delix-board/hooks/register.tsx` lines 124–126. Find:
```text
const toast = ciToast(t.id, rows[t.id]?.checks, checks)
      if (toast !== null) $.ui.toast(toast)
      rows[t.id] = { pr: t.pr, at: now, checks }
```
Replace:
```text
const step = ciNext(t, rows[t.id], checks, now)
      if (step.toast !== null) $.ui.toast(step.toast)
      rows[t.id] = step.row
```
**A7** `plugins/delix-board/types/index.d.ts` lines 190–191. Find:
```text
/** One card's last CI answer in this session: the PR asked, when, and its checks; null checks show `CI ?`. */
export type CiRow = { pr: string; at: number; checks: CiSummary | null }
```
Replace:
```text
/** One card's last CI answer in this session: the PR asked, when, and its checks; null checks show `CI ?`. After a failed round, `last` keeps the newest answer read before it (I055). */
export type CiRow = { pr: string; at: number; checks: CiSummary | null; last?: CiSummary }
```
**A8** `plugins/delix-board/.claude-plugin/plugin.json` line 4 (current: `  "version": "0.2.0",`). Find `"version": "0.2.0"` → Replace `"version": "0.2.1"`.

**A9** `plugins/delix-board/README.md` lines 70–72 (current: line 70 ends `, with a bar once the card`). Find:
```text
with a bar once the card
has a passed gate whose start was seen. In a card worktree's own session the band shows only that card. A toast says
when a gate seen running ends. The line is informational: the Stop gate still decides whether the card can close.
```
Replace:
```text
with a bar when the session
saw this run's start and an earlier passed run of the card, whose start was seen, left its duration. A toast says
when a gate seen running ends; a passed run whose start was seen leaves its duration for the next run's bar. In a
card worktree's own session the band and the toast follow only that card, and it writes only that card's duration.
The line is informational: the Stop gate still decides whether the card can close.
```
**A10** `plugins/delix-board/README.md` line 85 (current: ``seconds while one goes on, and deleted when none runs or the session ends (`/clear` too).``). Find ``deleted when none runs or the session ends (`/clear` too).``. Replace it with the same text, a newline, then `A desktop session nobody has opened yet shares nothing: the board has not started there (see Surfaces).`

**A11** `plugins/delix-board/README.md` line 109 (current: ``read). When a pull request's checks stop being pending, a toast says so once: `delix · T075 CI geçti (3/3)`.``). Find ``a toast says so once: `delix · T075 CI geçti (3/3)`.`` → Replace ``a toast says so once, even when\nrounds in between failed (`CI ?`): `delix · T075 CI geçti (3/3)`.``

**A12** `plugins/delix-board/README.md` lines 119–120 (current: line 119 ends `the mod registers nothing and`, line 120 is `draws nothing.`). Find `the mod registers nothing and\ndraws nothing.` Replace (6 lines):
```text
the mod registers only
its `/delix-board` command and draws nothing.
The board starts only in a session someone can see: in the terminal when the session starts, in the desktop app
when the app is attached at the start or when you open the session later. Until then a desktop session (such as a
card session the lead started and nobody has opened) tracks and shares no runs, shows no local gate or CI line and
gives no toast; a run that began before you opened it stays untracked.
```

**A13** `docs/spec/delix-board.md` line 3. Find `Sürüm: delix-board 0.2.0` → `Sürüm: delix-board 0.2.1`.

**A14** `docs/spec/delix-board.md` line 45 (current: the `STATE cards.<T>.agents` row). Find `merge kaydı | Spec C REQ-2; yalnız lead yazar |`. Replace it with the same text, then two new rows, each on its own line:
```text
| `git config --no-includes --file <common-dir>/config --get remote.origin.url` (yalnız `githubChecks` açıkken) | origin'in github.com depo kimliği (`<o>/<n>`) | Bakış başına bir kez, ana checkout'ta: 5 + 3N'deki beşinci depo çağrısı; üç github.com biçimi dışında CI satırı yok (Spec H REQ-3, K507; §5) |
| `gh pr checks <n> -R github.com/<o>/<n> --json name,bucket,workflow` (yalnız `githubChecks` açıkken) | kapsamdaki kartların PR'larında `pass`, `fail` (`cancel` dahil) ve `pending` sayısı, ilk 5 kalan kontrolün adı | 60 sn'de bir tur, turda en çok 10 PR, `/`'da kabuksuz, 10 sn zaman aşımı; sonuç yalnız `ci` atomunda (Spec H REQ-3, REQ-4, K504; §5) |
```
**A15** `docs/spec/delix-board.md` line 62 (a long line that starts `listesi ve onunla`). Find `en çok 4 + 3N git çağrısı yapar (K257, K262);` → Replace ``en çok 4 + 3N git çağrısı yapar, `githubChecks` açıkken 5 + 3N (K257, K262, K507);``.

**A16** `docs/spec/delix-board.md` line 100. Find `worktree'sindeki oturumda band ve toast yalnız kendi kartını izler, pane hepsini gösterir (K495).` → Replace ``worktree'sindeki oturumda band, toast ve `stop-gate:` geçmişi yalnız kendi kartını izler, pane\n  hepsini gösterir (K495).``

**A17** `docs/spec/delix-board.md` line 104. Find `delix projesindeki her etkin oturum, süren Bash koşularını (alt` → Replace `delix projesinde modu başlamış her oturum (§8; masaüstünde açılmamış\n  oturum değil), süren Bash koşularını (alt`.

**A18** `docs/spec/delix-board.md` line 138. Find ``Sonucu `pending` içerenden içermeyene geçen PR için tek`` → Replace ``Sonucu `pending` içerenden içermeyene geçen PR için,\n  arada `CI ?` veren başarısız turlar olsa da, tek``.

**A19** `docs/spec/delix-board.md` line 193. Find ``kartın son geçen koşusu varsa mini çubuk, birden çoksa `+k`;`` → Replace ``bu koşunun başlangıcı biliniyor ve kartın başlangıcı görülmüş\nson geçen koşusu varsa mini çubuk, birden çoksa `+k`;`` (no indent; the paragraph has none).

**A20** `docs/spec/delix-board.md` line 202. Find ``etkileşimli oturumda delix projesi bulunursa pane `session.start`'ta bir kez açılır.`` → Replace `mod başlayınca (§8) delix projesi bulunursa pane bir kez açılır.`

**A21** `docs/spec/delix-board.md` line 225 (current: `  kaydedilir; UI çizmez.`). Find `kaydedilir; UI çizmez.` → Replace:
```text
kaydedilir; UI çizmez. Masaüstünde kimsenin açmadığı oturumda (ör. lead'in başlattığı, kimsenin açmadığı kart
  oturumu) mod `session.attach`'e, yani oturum açılana dek başlamaz: koşu izlemez ve paylaşmaz, yerel kapı ve CI
  satırı çizmez, toast vermez; açılmadan önce başlayan koşu sonra da izlenmez (K568).
```
**A22** `docs/spec/delix-board.md` line 271. Find `name delix-board, version 0.2.0,` → `name delix-board, version 0.2.1,`.

**A23** `docs/spec/delix-board.md` line 274. Find `bağlama: session.start, command, timers, tool.call, session.append, ui.render` → Replace `bağlama: session.start, session.attach, command, timers, tool.call,` + newline + 34 spaces (as line 272) + `session.append, session.end, ui.render`.

**A24** `docs/spec/delix-board.md` line 286. Find `PluginState sözleşmesi: snapshot, runs, view, selected (Shaped)` → Replace `PluginState sözleşmesi: snapshot, runs, view, selected, now, gates, share,` + newline + 34 spaces + `others, ci (snapshot, runs, gates, share, others ve ci Shaped)`.

**A25** `CHANGELOG.md` line 42 (current: `  option on. The line is informational: merge decisions stay on GitHub.`). Find `option on. The line is informational: merge decisions stay on GitHub.`. Replace it with the same text, a newline, then:
```text
- **delix-board 0.2.1 keeps the CI result toast after a failed check round** (I053, I055, I056): when a pull
  request's checks were pending and a later `gh` round failed (`CI ?`), the next result that is not pending now
  gives the one toast; before, it gave none. A result read again after a failed round, with no pending between,
  still gives no toast, and `CI ?` still shows after a failed round. The plugin README and the pane spec now say
  that a desktop session nobody has opened yet has not started the board, so it shares no runs and shows no local
  gate or CI line until it is opened. They also give the git calls with `githubChecks` on (at most 5 + 3N a look),
  the full hook and atom lists, that a card worktree's session writes only its own card's gate duration, and that
  the gate bar also needs the current run's start.
```

**A26** `docs/spec/delix-board.md` line 295 (current: ``Veri akışı: `session.start` → kök bulunur → `every(4s)` `data.refresh` → `update(snapshot)` → okuyan render'lar``). Find ``Veri akışı: `session.start` → kök bulunur → `every(4s)` `data.refresh` → `update(snapshot)` → okuyan render'lar``. Replace (2 lines):
```text
Veri akışı: mod başlar (`session.start` ya da `session.attach`, §8) → kök bulunur → `every(4s)` `data.refresh` →
`update(snapshot)` → okuyan render'lar
```

**A27** `plugins/delix-board/hooks/data.ts` line 173 (current: `` * The 20-second look (Spec C §4, K257, K262): at most 4 + 3N git calls for N worktrees, each in its worktree as `cwd`.``). Find `at most 4 + 3N git calls for N worktrees, each in its worktree as`. Replace (2 lines; the second keeps the comment's ` * ` prefix):
```text
at most 4 + 3N git calls for N worktrees
 * (5 + 3N with githubChecks on: the origin read below, K507), each in its worktree as
```

## Global Constraints (verbatim)
- I055 (`intake.json:1178`): "pending checks, then a failed check round, then a pass give no toast; the docs say a toast comes once when checks stop being pending."
- I053 (`intake.json:1133`): "a session nobody opened shares no runs and draws no gate or CI line, while the plugin docs say every session shares."
- I056 (`intake.json:1206`): "the pane spec's call count, hook and atom lists, and the docs' gate history scope and bar condition trail the merged code."
- K553 (`specs/H-board-ci-status.md:431`): "toast her pending → pending-değil geçişinde".
- K564 (`STATUS.md:1150`): "CHANGELOG maddeleri `## Unreleased` altında delix-board 0.2.0'ı adıyla anar".
- README:110-111: "the results stay in the session's memory and are written to no file, store or log".
- Text rules:
  - Added `.md` lines are at most 120 characters, except the two A14 table rows and the A15 line (62, already long).
  - No trailing space and no raw control or format character (write any such character as `\uXXXX`).
  - No visual change, so no DESIGN.md rule applies.

## Steps
1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `git diff --quiet a3db42bddcd3cac836715143e10f88f29c833991 HEAD -- <the 9 Files>` → exit 0;
   - `grep -cF '<Find>' <file>` → `1` for each Find (for a multi-line Find, its first line; A3 after A1);
   - `claude plugin test plugins/delix-board` → 102 pass, 0 fail, 4 files.
2. **Red.** Run each:
   - (a) Apply A1 only and run the test → 102 pass, 1 fail. The failure is C25 at `expect(toasts).toEqual(['delix · T075 CI geçti (1/1)'])`, which received `[]`. Any other failure: stop with `NEEDS_CONTEXT`.
   - (b) Apply A2 and A3, then run → not green (`ciNext` is not exported). Record the output as it is.
3. **Implement.** Apply A4–A7, then run `claude plugin test plugins/delix-board` → **108 pass, 0 fail, 4 files**.
4. **Docs.** Apply A8–A27 with the Edit tool (A27 is a comment in `data.ts`; no code there changes).
5. **Full suite.** Run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` once, in the foreground, as one Bash call with `timeout` `600000`. Record its start and end (UTC) and its exit code. It counts as Verification's suite run.
6. **Green.** Run the rest of Verification and write every output to `.delix/evidence/verification.txt`.
7. **Commit and open the PR**, one call each:
   - `git add` with the 9 paths by name;
   - `git commit -m "T090: delix-board 0.2.1, başarısız CI turundan sonra toast ve belge hizalaması (I053, I055, I056)"`;
   - `git push origin <branch>` (branch from `git branch --show-current`);
   - write `.delix/pr-body.md` with `## How I tested` (Steps 2–6, commands and outputs) and `## Merge sonrası`: `claude plugin marketplace update delixcrew`, `claude plugin update delix-board@delixcrew`, restart; no tag;
   - `gh pr create --title "<commit subject>" --body-file .delix/pr-body.md`.

## Verification command → expected output
- `claude plugin test plugins/delix-board` → 108 pass, 0 fail, 4 files.
- `claude plugin validate plugins/delix-board` and `claude plugin validate .` → pass (list any warning the base also gives).
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, no `✘` (25 files at the base).
- `python3 -c "import json; d=json.load(open('plugins/delix-board/.claude-plugin/plugin.json')); print(d['version'], sorted(d['userConfig']))"` → `0.2.1 ['extraPatterns', 'githubChecks']`; `grep -c '"version": "0.8.0"' .claude-plugin/plugin.json` → `1`.
- `grep -n '^## ' CHANGELOG.md | head -2` → `5:## Unreleased`, `52:## 0.8.0 — 2026-11-24`.
- `grep -cF` in CHANGELOG: `'delix-board 0.2.1'` → 1; `'delix-board 0.2.0'` → 3.
- Code checks:
  - `grep -c ciToast plugins/delix-board/hooks/register.tsx` → 0;
  - `grep -cF "shape: 'ci-1'"` in register.tsx → 1;
  - `grep -cF 'last?: CiSummary'` in types → 1;
  - `grep -c '^export function ci\(Next\|Toast\)'` in ci.ts → 2.
- `grep -cF` checks in the spec:
  - `'Sürüm: delix-board 0.2.1'` → 1; `'version 0.2.1,'` → 1; `'delix-board 0.2.0'` → 0;
  - `'5 + 3N'` → 4; `'remote.origin.url'` → 3; `'gh pr checks <n> -R'` → 2;
  - `'session.end, ui.render'` → 1; `'(Shaped)'` → 0;
  - `'band ve toast'` → 0; `'kartın son geçen koşusu varsa'` → 0;
  - `'K568'` → 1; `'olsa da, tek'` → 1; `"session.start\`'ta bir kez"` → 0.
- `grep -cF` checks in the plugin README:
  - `'with a bar once the card'` → 0;
  - `"saw this run's start"` → 1;
  - `"writes only that card's duration"` → 1;
  - `'shares nothing: the board has not started there'` → 1;
  - `'rounds in between failed'` → 1;
  - `'stays untracked'` → 1.
- `grep -cF` checks for A12, A26, A27: `'registers only'` in the plugin README → 1, `'registers nothing'` → 0; ``'mod başlar (`session.start` ya da `session.attach`, §8)'`` in the spec → 1; `'(5 + 3N with githubChecks on: the origin read below, K507)'` in `data.ts` → 1.
- `git diff --name-only origin/main...HEAD` → exactly the 9 Files.
- `git diff --numstat origin/main...HEAD` → `8 0 CHANGELOG.md`, `23 12 docs/spec/delix-board.md`, `1 1 …/plugin.json`, `14 6 plugins/delix-board/README.md`, `10 0 …/ci.ts`, `2 1 …/data.ts`, `4 4 …/register.tsx`, `88 0 …/tests/ci.test.ts`, `2 2 …/types/index.d.ts`.
- `git diff -U0 origin/main...HEAD -- CHANGELOG.md docs/spec/delix-board.md plugins/delix-board/README.md | python3 -c "import sys; [print(len(l)-1, l[:50]) for l in sys.stdin.read().splitlines() if l.startswith('+') and not l.startswith('+++') and len(l) > 121]"` → exactly 3 lines, starting ``+| `git config``, ``+| `gh pr checks`` and `+listesi ve onunla`.
- `git diff -U0 origin/main...HEAD | LC_ALL=C awk '/^\+/ && !/^\+\+\+/ && / $/'` → no output.
- The Cc/Cf count over the added lines (T078's python one-liner) → `0`.

## Review Focus
- `ciNext` against D3:
  - `CI ?` stays after a failed round;
  - exactly one toast for pending → failed rounds → result;
  - none without pending in between, none across a PR change;
  - `last` is never set when `checks` is not null.
- `ciToast`, `ciDue`, the `ci-1` shape and C1–C19 are unchanged. An old row without `last` still reads (D4).
- Each new sentence against its D6–D10 and D14 fact; A12, A21 and A26 must not claim more than `register.tsx:179-190,208`.
- The CHANGELOG item's claims, its line lengths, and that the three 0.2.0 items are byte for byte the same.

## Don'ts
- Touch nothing outside Files. In particular:
  - not `README.md`, `README.tr.md`, `site/**` (T089) or `skills/**` (T088);
  - nothing under `docs/delix/**`, `tests/**` (repo root), or the root `.claude-plugin/**`;
  - in `data.ts` only the A27 comment; no other plugin file: `wait.ts`, `views.tsx`, `gate.ts`, `share.ts`, `parse.ts`, `gfx.tsx`, `hooks.json`, `fixtures.ts`, the other test files, `assets/`.
- Change no existing test or helper in `ci.test.ts`. If one looks wrong, stop with `NEEDS_CONTEXT`.
- Do not change `ciDue`, the atom shape or the `githubChecks` default. No new dependency.
- No tag, no `gh release`, no push to main, no merge. Do not rewrap lines outside the anchors.

## Report contract
`.delix/report.md` (≤ 1K tokens) holds:
- the status token (`DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`);
- the baseline output, the red outputs (2a, 2b), the green output and Verification;
- Step 5's start and end (UTC) and exit code;
- the `**PR:**` line and the branch;
- every hook denial and your assumptions.

End with the last line the implement skill asks for. Do not write `STATE.json`. Read only this card and the files it names.

## Review findings (filled by the lead)
- Round 1 (`3dc1c437ca663e4e017e2adcce3f39cb4a4a8604`, PR #117, 2026-12-02): qa ACCEPT (P0 0, P1 0); security 🔐 HUMAN_APPROVAL with no
  findings (the protected path `plugins/delix-board/.claude-plugin/plugin.json` changes only line 4, `0.2.0` to `0.2.1`;
  the Approved line is on main); `/security-review` on the PR head in an isolated worktree: no findings. Stop gate
  `[exit 0]` on both commands, CI check and test pass; the lead's run from the commit: `claude plugin test
  plugins/delix-board` 108 pass, 0 fail, version `0.2.1`, numstat equal to the card. No fix.
- Round 1 notes (not findings):
  1. Step 1 counts a multi-line Find by its first line; A2's first line `ciKind,` also occurs at base line 309 (C4's
     title), so the count is 2 while the whole Find occurs once. A card-writing flaw; the implementer reported it as a
     concern and the lead resolved it (files equal to the base, sha256 equal to the prototype).
  2. A12's README sentence "registers only its `/delix-board` command" speaks of commands: `register()` also attaches
     its hook handlers in every session, and they pass through while the board is not started (security, unsure).
  3. After a failed `gh` round the PR is asked again after 5 minutes (`ciDue`, K635), so the toast can come late; C25
     tests this on purpose.
