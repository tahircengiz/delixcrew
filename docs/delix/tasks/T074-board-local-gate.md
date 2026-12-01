# T074 — delix-board: local Stop gate per card worktree in the band, toast and Bekleme

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T074 | M | 2 | frontend | 41 | open |

> Tier 2: no protected path is touched (`plugins/*/.claude-plugin/**` and `plugins/*/hooks/hooks.json` stay as they
> are, `docs/delix/delix.json:17-18`); new behaviour and a visual change.
> Filled by the lead at dispatch (2026-12-01): anchors are at base `270a2d8`; the worktree branches from the lead's
> record commit on main, which changes none of the Files. Baseline `claude plugin test plugins/delix-board` = **51 pass,
> 0 fail** (1 file). No CHANGELOG change in this card (K511: the item goes to the shared G+H release card).

**Goal (1 sentence):** For every card worktree, delix-board derives the Stop gate's state from `.delix/test-result.txt`
without running anything, shows a running gate in the band (below the session's own run, above pending gates; a card
worktree's session only its own card), sends one toast when a gate it saw running ends, and lists every gate in
Bekleme. · **Spec:** `docs/delix/specs/H-board-ci-status.md` REQ-1, REQ-2, the local-gate part of REQ-5, REQ-6 (T074
part); §4 rows `gate.ts`, `Snapshot.selfCard`, `Card.gate`, atom `snapshot-6`, `gate.test.ts`; K490, K495–K497, K500,
K505, K506, K509, K511, K512.

**Docs/site:** `plugins/delix-board/README.md` and `docs/spec/delix-board.md` are in this card. CHANGELOG: shared
release card (K511). Root README, README.tr and site: T075.

## Files (disjoint ownership)
- Create: `plugins/delix-board/hooks/gate.ts`
- Modify: `plugins/delix-board/hooks/data.ts` (A1)
- Modify: `plugins/delix-board/hooks/wait.ts` (A2)
- Modify: `plugins/delix-board/hooks/register.tsx` (A3)
- Modify: `plugins/delix-board/hooks/views.tsx` (A4)
- Modify: `plugins/delix-board/types/index.d.ts` (A5)
- Modify: `plugins/delix-board/README.md` (A8)
- Modify: `docs/spec/delix-board.md` (A9)
- Test (create): `plugins/delix-board/tests/gate.test.ts`. No existing test file changes.

## Interfaces
- **Consumed, unchanged:**
  - `parse.ts`: `clock`, `formatDuration`.
  - `wait.ts`: `expected($, label)`.
  - `data.ts`: `safeStat`, `readIfChanged`.
  - `gfx.tsx` exports: `ACCENT`, `GOOD`, `BAD`, `WARN`; icon `flask`; `k.bar`.
  - The file format `scripts/stop_gate.py` writes (`stop_gate.py:47-73`): one block per command,
    `$ <c>\n<output>\n[exit <rc>]\n\n` or `$ <c>\n[timeout]\n\n`; when the commands are not approved, the whole file
    is `[not run: commands not approved, hash <12 hex>]\n`.
- **Produced:**
  - `gate.ts` (pure: no `$`, no import from `claude-code` or `./parse`):
    - `MAX_COMMANDS = 20`
    - `commandList(json: unknown): string[]`
    - `gateLimitMs(n: number): number`, returning `(Math.min(540 * n, 600) + 60) * 1000`
    - `gateState(text: string | null, size: number, mtimeMs: number, now: number, commands: string[]): GateState`
    - `stepGate(prev: GateTrack | undefined, gate: GateState): { track: GateTrack; ended: { state: 'passed' | 'failed' | 'stalled'; ms: number | null } | null }`
  - Types:
    - `GateKind = 'none' | 'running' | 'passed' | 'failed' | 'notRun' | 'stalled'`
    - `GateState = { state: GateKind; blocks: number; size: number; mtimeMs: number }` (a superset of spec §4's
      `{ state, blocks }`)
    - `GateTrack = { state: GateKind; startedAt: number | null; expectedMs: number | null }`
    - `Card.gate: GateState | null`
    - `Snapshot.selfCard: string | null`
    - `PluginState.gates: Shaped<Record<string, GateTrack>>` (atom key `gates`, shape `gates-1`)
    - Snapshot atom shape `snapshot-6`
  - `wait.ts` `followGates($, snap: Snapshot, now: number): Promise<void>`.
  - History entry `history-1["stop-gate:<id>"] = { durationMs, suites: 0, checks: 0 }`.
  - Toasts `delix · <id> yerel kapı geçti|kaldı|yarım kaldı[ · <formatDuration>]`.
  - T075 builds on `selfCard`, `Ctx.gates` and the band order.

## Lead decisions (D)
- **D1:** `Card.gate` is set only for a worktree whose `.delix` listing has a `card` entry and a `test-result.txt`
  entry (the condition under which the Stop gate runs). A missing file, a link, a non-regular file, a read error or a
  file over 1 MiB gives `null`. `gateState(null, …)` returns `{ state: 'none', blocks: 0, size, mtimeMs }`.
- **D2 `commandList`:** if `json` is not a plain object, return `['pytest -q']`.
  - `test_command` is used if it is a non-empty string; otherwise `'pytest -q'`.
  - `extra_checks` is appended only if it is an array whose every element is a string (otherwise the gate writes
    `[not run:` anyway).
  - The result is cut to the first 20.
  - `gateState` treats `[]` as `['pytest -q']` and uses at most the first 20 commands.
- **D3 Blocks (REQ-1, K506):** H(k) = `` `$ ${C[k]}\n` ``.
  - If the text does not start with H(0), B = 0.
  - For k < N−1, block k is finished when `'\n' + H(k+1)` is found by `indexOf` starting at (end of H(k)) − 1. Its
    result is the last non-empty line before that `\n`, and the next block starts after the `\n`.
  - For k = N−1, the block is finished when its last non-empty line L up to EOF is `[timeout]`, or is at most 20
    characters and matches `/^\[exit -?\d{1,9}\]$/`, and the text ends with `L + '\n\n'`.
  - B counts finished blocks from 0 and stops at the first unfinished one.
  - The state is decided in this order:
    1. The text starts with `[not run:` → `notRun`.
    2. B = N and every result is exactly `[exit 0]` → `passed`.
    3. B = N otherwise → `failed`.
    4. `now − mtimeMs < gateLimitMs(N)` → `running`.
    5. Otherwise → `stalled`.
  - No regex runs over the whole text. Find the last non-empty line with a loop that strips trailing `\n` characters
    and then `lastIndexOf` (never `/\n+$/`). The code must run in linear time.
- **D4 Tracker (K505, K495):** a "look" is each 4-second `refresh`. `stepGate`:
  - If the gate is running: `startedAt` = `gate.mtimeMs` when `size === 0`; otherwise `prev.startedAt` when the
    previous state was running; otherwise `null`. `expectedMs` is kept from a running `prev`; otherwise `followGates`
    fills it from `expected($, 'stop-gate:<id>')`. `ended` is `null`.
  - Otherwise: `track = { state, startedAt: null, expectedMs: null }`. When the previous state was running and the new
    state is passed, failed or stalled, `ended = { state, ms }`, where `ms` = `gate.mtimeMs − prev.startedAt`, or
    `null` when the start is unknown (D6).
  - `followGates` tracks every card that has a gate. Toasts and history apply only in scope: all cards when
    `selfCard === null`, otherwise only `selfCard`.
- **D5 Toasts (K512, confirmed by the lead):** `` `delix · ${id} yerel kapı ${word}` `` plus
  `` ` · ${formatDuration(ms)}` `` when `ms !== null`. `word` is `geçti`, `kaldı` or `yarım kaldı`.
  - Within one look, failed and stalled toasts go before passed ones (stable sort, card order).
  - Moving to `notRun` or `none`, or disappearing, sends no toast.
  - History is written only for `passed` with `ms !== null`.
- **D6:** duration = the final mtime minus the start, not now minus the start. The gate's last write is its end.
- **D7:** `followGates` updates `gates` only when the JSON differs. When any tracked gate is running, it sets
  `nowAtom = now`, so the band clock ticks every 4 seconds.
- **D8 Band:**
  - Icon `flask`, `ACCENT`.
  - One `<Text weight="semibold">` holding `gateText(...)` for the first running gate in scope, in `snap.cards` order.
  - `k.bar('band-gate-bar', 12, min(1, (now − startedAt) / expectedMs), ACCENT)` only when both values are known.
  - `<Text dimColor>{'+' + (n − 1)}</Text>` when n > 1, then the existing Pano button.
- **D9 Bekleme:**
  - A section with `sectionHead(k, 'flask', ACCENT, 'Yerel kapılar', n)`, then one `<Text color=…>` per card with a
    gate, in card order, covering all cards (K495).
  - Colours: running `ACCENT`, passed `GOOD`, failed `BAD`, stalled `WARN`, notRun `WARN`.
  - Caption `Bilgi amaçlı; kartı Stop kapısı kapatır.`
  - The section is drawn only when `snap?.isDelix` and n > 0.
  - `gateText(id, state, startedAt, now)` returns `` `${id} · yerel kapı ${clock(now − startedAt)}` `` for a running
    gate with a known start; otherwise `` `${id} · yerel kapı ${WORD[state]}` ``, with WORD = `sürüyor`, `geçti`,
    `kaldı`, `yarım kaldı`, `onaysız`.

## Edit anchors (base `270a2d8`). Line counts: data 403, wait 121, register 223, views 682, types 168, plugin README 81, delix-board.md 224.
- **A1 `data.ts`:**
  - Line 7 `import type { Card, CardReport, Snapshot, TestResult } from '../types'`: replace, adding `GateState`.
  - Insert after line 25 `} from './parse'`: `import { commandList, gateState } from './gate'`.
  - Line 86, `…Promise<{ path: string; mtimeMs: number } | null> {`: replace with
    `{ path: string; mtimeMs: number; size: number }`.
  - Line 96, `… ? { path, mtimeMs: file.mtimeMs } : null`: replace with `{ path, mtimeMs: file.mtimeMs, size: file.size }`.
  - Insert after line 267 (the `}` closing `withFiles`; line 266 is `  return out`):
    - `parseCommands(text)`, which returns `commandList(JSON.parse(text))` and `commandList(null)` on a throw.
    - `async function gateOf($, cache, tree, now): Promise<GateState | null>`: `safeStat(tree, '.delix/test-result.txt')`,
      then `readIfChanged(..., 'gate', t => t)`, then
      `readIfChanged(tree, 'docs/delix/delix.json', 'commands', parseCommands) ?? commandList(null)`. It returns `null`
      if the stat or the text is null; otherwise `gateState(text, stat.size, stat.mtimeMs, now, commands)`.
  - Insert after line 287 `  fetchedAt: 'never fetched',`: `  selfCard: null,`.
  - Line 313 `  const reports: Record<string, { … test: TestResult | null }> = {}`: replace, adding
    `gate: GateState | null`. Then insert `  let selfCard: string | null = null`.
  - Insert after line 325 `    if (id === null) continue`: `    if (cardEntry && tree.path === top) selfCard = id`.
  - Insert after line 332 `      test: testEntry ? await readIfChanged(…'test', parseTestResult) : null,`:
    `      gate: cardEntry && testEntry ? await gateOf($, cache, tree.path, now) : null,`.
  - Insert after line 378 `      agents,`: `      gate: r?.gate ?? null,`.
  - Insert after line 401 `    fetchedAt: derived.fetched_at,`: `    selfCard,`.
- **A2 `wait.ts`:**
  - Line 8 `import type { Run, RunStatus } from '../types'`: add `GateTrack`, `Snapshot`.
  - Insert after line 9 (`…runProgress } from './parse'`): `import { stepGate } from './gate'`.
  - Insert after line 13 (the `nowAtom` line):
    `const gatesAtom = atom({ plugin: 'delix-board', key: 'gates' } as const, {}, { shape: 'gates-1' })`.
  - Append `followGates` (D4, D5, D7) after line 121 (the last `}`).
- **A3 `register.tsx`:**
  - Line 14: add `followGates` to the `./wait` import.
  - Line 17: `'snapshot-5'` becomes `'snapshot-6'`.
  - Insert after line 21 (the `nowAtom` line): the same `gatesAtom` line as A2.
  - Line 33 `    const next = await readSnapshot($, rt.top, rt.cache, await $.clock.now())`: replace with three lines:
    `const now = await $.clock.now()`, `const next = await readSnapshot($, rt.top, rt.cache, now)`,
    `await followGates($, next, now)`.
  - Insert after line 65 `    now: await read($, nowAtom),`: `    gates: await read($, gatesAtom),`.
- **A4 `views.tsx`:**
  - Line 8: add `GateKind`, `GateTrack` to the type import.
  - Insert after line 48 `export const base = …`: WORD, TONE and `gateText` (D9).
  - Insert after line 56 `  now: number` (inside `Ctx`): `  gates: Record<string, GateTrack>`.
  - Insert before line 388 `function bekleme(ctx: Ctx): RenderElement {`: `function gateRows(ctx: Ctx): RenderElement | null` (D9).
  - Insert after line 405 `      )}` (the line after 404 `        running.map(r => runBlock(ctx, r))`): `      {gateRows(ctx)}`.
  - Line 643: replace the doc comment with the REQ-5 order.
  - Insert after line 648 `  const pending = …`:
    `const gates = snap?.isDelix ? snap.cards.filter(c => c.gate?.state === 'running' && (snap.selfCard === null || c.id === snap.selfCard)) : []`.
  - Line 649 `  if (!run && pending.length === 0) return null`: becomes
    `if (!run && gates.length === 0 && pending.length === 0) return null`.
  - Insert before line 672 `  return (` (the one followed by `    <Box …>` and 674 `      {k.icon('lock', WARN)}`): the
    gate branch (D8).
- **A5 `types/index.d.ts`:**
  - Insert after line 92 `  agents: AgentRecord[]`: `gate: GateState | null`, with a doc comment.
  - Insert after line 128 `  fetchedAt: number | 'never fetched'`: `selfCard: string | null` (the session checkout's
    card when it holds `.delix/card`).
  - Insert after line 156 `export type View = …`: `GateKind`, `GateState`, `GateTrack`.
  - Insert after line 165 `      now: number`: `      gates: Shaped<Record<string, GateTrack>>`.
- **A8 `plugins/delix-board/README.md`:**
  - Line 54 (the `bekleme` row): append before the last `|`:
    `; Yerel kapılar (local gates): the Stop gate of each card worktree, informational`.
  - Insert after line 63 (`…adds patterns of your own.`) a blank line and this paragraph, as written:
```text
Each card worktree (one with `.delix/card`) also gets a local gate line: the board reads the delixcrew Stop gate's
`.delix/test-result.txt` and the command list in that worktree's `docs/delix/delix.json`, and runs nothing.
The gate is running, passed, failed, stalled (unfinished and unchanged for longer than the gate may run) or not run
(its commands are not approved). The band shows a running gate after the session's own run and before pending gates:
`T074 · yerel kapı 3:12` from the start the session saw, else `T074 · yerel kapı sürüyor`, with a bar once the card
has a passed gate whose start was seen. In a card worktree's own session the band shows only that card. A toast says
when a gate seen running ends. The line is informational: the Stop gate still decides whether the card can close.
```
- **A9 `docs/spec/delix-board.md` (Turkish):**
  - Line 38 (the `test-result.txt` row): second cell gets `; `.delix/card`'lı worktree'de ayrıca boyut, mtime ve komut
    blokları`; third cell gets `; yerel kapı durumu (Spec H REQ-1, §5)`.
  - Insert after line 38: `| `<worktree>/docs/delix/delix.json` (`.delix/card`'lı worktree) | `test_command` (boşsa
    `pytest -q`) + `extra_checks` (dizge listesiyse), en çok 20 | Yerel kapının komut listesi; okunamazsa
    `["pytest -q"]` (Spec H REQ-1) |` (one table row).
  - Insert after line 87 (`- Liste son 20 koşuyu tutar…`): a bullet `**Yerel kapı (Spec H, T074).**` stating D3's
    states and block rule (K506), the 0-byte start (K505) and the `gates` atom, the single toast, the
    `stop-gate:<kart>` history and bar, the scope (K495), and "bilgi amaçlı; kararı Stop kapısı verir (K490)".
    Lines ≤ 120.
  - Insert after line 120 (end of **(b) Bekleme**): `Altında **Yerel kapılar** (Spec H): `.delix/card`'lı her
    worktree'nin kapısı, kart sırasıyla; sürüyorsa başlangıçtan beri geçen süre. Bilgi amaçlıdır.`
  - Replace lines 131–133 (Band) with: (1) koşu; (2) sürüyor durumunda yerel kapı `T074 · yerel kapı 3:12` /
    `… sürüyor`, kartın son geçen koşusu varsa mini çubuk, birden çoksa `+k`, kart worktree'sindeki oturumda yalnız
    kendi kartı; (3) bekleyen kapı; (4) boş (`next(e)`). Keep the "Panoyu aç", `hasSurvey` and non-delix sentences.
  - Insert after line 201 (`  hooks/views.tsx …`): `  hooks/gate.ts` padded to column 35, then `saf (I/O yok): Stop
    kapısının komut listesi ve test-result.txt'ten yerel kapı durumu (Spec H)`.
  - Insert after line 205: `  tests/gate.test.ts` padded the same way, then `Spec H REQ-1, REQ-2, REQ-5 (yerel kapı)`.

## Tests (`plugins/delix-board/tests/gate.test.ts`, 15 new)
- **Unit tests** (`C2 = ['a','b']`, `now` fixed):
  - **U1 `commandList`:** `{test_command:'x',extra_checks:['y','z']}` gives `['x','y','z']`. Each of `{}`, `null`,
    `'x'`, `[]`, `5`, `{test_command:''}` and `{test_command:5}` gives `['pytest -q']`.
    `{test_command:'x',extra_checks:'y'}` and `{…,extra_checks:['y',1]}` give `['x']`. 25 `extra_checks` give 20
    entries. This repo's `delix.json` literal gives 2.
  - **U2 "kapı başladı":** `('',0,now−5000,now,C2)` toEqual `{state:'running',blocks:0,size:0,mtimeMs:now−5000}`.
  - **U3 "ilk komut bitti":** `'$ a\nok\n[exit 0]\n\n'`, mtime now−30000, gives running with blocks 0.
  - **U4 "sahte işaret":** `'$ a\n[exit 0]\n\n'` with C2 gives running. With `['a']`,
    `'$ a\n[exit 0]\n\nstill running\n'` gives running.
  - **U5 "süreç öldü":** with C2, `''` at now−700000 gives stalled; −659999 gives running; −660000 gives stalled. With
    `['a']`, −599999 gives running and −600000 gives stalled. `gateLimitMs` of 1, 2 and 20 gives 600000, 660000 and
    660000.
  - **U6 "onaysız":** `'[not run: commands not approved, hash 0123456789ab]\n'` at mtime now−1e9 gives notRun.
  - **U7 passed/failed** (mtime now−1e9): two `[exit 0]` blocks give passed with blocks 2. A second `[exit 1]`, a
    second `[timeout]`, a first `[exit 2]`, and a second `[exit -9]` each give failed.
  - **U8 edges:** `null` gives none. With `['a','a']`, one block gives running and two give passed. A `'$ x\n…'`
    header under `['a']` gives running at −1000 and stalled at −600000. `[]` with a `$ pytest -q` passed text gives
    passed.
  - **U9 linear:** with 20 commands, gateState on three 1 MiB texts each takes < 500 ms:
    `'$ c0\n'+'[exit 0]\n\n'.repeat(…)`, `'$ c0\n'+'x'.repeat(1<<20)`, and `'$ c0\n'.repeat(…)`. Log the 128 KiB and
    1 MiB times.
- **Integration helper `gateWorld(on, top, t0, disk)`.** Use a distinct, rising `t0` per test, for example
  `1.8e12 + i·1e8`.
  - `mock.clock(on,{now:t0})`, `mock.store(on)`, and toasts collected like `board.test.tsx:29-75`.
  - `process.run`:
    - `--show-toplevel` gives `top`; `--git-common-dir` gives `/p/.git`.
    - `-z` gives `worktree /p`, `/p/.claude/worktrees/t074` and `/p/.claude/worktrees/t075` (branches main, t074,
      t075) with `\0`.
    - `for-each-ref` gives `''`; `cat-file` gives exit 128; `status` gives `''`; `diff` gives exit 0; `log` gives `'\n'`.
  - `fs.*` come from `disk` (`{text,mtimeMs}`), with lists and dirs as in `board.test.tsx:331-352`.
  - Base disk:
    - `/p/docs/delix/STATE.json` =
      `{"cards":{"T074":{"status":"in_progress","tier":2},"T075":{"status":"in_progress","tier":2},"T076":{"status":"open","tier":3}},"waves":[{"wave":41,"cards":["T074","T075","T076"]}]}`.
      T076 always gives the band one pending lock.
    - `.delix/card` for t074 and t075, and no worktree `delix.json`, so `['pytest -q']`, N = 1, L = 600 s.
    - Every text change also changes the mtime.
  - PASS = `'$ pytest -q\nok\n[exit 0]\n\n'`; FAIL = `'$ pytest -q\nE\n[exit 1]\n\n'`.
- **I1 "geçiş bir kez bildirilir"** (top t074): t074 `''` at mtime t0−246000.
  - Band on both surfaces: `'T074 · yerel kapı 4:06'`, and no `Raster` on terminal.
  - `advance(4000)` gives `…4:10`.
  - Set PASS with mtime t0+4000, `advance(4000)`: toasts matching /yerel kapı/ =
    `['delix · T074 yerel kapı geçti · 4 dk 10 sn']`.
  - `advance(4000)`: still 1.
  - Set `''` with mtime t0+14000, `advance(4000)`: `'T074 · yerel kapı 0:02'` and a terminal `Raster` (history written).
  - One 20-second look makes at most 4 + 3·3 `process.run` calls.
- **I2 "sonradan açılan oturum"** (top t074):
  - First look: `'$ pytest -q\n'+'x'.repeat(9000)+'\n'` at mtime t0−10000 gives `'T074 · yerel kapı sürüyor'`.
  - Set PASS with mtime t0+3000, `advance(4000)`: the toast is exactly `'delix · T074 yerel kapı geçti'`.
  - Set `''` with mtime t0+6000, `advance(4000)`: a clock row and no terminal `Raster`.
- **I3 "başka kartı göstermez":**
  - (a) top t074: t074 PASS, t075 `''` at t0−5000. On both surfaces the band has /kapı bekliyor/ and no /T075/.
  - (b) A separate test, top `/p`, same disk: `'T075 · yerel kapı 0:05'`.
- **I4 order:**
  - (a) top `/p`, t074 `''` running, and a background `bash tests/run_all.sh` (mock as in `board.test.tsx:175-180`).
    The band has `'run_all.sh'` and no /yerel kapı/. After the `completed` task notification it has
    /^T074 · yerel kapı \d+:\d{2}$/.
  - (b) t074 at t0−3000 and t075 at t0−5000: `'T074 · yerel kapı 0:03'`, `'+1'`, and no /kapı bekliyor/.
- **I5 kaldı/yarım kaldı and Bekleme** (top `/p`):
  - t074 `''` at t0−1000; t075 `''` at t0−595000.
  - Set t074 FAIL with mtime t0+3000 and t075 `'$ pytest -q\npartial\n'` with mtime t0−590000.
  - `advance(4000)`, then `advance(8000)`: toasts =
    `['delix · T074 yerel kapı kaldı · 4 sn','delix · T075 yerel kapı yarım kaldı · 5 sn']`.
  - Press `tab-bekleme` on both surfaces: `'Yerel kapılar'`, `'T074 · yerel kapı kaldı'`, `'T075 · yerel kapı yarım kaldı'`.
- **I6 order in one look (D5):** t074 `''` at t0−2000, t075 `''` at t0−1000. Set t074 PASS at t0+1000 and t075 FAIL at
  t0+2000, `advance(4000)`: `['delix · T075 yerel kapı kaldı · 3 sn','delix · T074 yerel kapı geçti · 3 sn']`.

## Global Constraints (verbatim from the spec)
- §2: "Stop kapısının hook zincirine girmek (`classic.Stop` sarmak) (K490); `scripts/stop_gate.py`'yi değiştirmek." is
  out of scope. "`/delixcrew:status`, `scripts/board.py` ve `parse.ts` (parite ikizi yok, K497)." "delix-board sürüm
  artışı: G ve H için ortak 🔐 sürüm kartı".
- REQ-1: "Dosya bugünkü kurallarla okunur (bağlantı değil, ≤ `MAX_FILE_BYTES`, `data.ts:47,96`)."
- §6: "T074 korumalı yola dokunmaz (Tier 2)." "Yerel kapı satırı test çıktısıyla taklit edilebilir (REQ-1 "sahte
  işaret" bunu tek başlıkta keser); gerçek kapı etkilenmez, satır bilgi amaçlıdır. `N` 20 ile sınırlı."
- K497: "yeni mantık yeni dosyalarda (`gate.ts`, `ci.ts`); `parse.ts` ve parite fixture'ı değişmez".
- Design (no DESIGN.md; the board's tokens are `plugins/delix-board/hooks/gfx.tsx` and `docs/spec/delix-board.md` §7):
  only `gfx.tsx` exports (`ACCENT`, `GOOD`, `BAD`, `WARN`, the `IconName` set, `bar`). No new colour, icon, component
  or emoji.
- No `$.process.run`, `$.fs.write`, `$.http` or `gh`. The gate line draws only the card id and fixed words; no
  `test-result.txt` text reaches the screen, a toast, the store or a log.

## Steps
1. **Baseline.** Run `claude plugin test plugins/delix-board`; expect 51 pass (if not, stop with `NEEDS_CONTEXT`).
   Check `wc -l` against the anchors.
2. **Interface first.** Apply A5. Create `gate.ts` with the exported signatures, each throwing
   `new Error('T074: not implemented')`. Run: 51 pass.
3. **Red.** Write `gate.test.ts` and run. Expect 51 old tests pass and all 15 new ones fail. If the total does not
   rise by 15, stop with `NEEDS_CONTEXT` and do not rename the file.
4. **Green.** Implement `gate.ts` (U1–U9 green), then A1–A4 (I1–I6 green). Run again: 66 pass, 0 fail.
5. Apply A8–A9.
6. Run Verification and write its output to `.delix/evidence/verification.txt`.
7. **Commit and open the PR**, each command in its own call:
   - `git add` with the 9 paths by name.
   - `git commit -m "T074: delix-board yerel kapı durumu (Spec H REQ-1, REQ-2, REQ-5 kapı kısmı)"`
   - `git push -u origin HEAD`
   - Write `.delix/pr-body.md` with the Write tool. It holds `## How I tested` (commands, outputs, red/green counts).
   - `gh pr create --title "<subject>" --body-file .delix/pr-body.md`

## Verification command → expected output
- `claude plugin test plugins/delix-board` → 66 pass, 0 fail. `claude plugin validate plugins/delix-board` → passes.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0. `claude plugin validate .` → exit 0 (base
  warnings are fine).
- `git diff --name-only origin/main...HEAD` → exactly the 9 Files paths.
- `git diff --quiet origin/main...HEAD -- CHANGELOG.md plugins/delix-board/hooks/parse.ts plugins/delix-board/hooks/gfx.tsx plugins/delix-board/hooks/hooks.json plugins/delix-board/.claude-plugin plugins/delix-board/tests/board.test.tsx plugins/delix-board/tests/fixtures.ts plugins/delix-board/tests/board_parity.ts tests/fixtures/board_parity.json scripts`
  → exit 0.
- `grep -cE "from 'claude-code'|from './parse'|\\$\\." plugins/delix-board/hooks/gate.ts` → `0`.
- `git diff -U0 origin/main...HEAD -- plugins/delix-board/hooks | grep '^+' | grep -cE 'process\.run|fs\.write|http'` → `0`.
- `grep -cF "shape: 'snapshot-6'" plugins/delix-board/hooks/register.tsx` → `1`.
- `git diff -U0 origin/main...HEAD -- plugins/delix-board/README.md docs/spec/delix-board.md | python3 -c "import sys; [print(len(l)) for l in sys.stdin.read().splitlines() if l.startswith('+') and not l.startswith(('+++','+|')) and len(l) > 121]"`
  → no output. Then `git diff -U0 origin/main...HEAD | LC_ALL=C awk '/^\+/ && !/^\+\+\+/ && / $/'` → no output.

## Review Focus
- D3 against `stop_gate.py:47-73`:
  - spoofing works only through a second header;
  - the k = N end condition;
  - the `<` / `≥` boundary of L;
  - linear time: the reviewer measures the ×8 growth ratio, not just the absolute 500 ms.
- K505: the start comes only from a 0-byte mtime, never from now; no history without a known start.
- Scope: band and toasts follow `selfCard`; Bekleme shows all cards.
- Reads go only through `safeStat`. `board.test.tsx:785` (a FIFO `test-result.txt`) stays unread. No git call is added
  (K257 budget tests unchanged).

## Don'ts
- Untouchable:
  - `parse.ts`, `gfx.tsx`, `plugins/delix-board/hooks/hooks.json`, `plugins/delix-board/.claude-plugin/**`;
  - `board.test.tsx`, `fixtures.ts`, `board_parity.ts`, `tests/fixtures/board_parity.json`;
  - `scripts/**`, `docs/delix/**`, `CHANGELOG.md`, root `README.md`, `README.tr.md`, `site/**`.
- If an existing test fails, do not change it: stop with `NEEDS_CONTEXT`. No new dependency.

## Out of scope
- REQ-3, REQ-4, the CI classes (3) and (4) of REQ-5, `githubChecks`, `ci.ts`, the root docs and the site: T075.
- The CHANGELOG item and the delix-board version: the shared 🔐 release card (K493, K511).
- M1: lead. T076: only if M1 gives go.
- The real-channel desktop check: the release card (§7).
- A status-line entry and a Kart row for the gate.

## Report contract
`.delix/report.md` (≤ 1K tokens) holds:
- the status token;
- the baseline count, and the red and green counts with the names of the red tests;
- the Verification outputs (also in the evidence file);
- the `**PR:**` line and the branch;
- assumptions;
- every hook denial.

Do not write `STATE.json`. Read only this card and spec §3–§6 and §9.

## Review findings (filled by the lead)
- Round 1 (`3ef38c11405c89e9b5e37c4cf2bf7fe841c6d91c`, 2026-12-01): qa ACCEPT_WITH_NOTES, security CLEAN with one
  "unsure" note. The lead measured that note and it holds, so it is a Medium finding to fix (K518).
  - **R1.1 [security Medium, fix]** `plugins/delix-board/hooks/gate.ts:52`
    (`const at = text.indexOf('\n' + header(k + 1), body - 1)`): a command that contains `\n` makes the header
    search quadratic in this runtime. Measured on `3ef38c1` with `claude plugin test`, commands
    `['x', 'b' + '\n'.repeat(m)]`, text `'$ x\n' + '\n'.repeat(2 * m)`: m = 2^12 to 2^18 gives 7.8 / 31 / 161 / 369 /
    1681 / 5819 / 28718 ms; the ratios per x2 step are 4.0 5.2 2.3 4.6 3.5 4.9. A worktree's `docs/delix/delix.json`
    (a card branch or a cloned repo) and its `.delix/test-result.txt` can hold this; the lead's board then stalls
    about 29 s per look at 512 KiB.
    - Fix: in `gateState`, right after line 43 at `3ef38c1`
      (`  const list = (commands.length === 0 ? [DEFAULT_COMMAND] : commands).slice(0, MAX_COMMANDS)`), add:
      `  if (list.some(c => c.includes('\n'))) return { state: 'none', blocks: 0, size, mtimeMs }`
      The lead tried it in a scratch copy: the same shape takes 0.001 ms at every size; four shapes without a line
      break (forward runs, backward runs, `$` runs, a mismatch in the middle) take at most 0.1 ms at 512 KiB; the 67
      existing tests pass.
    - Test U10 (new, in `plugins/delix-board/tests/gate.test.ts`; red before the fix):
      (a) commands `['x', 'b' + '\n'.repeat(1 << 16)]`, text `'$ x\n' + '\n'.repeat(1 << 17)`, mtime `NOW - 1000`
      gives `state` `'none'`, `blocks` 0, and one call takes < 500 ms;
      (b) commands `['x', 'a'.repeat(1 << 18) + 'b']`, text `'$ x\n\n$ ' + 'a'.repeat(1 << 19) + '\n'` gives `state`
      `'running'`, and one call takes < 500 ms. Expected: 68 pass, 0 fail.
  - P2, no fix:
    - the Stop gate output's `[exit 1]` (`feedback_tests.sh`): the lead's sequential run from `git archive 3ef38c1`
      passed 22/22 suites, 67 tests and both validations; CI `test` passed;
    - 16 new tests instead of 15 (I3a/I3b), accepted (K516);
    - `wait.ts:507` ticks `nowAtom` for gates outside `selfCard`: D7 asks for it.
  - Security "unsure about", not confirmed and not fixed here: the stat-then-read race in `readIfChanged`
    (pre-existing, `data.ts:109-116`); cross-card `.delix/card` spoofing (pre-existing, spec §6 accepts it); `gate:`
    cache entries kept for removed worktrees until the session ends.
- Round 2 (`a51b82e29003d97984e16226422c2b5cb18f7cba`, 2026-12-01): qa ACCEPT_WITH_NOTES, security CLEAN.
  - R1.1 is fixed as written (`gate.ts:45`, U10). The lead's run from `git archive a51b82e` gives 68 pass, 0 fail;
    the Stop gate gives `[exit 0]` for both commands; CI `test` passes.
  - P2, no fix: a gate command with a line break shows no gate line, and the docs do not say so (K518); intake I046.
  - One security Low, not fixed here: it waits in the lead's out-of-repo note for the maintainer's decision (K418).
