# T076 — delix-board: other sessions' running runs in Bekleme and the band

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T076 | M | 2 | frontend | 43 | open |

> Tier 2: this card touches no protected path. `plugins/*/.claude-plugin/**` and `plugins/*/hooks/hooks.json` stay as
> they are (`docs/delix/delix.json:17-18`), and `userConfig` does not change. It adds new behaviour and a visual
> change, with no network, no process and no new dependency.
> Filled by the lead at dispatch (2026-12-02):
> - Anchors are at base `c0b605d`; the lead checked every quoted line with `git show c0b605d:<file> | sed -n <n>p`.
>   The worktree branches from the lead's record commit on main, which changes none of the Files.
> - Baseline `claude plugin test plugins/delix-board` = **68 pass, 0 fail** (2 files).
> - No CHANGELOG change (K511).
> - Architect job B's proposals P1–P12 are accepted as written in D1–D8 (P6: the sweep's `get`s are not capped; P7:
>   the sweep runs in every activated session).
> - P11 pre-check (lead, 2026-12-02): D1–D5, A2, A3, A5 and A4's band branch applied to a `git archive c0b605d` copy;
>   the 68 old tests pass unchanged (`claude plugin test`: 68 pass, 0 fail) and `claude plugin validate` passes, so
>   the unanswered `session.id` and `ui.log` paths of the old tests are safe. `otherRows` (D8), the docs and the new
>   tests were not prototyped.

**Goal (1 sentence):** In a delix project, every active session keeps its running Bash runs under its own `$.store`
key `runs-1:<session id>` (labels, times and counts only) and reads the same project's other sessions' keys; Bekleme
lists them under "Diğer oturumlar", a session that is not a card worktree's also shows the newest in the band between
a running local gate and pending gates, and a `history-1` that cannot be read is no longer overwritten.
**Spec:** `docs/delix/specs/H-board-ci-status.md` REQ-7, REQ-5 class (3), REQ-6 (the T076 sentence); §4 rows
`share.ts`, `wait.ts publishRuns`, `ShareCtx`, store `runs-1:<session id>`, atoms `share` and `others`, hook
`session.end`; §5; the §6 REQ-7 bullets; K521–K529.

**Docs/site:** `plugins/delix-board/README.md` and `docs/spec/delix-board.md` are in this card. The CHANGELOG item
belongs to the shared release card (K511). Root README, README.tr and the site: none (REQ-6, K527).

## Files (disjoint ownership)
- Create: `plugins/delix-board/hooks/share.ts` (D1)
- Modify: `plugins/delix-board/hooks/wait.ts` (A2)
- Modify: `plugins/delix-board/hooks/register.tsx` (A3)
- Modify: `plugins/delix-board/hooks/views.tsx` (A4)
- Modify: `plugins/delix-board/types/index.d.ts` (A5)
- Modify: `plugins/delix-board/README.md` (A8)
- Modify: `docs/spec/delix-board.md` (A9)
- Test (create): `plugins/delix-board/tests/share.test.ts`. No existing test file changes.
- These stay byte for byte: `parse.ts`, `gfx.tsx`, `data.ts`, `gate.ts`, `board.test.tsx`, `gate.test.ts`,
  `fixtures.ts`, `board_parity.ts`. REQ-7 needs none of them: `data.ts` already exports `basename` (`data.ts:51`) and
  keeps `common_dir` in `cache.worktrees.git` (`data.ts:229`); `parse.ts` already exports `DEFAULT_PATTERNS` and
  `clock`.

## Interfaces
- **Consumed, unchanged:**
  - `parse.ts`: `DEFAULT_PATTERNS` (labels `parse.ts:778-787`), `clock`.
  - `data.ts`: `basename`; `rt.cache.worktrees.git.common_dir` (`data.ts:182-183,229`).
  - `gfx.tsx`: `ACCENT`, icon `timer`, `k.bar`.
  - `wait.ts`: `expected`, `statusLine`.
  - From T074: `Snapshot.selfCard`, `Ctx.gates`, the band's gate branch.
- **Produced:**
  - `share.ts` (pure: no `$`, no import from `claude-code`):
    - constants `SHARE_PREFIX = 'runs-1:'`, `HEARTBEAT_MS = 20_000`, `STALE_MS = 60_000`, `SWEEP_MS = 3_600_000`,
      `SKEW_MS = 60_000`, `MAX_RUNS = 5`, `MAX_ENTRIES = 10`, `MAX_READS = 20`, `MAX_DELETES = 64`,
      `CUSTOM_LABEL = 'özel desen'`, `STORE_LOG = 'delix-board: shared runs failed: store'`;
    - `sharedEntry(runs: Run[], ctx: ShareCtx, now: number): SharedEntry | null`;
    - `readShared(key: string, value: unknown, ctx: ShareCtx, now: number): SharedEntry | null` (never throws);
    - `isSweepable(value: unknown, now: number): boolean`.
  - `wait.ts`: `publishRuns($, force: boolean): Promise<void>` and `endShared($, sessionId: string): Promise<void>`;
    module state `written: { key: string; at: number } | null`.
  - Types:
    - `ShareCtx = { key: string; project: string; where: string }`;
    - `SharedRun = { label: string; startedAt: number; pass: number; fail: number; expectedMs: number | null }`;
    - `SharedEntry = { v: 1; project: string; where: string; at: number; runs: SharedRun[] }`;
    - `PluginState.share: Shaped<ShareCtx | null>` (shape `share-1`);
    - `PluginState.others: Shaped<SharedEntry[]>` (shape `others-1`);
    - `Ctx.others: SharedEntry[]`.
    - `Snapshot` and atom `snapshot-6` do not change.
  - Store key `runs-1:<session id>` = `SharedEntry`. Hook `session.end`. Debug line `STORE_LOG`.
  - T075 builds on `Ctx.others`, the band order, and `cache.worktrees.git.common_dir`.

## Lead decisions (D)

### D1 `share.ts`
Write the file as below; this is the target text. `// …` stays a comment, so write no `$.` in comments.
```ts
// Spec H REQ-7: the runs a session shares with the other sessions of its project through the plugin store.
// Pure: no I/O; wait.ts writes what sharedEntry builds, register.tsx reads with readShared and sweeps with isSweepable.

import type { Run, ShareCtx, SharedEntry, SharedRun } from '../types'
import { DEFAULT_PATTERNS } from './parse'

export const SHARE_PREFIX = 'runs-1:'
export const HEARTBEAT_MS = 20_000
export const STALE_MS = 60_000
export const SWEEP_MS = 3_600_000
export const SKEW_MS = 60_000
export const MAX_RUNS = 5
export const MAX_ENTRIES = 10
export const MAX_READS = 20
export const MAX_DELETES = 64
/** An extraPatterns label is the matched command text itself (parse.ts:795), so it is never shared. */
export const CUSTOM_LABEL = 'özel desen'
/** The one debug line a store error leaves: a fixed class, never a key, a value or an error text. */
export const STORE_LOG = 'delix-board: shared runs failed: store'

const LABELS = new Set(DEFAULT_PATTERNS.map(p => p.label))
const CARD_RE = /^T\d{3}$/
const NAME_RE = /^[A-Za-z0-9._-]{1,40}$/

const isPlain = (v: unknown): v is Record<string, unknown> =>
  typeof v === 'object' && v !== null && !Array.isArray(v) && Object.getPrototypeOf(v) === Object.prototype
const isCount = (n: unknown): n is number => typeof n === 'number' && Number.isFinite(n) && n >= 0

/** The value this session publishes: its first 5 running Bash runs, listed fields only; null when none runs. */
export function sharedEntry(runs: Run[], ctx: ShareCtx, now: number): SharedEntry | null {
  const running = runs.filter(r => r.kind === 'bash' && r.status === 'running').slice(0, MAX_RUNS)
  if (running.length === 0) return null
  return {
    v: 1,
    project: ctx.project,
    where: ctx.where,
    at: now,
    runs: running.map(r => ({
      label: LABELS.has(r.label) ? r.label : CUSTOM_LABEL,
      startedAt: r.startedAt,
      pass: r.pass,
      fail: r.fail,
      expectedMs: r.expectedMs !== null && r.expectedMs > 0 ? r.expectedMs : null,
    })),
  }
}

/** Another session's entry, rebuilt field by field from untrusted JSON; null when anything is off. Never throws. */
export function readShared(key: string, value: unknown, ctx: ShareCtx, now: number): SharedEntry | null {
  try {
    if (!isPlain(value) || value.v !== 1 || value.project !== ctx.project || key === ctx.key) return null
    const { where, at, runs } = value
    if (typeof where !== 'string' || !Array.isArray(runs) || typeof at !== 'number' || !Number.isFinite(at)) return null
    if (now - at < 0 || now - at >= STALE_MS) return null
    const kept: SharedRun[] = []
    for (const run of runs.slice(0, MAX_RUNS)) {
      if (!isPlain(run)) continue
      const { label, startedAt, pass, fail, expectedMs } = run
      if (typeof label !== 'string' || !(LABELS.has(label) || label === CUSTOM_LABEL)) continue
      if (!isCount(startedAt) || !isCount(pass) || !isCount(fail)) continue
      const expected = expectedMs === null ? null : typeof expectedMs === 'number' && Number.isFinite(expectedMs) && expectedMs > 0 ? expectedMs : undefined
      if (expected === undefined) continue
      kept.push({ label, startedAt, pass, fail, expectedMs: expected })
    }
    if (kept.length === 0) return null
    return { v: 1, project: ctx.project, where: CARD_RE.test(where) || NAME_RE.test(where) ? where : '?', at, runs: kept }
  } catch {
    return null
  }
}

/** A leftover key the start-up sweep may delete: not a plain object, no finite `at`, an hour old, or a minute ahead. */
export function isSweepable(value: unknown, now: number): boolean {
  if (!isPlain(value)) return true
  const at = value.at
  if (typeof at !== 'number' || !Number.isFinite(at)) return true
  return now - at >= SWEEP_MS || at - now > SKEW_MS
}
```
- "Plain object" means a prototype of `Object.prototype`. An own `__proto__` key that `JSON.parse` made stays a data
  property, so it is never read; there is no spread and no `Object.assign`.
- A difference in `v` alone is no reason to sweep a key: it may belong to a live session on another version (K529).

### D2 `lookShared` (register.tsx, after the snapshot is written)
It writes the `share` context, then reads the other sessions' keys.
- When `$.session.id()` rejects, `share` becomes `null` quietly: that is not a store error, so nothing is logged.
- The own key, when it is among the last 20, counts toward the 20 reads; `readShared` drops it.
- Ties in `at` keep key order (stable sort).
```ts
/** Spec H REQ-7: this session's share context for wait.ts, and the same project's entries of other sessions (K528: no git call). */
async function lookShared($: EngineInterface, top: string, snap: Snapshot, now: number) {
  try {
    const id = snap.isDelix ? await $.session.id().catch(() => null) : null
    const ctx: ShareCtx | null =
      id === null ? null : { key: `${SHARE_PREFIX}${id}`, project: rt.cache.worktrees.git.common_dir ?? top, where: snap.selfCard ?? basename(top) }
    if (JSON.stringify(await read($, shareAtom)) !== JSON.stringify(ctx)) await update($, shareAtom, () => ctx)
    const seen: SharedEntry[] = []
    if (ctx !== null) {
      const keys = (await $.store.keys()).filter(k => k.startsWith(SHARE_PREFIX)).slice(-MAX_READS)
      for (const key of keys) {
        const entry = readShared(key, await $.store.get(key), ctx, now)
        if (entry !== null) seen.push(entry)
      }
    }
    const shown = seen.sort((a, b) => b.at - a.at).slice(0, MAX_ENTRIES)
    if (JSON.stringify(await read($, othersAtom)) !== JSON.stringify(shown)) await update($, othersAtom, () => shown)
    if (shown.length > 0) await update($, nowAtom, () => now)
  } catch {
    $.ui.log(STORE_LOG, { to: 'debug' })
  }
}
```

### D3 `publishRuns` and `written` (wait.ts)
- Store errors are swallowed inside `publishRuns`, so they never reach `startRun` or `finishRun`. Those run inside
  `tool.call`'s try (`register.tsx:115-141`), where a throw would lose the run's bookkeeping.
- `written` is set only after a successful `set` and cleared only after a successful `delete`, so a failure is
  retried on the next tick.
```ts
/**
 * Spec H REQ-7: the session's running Bash runs under its own `runs-1:<session id>` key: written at a run's start
 * and end (`force`) and every 20 s while one runs, deleted when none does; a store error is swallowed.
 */
export async function publishRuns($: EngineInterface, force: boolean) {
  try {
    const ctx = await read($, shareAtom)
    const now = await $.clock.now()
    const entry = ctx === null ? null : sharedEntry(await read($, runsAtom), ctx, now)
    if (written !== null && (entry === null || ctx === null || written.key !== ctx.key)) {
      await $.store.delete(written.key)
      written = null
    }
    if (entry === null || ctx === null) return
    if (!force && written !== null && now - written.at < HEARTBEAT_MS) return
    await $.store.set(ctx.key, entry)
    written = { key: ctx.key, at: now }
  } catch {
    $.ui.log(STORE_LOG, { to: 'debug' })
  }
}
```
Call sites:
- the end of `startRun` and of `finishRun` (`force: true`);
- after the deny filter at `register.tsx:146` (`force: true`);
- the 2-second tick at `register.tsx:57`, after `pollRuns` (`force: false`).

### D4 `session.end`
```ts
/** Spec H REQ-7: `session.end` (`/clear` too): the ending session's key goes, and the next refresh keys the new id. */
export async function endShared($: EngineInterface, sessionId: string) {
  const key = `${SHARE_PREFIX}${sessionId}`
  if (written?.key === key) written = null
  await update($, shareAtom, () => null)
  await $.store.delete(key)
}
```
`register.tsx` calls it only when `rt.isActive`, with `.catch(() => undefined)`, and then returns `next(e)`.

### D5 Sweep (register.tsx)
- It runs in every activated session, delix or not. It writes nothing.
- It stops after the 64th delete.
```ts
/** Spec H REQ-7: at start, at most 64 `runs-1:` keys left by ended sessions go; no other key is touched. */
async function sweepShared($: EngineInterface) {
  try {
    const now = await $.clock.now()
    let deleted = 0
    for (const key of await $.store.keys()) {
      if (deleted >= MAX_DELETES) break
      if (!key.startsWith(SHARE_PREFIX)) continue
      if (!isSweepable(await $.store.get(key), now)) continue
      await $.store.delete(key)
      deleted += 1
    }
  } catch {
    $.ui.log(STORE_LOG, { to: 'debug' })
  }
}
```

### D6 History (K529)
`finishRun` and `followGates` read `history-1` with `.then(v => (v ?? {}) as History, () => null)`. When the read
rejects, they do not write `history-1`. The toast is unchanged.

### D7 Band (REQ-5 class 3)
- The class applies only when `snap.isDelix` and `snap.selfCard === null`.
- It shows the first run of the newest entry: icon `timer` in `ACCENT`, then one `<Text weight="semibold">` holding
  `` `${where} · ${label} ${clock(now − startedAt)}` ``.
- When `expectedMs` is set, a bar
  `k.bar('band-other-bar', 12, min(1, max(0, now − startedAt) / expectedMs), ACCENT)`.
- No counter. `+k`, where k = the number of runs across all shown entries minus 1. Then the Pano button.

### D8 Bekleme
- After "Yerel kapılar", a section `sectionHead(k, 'timer', ACCENT, 'Diğer oturumlar', n)`, where n = the number of
  run rows.
- One row per run, entries in `others` order and runs in entry order. Each row is a `Box` (row, gap 1) holding:
  - `<Text weight="semibold">` `` `${where} · ${label}` ``;
  - `<Text tabular>` `clock(now − startedAt)`;
  - when `expectedMs` is set, `k.bar('other-bar-' + i, 12, …, ACCENT)`, with i the flat row index;
  - when pass + fail > 0, the band's counter (`success` / `/` / `error` or `subtle`).
- Then the caption `Bilgi amaçlı; aynı projedeki öteki oturumların süren koşuları.`
- The section is not drawn when there are no rows. No new colour, icon or component.

## Edit anchors (base `c0b605d`)
`wc -l` at base: wait 156, register 227, views 728, types 182, plugin README 89, delix-board.md 244. Line numbers are
base numbers. Match the quoted content with the Edit tool; if a quoted line differs, stop with `NEEDS_CONTEXT`.

### A2 `wait.ts`
- Insert after line 10 `import { stepGate } from './gate'`:
  `import { HEARTBEAT_MS, SHARE_PREFIX, STORE_LOG, sharedEntry } from './share'`
- Insert after line 15 (`const gatesAtom = …`):
  `const shareAtom = atom({ plugin: 'delix-board', key: 'share' } as const, null, { shape: 'share-1' })`
- Insert after line 21 `const KEEP = 20`: a blank line, then
  `/** Spec H REQ-7: the key this module last wrote and when; publishRuns and endShared read it. */`
  `let written: { key: string; at: number } | null = null`
- Insert after line 32 `  await statusLine($)` (in `startRun`): `  await publishRuns($, true)`
- Lines 54–56 (in `finishRun`), from
  `    const history = ((await $.store.get(HISTORY_KEY).catch(() => undefined)) ?? {}) as History` through
  `    await $.store.set(HISTORY_KEY, history).catch(() => undefined)`. Replace them with:
  ```ts
      const history = await $.store.get(HISTORY_KEY).then(v => (v ?? {}) as History, () => null)
      if (history !== null) {
        history[run.label] = { durationMs: endedAt - run.startedAt, suites: counts.suites, checks: counts.pass + counts.fail }
        await $.store.set(HISTORY_KEY, history).catch(() => undefined)
      }
  ```
- Insert after line 58 `  await statusLine($)` (in `finishRun`): `  await publishRuns($, true)`
- Lines 151–153 (in `followGates`). Replace them the same way, with 6-space indent:
  `const history = await $.store.get(HISTORY_KEY).then(v => (v ?? {}) as History, () => null)`
  and `if (history !== null) { … }` around the two existing lines (`history[\`stop-gate:${e.id}\`] = …` and the
  `set`).
- Append after line 156 (the last `}`): a blank line, `publishRuns` (D3), a blank line, `endShared` (D4).

### A3 `register.tsx`
- Line 9 becomes `import type { Run, ShareCtx, SharedEntry, Snapshot, View } from '../types'`.
- Line 10 becomes `import { basename, findTop, newCache, readSnapshot } from './data'`.
- Insert after line 12 (`import { backgroundOutputPath, matchCommand } from './parse'`):
  `import { MAX_DELETES, MAX_ENTRIES, MAX_READS, SHARE_PREFIX, STORE_LOG, isSweepable, readShared } from './share'`
- Line 14 becomes
  `import { endShared, expected, finishRun, followGates, onAppended, patchRun, pollRuns, publishRuns, startRun } from './wait'`.
- Insert after line 22 (`const gatesAtom = …`): the `shareAtom` line from A2, then
  `const othersAtom = atom({ plugin: 'delix-board', key: 'others' } as const, [], { shape: 'others-1' })`
- Insert after line 38
  `    if (JSON.stringify(prev) !== JSON.stringify(next)) await update($, snapshotAtom, () => next)`:
  `    await lookShared($, rt.top, next, now)`
- Insert after line 44 (the `}` that closes `refresh`): a blank line, `lookShared` (D2), a blank line,
  `sweepShared` (D5).
- Line 57 `  $.clock.every(2000, () => pollRuns($).catch(() => undefined))` becomes:
  `  $.clock.every(2000, () => pollRuns($).catch(() => undefined).then(() => publishRuns($, false)))`
- Insert after line 57: `  void sweepShared($)`
- Insert after line 69 `    gates: await read($, gatesAtom),`: `    others: await read($, othersAtom),`
- Insert after line 146 `        await update($, runsAtom, list => list.filter(r => r.id !== id))` (the Bash hook;
  line 199 is the Agent one, leave it): `        await publishRuns($, true)`
- Insert after line 214 `  }).catch(($, e, next) => next(e))` (the one that closes `session.append`): a blank
  line, then
  ```ts
    on('session.end', async ($, e, next) => {
      if (rt.isActive) await endShared($, e.sessionId).catch(() => undefined)
      return next(e)
    }).catch(($, e, next) => next(e))
  ```

### A4 `views.tsx`
- Line 8 becomes `import type { Card, GateKind, GateTrack, Run, SharedEntry, Snapshot, View } from '../types'`.
- Insert after line 67 `  gates: Record<string, GateTrack>`: `  others: SharedEntry[]`
- Insert before line 417 `function bekleme(ctx: Ctx): RenderElement {`: `otherRows(ctx: Ctx): RenderElement | null`
  (D8), with the doc comment
  `/** Spec H REQ-7 Bekleme: the other sessions' running Bash runs of this project, newest entry first; informational. */`,
  then a blank line.
- Insert after line 435 `      {gateRows(ctx)}`: `      {otherRows(ctx)}`
- Line 673 (band doc comment) becomes:
  ``/** The band (REQ-5): the session's own running wait, else the first running local gate in scope (`selfCard`), else another session's newest run (only when `selfCard` is null, REQ-7), else the pending gates, else nothing (null). */``
- Insert after line 679 (`  const gates = …`): `  const others = snap?.isDelix && snap.selfCard === null ? ctx.others : []`
- Line 680 becomes `  if (!run && gates.length === 0 && others.length === 0 && pending.length === 0) return null`.
- Insert after line 717 `  }` (it closes `if (first) {`; line 718 is `  return (` before
  `{k.icon('lock', WARN)}`):
  ```tsx
    const newest = others[0]
    const shared = newest?.runs[0]
    if (newest && shared) {
      const rest = others.reduce((n, e) => n + e.runs.length, 0) - 1
      return (
        <Box flexDirection="row" gap={1} alignItems="center">
          {k.icon('timer', ACCENT)}
          <Text weight="semibold">{`${newest.where} · ${shared.label} ${clock(now - shared.startedAt)}`}</Text>
          {shared.expectedMs ? k.bar('band-other-bar', 12, Math.min(1, Math.max(0, now - shared.startedAt) / shared.expectedMs), ACCENT) : null}
          {rest > 0 ? <Text dimColor>{'+' + rest}</Text> : null}
          {open}
        </Box>
      )
    }
  ```

### A5 `types/index.d.ts`
- Insert after line 169 (`export type GateTrack = …`): a blank line, then
  ```ts
  /** Spec H REQ-7: what `refresh` hands wait.ts to publish this session's runs; null outside a delix project. */
  export type ShareCtx = { key: string; project: string; where: string }

  /** One shared run: an allowed label, numbers and times only (K523). */
  export type SharedRun = { label: string; startedAt: number; pass: number; fail: number; expectedMs: number | null }

  /** The `runs-1:<session id>` store value (K523). */
  export type SharedEntry = { v: 1; project: string; where: string; at: number; runs: SharedRun[] }
  ```
- Insert after line 179 `      gates: Shaped<Record<string, GateTrack>>`:
  `      share: Shaped<ShareCtx | null>` and `      others: Shaped<SharedEntry[]>`
- Delete nothing.

### A8 `plugins/delix-board/README.md`
- Line 54 (the `bekleme` row): append before the last `|`:
  `; Diğer oturumlar (other sessions): the running Bash runs of the project's other sessions, informational`
- Insert after line 71 (`when a gate seen running ends. … whether the card can close.`) a blank line and this
  paragraph, as written:
```text
In a delix project the board also shares each session's running Bash runs with the project's other sessions (the
main checkout and its worktrees) through its own store, a JSON file of the plugin under your Claude Code
configuration directory (mode 0600). A session writes only its own key, `runs-1:<session id>`: per run the label,
the start time, the pass and fail counts and the expected duration. A pattern of your own (`extraPatterns`) is
written as `özel desen`; no command text, output or file path is written. The key is written when a run starts
or ends and every 20 seconds while one goes on, and deleted when none runs or the session ends (`/clear` too).
Another session's entry older than 60 seconds is not shown, and one older than an hour is deleted when a session
starts. Bekleme lists these runs under Diğer oturumlar (other sessions). The band shows the newest one after a
running local gate and before pending gates, only in a session that is not a card worktree's:
`T076 · run_all.sh 0:42`. Another session's run brings no toast and no history. The line is informational: any
process running as you can write the store. Known limit: the expected durations (`history-1`) are one key shared
by every session and project; when two sessions finish runs a few milliseconds apart, the last write wins and
one label's estimate comes a run late. When the store cannot be read, no history is written.
```

### A9 `docs/spec/delix-board.md` (Turkish)
- Line 82 (`  satırlar. Beklenen toplam … (`$.store`, oturumlar arası). İlk koşuda`): replace with these two lines:
```text
  satırlar. Beklenen toplam ve süre, aynı etiketin son başarılı koşusundan (`$.store`, oturumlar arası; aynı
  klasördeki iki oturumda ölçüldü, Spec H K521; worktree oturumları kod okumasıyla, K525). İlk koşuda
```
- Insert after line 100 (`  amaçlıdır; kararı Stop kapısı verir (K490).`):
```text
- **Öteki oturumlar (Spec H REQ-7, T076).** delix projesindeki her etkin oturum, süren Bash koşularını (alt
  ajanları değil) `$.store`'da kendi anahtarına yazar: `runs-1:<oturum kimliği>` =
  `{ v: 1, project, where, at, runs }`. `project` git common dir'idir (ana checkout ve worktree'lerinde aynı;
  yeni git çağrısı yok, K528), `where` oturumun kartı, yoksa klasör adı; `runs` en çok 5 koşu, her biri yalnız
  etiket, başlangıç, GEÇTİ ve KALDI sayısı ve beklenen süre. Etiket yerleşik desen adı ya da `özel desen`'dir,
  çünkü `extraPatterns` etiketi komut metninin kendisidir; komut metni, çıktı ve dosya yolu yazılmaz. Anahtar
  koşu başlarken ve biterken, koşu sürdükçe 20 sn'de bir yazılır; süren koşu kalmayınca ve oturum bitince
  (`/clear` dahil) silinir. Okuyan oturum her tazelemede `runs-1:` önekli son 20 anahtarı okur; aynı projenin
  60 sn'den taze, başka oturuma ait girdisini alan alan denetler (yeni nesne, izinli etiket, sonlu sayılar;
  `where` `T\d{3}` ya da en çok 40 karakterlik güvenli ad değilse `?`) ve en yeni 10 girdiyi `others`
  atomunda tutar. Açılışta 1 saatten eski ya da 60 sn'den fazla ileri tarihli en çok 64 `runs-1:` anahtarı
  silinir. Bekleme hepsini gösterir, band yalnız kart worktree'si olmayan oturumda (K522); toast ve geçmiş
  yok, store hatası yutulur. Oturumlar arası paylaşım aynı klasördeki iki oturumda ölçüldü (K521); worktree
  oturumları kod okumasıyla (K525, K526). Bilinen sınır (K524): `history-1` tüm oturumların ve projelerin
  ortak anahtarıdır; iki oturum birkaç ms arayla geçerse son yazan kazanır ve bir etiketin tahmini bir koşu
  gecikir. `history-1` okunamazsa yazılmaz (K529).
```
- Insert after line 135 (`başlangıçtan beri geçen süre. Bilgi amaçlıdır.`):
```text
Altında **Diğer oturumlar** (Spec H REQ-7): aynı projedeki öteki oturumların süren Bash koşuları, `yer · etiket`,
süre, beklenen süre varsa çubuk, sayım varsa GEÇTİ/KALDI; en yeni girdi önce. Bilgi amaçlıdır.
```
- Lines 149–150 (`oturumda yalnız kendi kartı; (3) bekleyen kapı …` and ``(`next(e)`). Sağda "Panoyu aç" …``):
  replace with:
```text
oturumda yalnız kendi kartı; (3) kart worktree'si olmayan oturumda aynı projedeki öteki oturumun süren koşusu
`T076 · run_all.sh 0:42` (en yeni girdinin ilk koşusu; beklenen süre varsa mini çubuk, kalan koşu sayısı `+k`;
Spec H REQ-7); (4) bekleyen kapı varsa "2 kapı bekliyor: T011 kilit · T012 merge"; (5) yoksa band boş (`next(e)`).
Sağda "Panoyu aç" düğmesi. `hasSurvey` iken çekilir. delix projesi değilse ve koşu yoksa hiç görünmez.
```
- Insert after line 194 (`- Okunan dosyalar proje içi; çıktı dosyası yolu yalnız Bash sonucundan gelir.`):
```text
- `$.store` (eklentinin kullanıcı yapılandırma dizinindeki 0600 JSON dosyası, K526) yalnız `history-1`'i ve delix
  projesinde oturumun kendi `runs-1:<oturum kimliği>` anahtarını yazar (Spec H REQ-7); komut metni, çıktı ve dosya
  yolu yazılmaz, öteki oturumların girdisi güvenilmez JSON olarak alan alan denetlenir.
```
- Insert after line 220 (`                                  yerel kapı durumu (Spec H)`):
  - `  hooks/share.ts`, padded with spaces so the description starts at column 35 (like the lines above), then
    `saf (I/O yok): öteki oturumlarla paylaşılan koşu girdisi, okuma ve temizlik`;
  - a second line: 34 spaces, then `kuralları (Spec H REQ-7)`.
- Insert after line 225 (`  tests/gate.test.ts              Spec H …`): `  tests/share.test.ts`, padded to column
  35, then `Spec H REQ-7, REQ-5 sınıf 3 (öteki oturumlar)`.

## Tests (`plugins/delix-board/tests/share.test.ts`, 13 new)

**Unit fixtures:**
- `NOW = 1_900_000_000_000`; `PROJECT = '/q/.git'`.
- `CTX = { key: 'runs-1:a', project: PROJECT, where: 'T076' }`;
  `CTXQ = { key: 'runs-1:l', project: PROJECT, where: 'q' }`.
- `RUN(over: Partial<Run>): Run`: a running bash `run_all.sh`, command `'bash tests/run_all.sh'`,
  `startedAt NOW−5000`, `taskId 't1'`, `outputPath '/tmp/t1.output'`, `tail ['ok']`, `pass 2`, `fail 1`,
  `expectedMs 60_000`, everything else as `register.tsx:118-136`, then `...over`.
- `srun(label, startedAt, pass = 0, fail = 0, expectedMs = null)`.
- `entry(where, at, runs, project = PROJECT) = { v: 1, project, where, at, runs }`.

**Helper `shareWorld(on, o)`.** `o = { top, t0, disk, id, store?: [string, string][], rejectGet?: string[], repo?:
'q' | 'z' }`. It returns `{ toasts, logs, ops, store, now, ids }`.
- `mock.clock(on, { now: t0 })`. Do **not** use `mock.store`: these tests need a call log and a rejecting `get`, and
  the kit documents no order for two hooks on one event from one `on`. The store is the test's own four hooks over
  `store: Map<string, string>` (JSON text, seeded from `o.store` in order):
  - `store.get`: push `'get ' + key`; if `rejectGet` has the key, `throw new Error('store locked')` (as
    `gate.test.ts:204` throws in a hook); else `{ value: text === undefined ? undefined : JSON.parse(text) }`;
  - `store.set`: push `'set ' + key`; `store.set(key, JSON.stringify(e.value))`; `{ value: undefined }`;
  - `store.delete`: push `'delete ' + key`; `{ value: undefined }`;
  - `store.keys`: push `'keys'`; `{ value: [...store.keys()] }`.
- `ids = { current: o.id }`. Answer `on('session.id', () => ({ value: ids.current }))`, as `gate.test.ts:233`
  answers `session.cwd`. Also `on('session.end', (_, e) => ({ sessionId: e.sessionId }))` and
  `on('ui.log', (_, e) => { logs.push(e.text); return { value: undefined } })`.
- Everything else as `gateWorld` (`gate.test.ts:186-233`):
  - `repo 'q'` (default): `--show-toplevel` gives `top`; `--git-common-dir` gives `/q/.git`; `-z` gives `/q`
    (main), `/q/.claude/worktrees/t076` (t076) and `/q/.claude/worktrees/t075` (t075).
  - `repo 'z'`: top `/z`, common `/z/.git`, one worktree `/z`, no files.
- Base disk:
  - `/q/docs/delix/STATE.json` =
    `{"cards":{"T075":{"status":"in_progress","tier":2},"T076":{"status":"in_progress","tier":2},"T077":{"status":"open","tier":3}},"waves":[{"wave":43,"cards":["T075","T076","T077"]}]}`;
    T077 gives the band one pending lock;
  - `.delix/card` in t076 and t075; no worktree `delix.json`, so the gate's N = 1.
- Root `/q`, not `/p`, and times `T(i) = 1.9e12 + i·1e8`, rising per test. The board's caches and `written` live as
  long as the module.
- `bg(id)` = the background answer of `gate.test.ts:341-344` with that id. `done(id)` = the `completed` task
  notification of `gate.test.ts:353-358`.
- `PASS = '$ pytest -q\nok\n[exit 0]\n\n'`.
- Every test that starts a Bash run ends it (`done` or `session.end`), so `written` is null at its end.
- Write the ESC character as `\u001B`, never raw.

**Session ids:** `a` = top t076 (selfCard T076); `l` = top `/q` (lead, selfCard null); `t75` = top t075; `z` = top
`/z` (not delix).

- **S1 yayın ve bitiş** (a).
  - Unit: `sharedEntry([RUN({}), RUN({ id: 'g', kind: 'agent', label: 'delixcrew:qa' }), RUN({ id: 'p', status:
    'passed' })], CTX, NOW)` toEqual `{ v: 1, project: PROJECT, where: 'T076', at: NOW, runs: [{ label:
    'run_all.sh', startedAt: NOW − 5000, pass: 2, fail: 1, expectedMs: 60_000 }] }`.
  - Unit: `sharedEntry([], CTX, NOW)` is null; 7 running bash runs give the first 5.
  - Integration: background `bash tests/run_all.sh` (`bg('b1')`). `JSON.parse(store.get('runs-1:a'))` toEqual
    `{ v: 1, project: '/q/.git', where: 'T076', at: t0, runs: [{ label: 'run_all.sh', startedAt: t0, pass: 0, fail:
    0, expectedMs: null }] }`. The text contains neither `tests/` nor `/tmp/`.
  - `done('b1')`: `runs-1:a` is gone.
  - `advance(1000)`, start it again: the key is back. `$.session.end({ reason: 'clear', sessionId: 'a', resume: {
    id: 'a' } })`: gone. Set `ids.current = 'a2'`, `advance(6000)`: `runs-1:a2` exists and `runs-1:a` does not. The
    kit raises `session.end` as a hook chain; if the timers stop after it, stop with `NEEDS_CONTEXT`.
  - `done('b1')`: `runs-1:a2` is gone.
- **S2 özel desen** (a; options `{ options: { extraPatterns: 'deploy.*' } }`).
  - Unit: a run with label `'deploy --token x'` gives label `'özel desen'`.
  - Integration: background `deploy --token x`. The stored label is `'özel desen'`; the stored text contains neither
    `token` nor `deploy`. Then `done`.
- **S3 lead band'i** (l).
  - Store `runs-1:b` = `entry('T076', t0 − 5000, [srun('run_all.sh', t0 − 42_000, 3, 0, 600_000)])`.
  - Band on both surfaces: `'T076 · run_all.sh 0:42'`, a terminal `Raster`, no /kapı bekliyor/.
  - `advance(4000)`: `'T076 · run_all.sh 0:46'`.
  - Bekleme on both surfaces: `'Diğer oturumlar'`, `'T076 · run_all.sh'`, `'0:46'`.
  - `toasts` toEqual `[]`.
- **S4a gösterilmeyenler: stale, other project, own key** (l).
  - Store: `runs-1:old` (at t0 − 61_000), `runs-1:other` (project `/other/.git`), `runs-1:l` (at t0 − 1000).
  - Band on both surfaces: /kapı bekliyor/ and no /run_all\.sh/. Bekleme has no `'Diğer oturumlar'`.
  - Unit, with CTXQ: `readShared` gives an entry at NOW − 59_999 and at NOW; null at NOW − 60_000, at NOW + 1, for
    project `/other/.git`, for key `runs-1:l`, and for `v: 2`.
- **S4b gösterilmeyenler: card worktree** (t75). Store `runs-1:b` as in S3. Band on both surfaces: /kapı bekliyor/
  and no /run_all\.sh/. Bekleme: `'Diğer oturumlar'` and `'T076 · run_all.sh'`.
- **S4c gösterilmeyenler: not delix** (z, repo `z`).
  - Store `runs-1:b` with project `/z/.git`. Start, `now.settle()`, then `ops.length = 0`.
  - Background `bash tests/run_all.sh`, `advance(8000)`.
  - No op is `keys`, `set …`, `delete …` or `get runs-1:…`.
  - Bekleme on both surfaces: `'run_all.sh'` and no `'Diğer oturumlar'`.
- **S5 heartbeat** (a; `{ timeoutMs: 15_000 }`).
  - Background run; 45 × `advance(2000)`. After each, `now.now() − JSON.parse(store.get('runs-1:a')).at` < 25_000.
  - `set runs-1:a` happens exactly 5 times (t0, +20, +40, +60, +80 s). Then `done`.
- **S6 alt ajan paylaşılmaz** (a).
  - Unit: `sharedEntry([agent running, bash passed], CTX, NOW)` is null.
  - Integration: `tool.call` answers `{ result: { status: 'async_launched', agentId: 'ag1', description: 'review',
    prompt: 'p', outputFile: '/tmp/ag1.output' } }`; `agent.list` answers `{ value: [{ id: 'ag1', description:
    'review', type: 'delixcrew:qa', status: 'running' }] }`.
  - `$.tool.call({ tool: 'Agent', description: 'review', prompt: 'p', subagent_type: 'delixcrew:qa' })`, then 5 ×
    `advance(2000)`.
  - The band (desktop) has `'delixcrew:qa'`. No op starts with `set ` or `delete `.
- **S7 temizlik** (l).
  - Store, in order: `history-1`, `runs-1:c` (at t0 − 3_601_000), `runs-1:d` (t0 − 61_000), `runs-1:e` = `'[]'`,
    `runs-1:f` (t0 + 120_000).
  - After start and `settle()`: the delete ops equal `['delete runs-1:c','delete runs-1:e','delete runs-1:f']`; the
    keys equal `['history-1','runs-1:d']`.
  - Unit `isSweepable`:
    - true for `null`, `{ at: 'x' }`, NOW − 3_600_000 and NOW + 60_001;
    - false for NOW − 3_599_999, NOW + 60_000 and `{ v: 2, at: NOW }`.
- **S8 okuma ve silme sınırı** (l; `{ timeoutMs: 15_000 }`).
  - Store: 100 × `runs-1:s<i>` (at t0 − 7_200_000), then 30 × `runs-1:f<i>` (`entry('w<i>', t0 − 1000,
    [srun('build.sh', t0 − 10_000)])`).
  - After start and `settle()`: the delete ops are exactly `delete runs-1:s0` … `s63` (64 of them).
  - `ops.length = 0`, `advance(4000)`: exactly 20 `get runs-1:` ops, `f10` … `f29`.
  - Band: `'w10 · build.sh 0:14'` and `'+9'`.
- **S9 kötü değer** (l). Store:
  - `runs-1:x` = `{ v: 1, project, where: '\u001B[2J' + 'x'.repeat(200), at: t0 − 2000, runs: [ { label:
    'run_all.sh', startedAt: 'abc', … }, { label: 'rm -rf ~', startedAt: t0 − 5000, … }, srun('run_all.sh', t0 −
    30_000, 1), srun('build.sh', t0 − 20_000, 0, 0, 60_000), srun('özel desen', t0 − 10_000, 0, 2) ] }`;
  - `runs-1:w5` (valid but `where: 5`); `runs-1:ro` (`runs: {}`); `runs-1:nu` = `'null'`;
  - `runs-1:pr` = `'{"__proto__":' + JSON of a valid entry with where T092 + '}'`.
  - Bekleme on both surfaces: `findAll` of /^\? · / gives exactly
    `['? · run_all.sh','? · build.sh','? · özel desen']`; no Text /T09[12]|rm -rf/.
  - Band: `'? · run_all.sh 0:30'` and `'+2'`. Pano has Button `card-T076`. `logs` toEqual `[]`.
  - Unit: `readShared` of X (via `JSON.parse`) gives where `'?'` and 3 runs. A `Proxy` whose `get` throws gives null
    without throwing. Where `'a'.repeat(40)` is kept; `'a'.repeat(41)` gives `'?'`. An extra field on the entry or a
    run is not in the result (exact `toEqual`).
- **S10 okunamayan geçmiş** (a; `rejectGet ['history-1']`).
  - t076 result `''` at t0 − 1000.
  - Foreground `bash tests/run_all.sh` answering `{ result: { stdout: 'ok\n', stderr: '', interrupted: false } }`:
    a toast matches /run_all\.sh bitti/.
  - PASS at t0 + 3000, `advance(4000)`: a toast `'delix · T076 yerel kapı geçti · 4 sn'`.
  - There is no `set history-1` op, and there are at least 2 `get history-1` ops.
- **S11 REQ-5 order** (l).
  - t076 result `''` at t0 − 3000. Store `runs-1:b` = `entry('T076', t0 − 1000, [srun('build.sh', t0 − 50_000)])`.
  - Band: `'T076 · yerel kapı 0:03'` and no /build\.sh/.
  - PASS at t0 + 1000, `advance(4000)`: `'T076 · build.sh 0:54'`, no /kapı bekliyor/, no /yerel kapı/.
  - `advance(60_000)`: /1 kapı bekliyor/ and no /build\.sh/.

**Red before the change:** S1–S3, S4a, S4b, S5–S11 (12 tests). S4c passes on the base code: it asserts only
absences.

## Global Constraints (verbatim from the spec)
- §2 out of scope: "Öteki oturumların koşuları için toast, geçmiş yazımı ve `delixcrew:*` alt ajan satırları (K522);
  CI sonucunu oturumlar arasında paylaşmak; `history-1`'in göçü ve projeler arası etiket çakışması". "delix-board
  sürüm artışı ve H'nin CHANGELOG maddesi: G ve H için ortak 🔐 sürüm kartı".
- REQ-7: "`command`, `tail`, `outputPath`, `taskId` yazılmaz." "fonksiyon throw etmez, yalnız listelenen alanlarla
  yeni nesne kurar." "Başka önekli anahtara dokunulmaz." "Toast yok, geçmiş yazılmaz. Store hatası yutulur; debug
  loga yalnız sabit sınıf (`store`) yazılır." "`Snapshot` değişmez."
- §6: "REQ-7 (T076, Tier 2): korumalı yola, `plugin.json`'a ve `userConfig`'e dokunmaz; ağ ve süreç yok, yalnız
  `$.store` … ve yalnız delix projelerinde."
- K528: "Proje kimliği yeni git çağrısı açmaz, `worktrees()`'ın `common_dir`'ini kullanır (bütçe 4 + 3N değişmez)."
- Design: no DESIGN.md; the tokens are `gfx.tsx` and `docs/spec/delix-board.md` §7. Only `gfx.tsx` exports; no new
  colour, icon, component or emoji.

## Steps
1. **Baseline.** `claude plugin test plugins/delix-board` → 68 pass, 0 fail, 2 files; otherwise stop with
   `NEEDS_CONTEXT`. Check `wc -l` against the anchors.
2. **Interface first.** Apply A5. Create `share.ts` with D1's imports and constants, and the three functions each
   throwing `new Error('T076: not implemented')`. Run: 68 pass.
3. **Red.** Write `share.test.ts` and run it. Expect 69 pass and 12 fail; the 12 are the names under "Red before the
   change". If the total is not 81, stop with `NEEDS_CONTEXT`.
4. **Green.** Write the D1 bodies, then A2, A3, A4. Run: 81 pass, 0 fail. If an old test fails (for example on an
   unanswered `session.id` or `ui.log`), do not change it: stop with `NEEDS_CONTEXT` and quote the failure.
5. Apply A8 and A9.
6. Run Verification and write its output to `.delix/evidence/verification.txt`, one block per command.
7. **Commit and open the PR**, each command in its own call:
   - `git add` with the 8 paths by name.
   - `git commit -m "T076: delix-board öteki oturumların süren koşuları (Spec H REQ-7, REQ-5 sınıf 3)"`
   - `git push -u origin HEAD`
   - Write `.delix/pr-body.md` with the Write tool, holding `## How I tested`.
   - `gh pr create --title "<subject>" --body-file .delix/pr-body.md`

## Verification command → expected output
- `claude plugin test plugins/delix-board` → 81 pass, 0 fail, 3 files. `claude plugin validate plugins/delix-board`
  → passes.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0. `claude plugin validate .` → exit 0.
- `git diff --name-only origin/main...HEAD` → exactly the 8 Files paths.
- `git diff --quiet origin/main...HEAD -- CHANGELOG.md README.md README.tr.md site scripts tests/fixtures/board_parity.json plugins/delix-board/.claude-plugin plugins/delix-board/hooks/hooks.json plugins/delix-board/hooks/parse.ts plugins/delix-board/hooks/gfx.tsx plugins/delix-board/hooks/data.ts plugins/delix-board/hooks/gate.ts plugins/delix-board/tests/board.test.tsx plugins/delix-board/tests/gate.test.ts plugins/delix-board/tests/fixtures.ts plugins/delix-board/tests/board_parity.ts`
  → exit 0.
- `grep -cE "from 'claude-code'|\\$\\.|\\.(command|tail|outputPath|taskId)\\b" plugins/delix-board/hooks/share.ts` →
  `0`.
- `git diff -U0 origin/main...HEAD -- plugins/delix-board/hooks | grep '^+' | grep -cE 'process\.run|fs\.write|http'`
  → `0`.
- `grep -cF "shape: 'share-1'" plugins/delix-board/hooks/register.tsx plugins/delix-board/hooks/wait.ts` → `1` each.
  `grep -cF "shape: 'others-1'" plugins/delix-board/hooks/register.tsx` → `1`.
  `grep -cF "shape: 'snapshot-6'" plugins/delix-board/hooks/register.tsx` → `1`.
- `git diff origin/main...HEAD -- plugins/delix-board/types/index.d.ts | grep -c '^-[^-]'` → `0`.
- Raw control or format characters:
  `python3 -c "import sys,unicodedata as u; [print(f, sum(1 for c in open(f,encoding='utf-8').read() if c != '\n' and u.category(c) in ('Cc','Cf'))) for f in sys.argv[1:]]" plugins/delix-board/hooks/share.ts plugins/delix-board/tests/share.test.ts`
  → `0` for both.
- Doc line lengths:
  - `git diff -U0 origin/main...HEAD -- plugins/delix-board/README.md docs/spec/delix-board.md | python3 -c "import sys; [print(len(l)) for l in sys.stdin.read().splitlines() if l.startswith('+') and not l.startswith(('+++','+|')) and len(l) > 121]"`
    → no output.
  - `git diff -U0 origin/main...HEAD | LC_ALL=C awk '/^\+/ && !/^\+\+\+/ && / $/'` → no output.

## Review Focus
- **`readShared` fails closed:** no spread or `Object.assign`; the `__proto__` entry and the `Proxy` are covered;
  `where` and label allowlists; `now − at` boundaries.
- **`publishRuns` rules:** delete before write when the key changes; heartbeat at ≥ 20 s; `written` changes only
  after a successful store call; store errors never break run bookkeeping; the agent and denied paths
  (`register.tsx:146` has no test: the kit's deny comes from `classic.PreToolUse`).
- Nothing that comes from a command reaches the store: S1 and S2, and the grep above.
- The sweep touches only `runs-1:`, deletes at most 64, and does not treat `v` alone as a reason.
- Scope: Bekleme shows every entry; the band shows them only when `selfCard === null`; nothing is shared outside
  `isDelix` (S4c).
- K529 applies on both history paths (S10).
- No git or process call is added (the K257 budget tests stay unchanged). The 68 old tests stay green without edits.

## Don'ts
- Untouchable: `parse.ts`, `gfx.tsx`, `data.ts`, `gate.ts`, `plugins/delix-board/hooks/hooks.json`,
  `plugins/delix-board/.claude-plugin/**`; `board.test.tsx`, `gate.test.ts`, `fixtures.ts`, `board_parity.ts`,
  `tests/fixtures/board_parity.json`; `scripts/**`, `docs/delix/**`, `CHANGELOG.md`, root `README.md`,
  `README.tr.md`, `site/**`.
- No new dependency.
- No secret-shaped literal in tests: the push may be gitleaks-scanned if T077 has landed.
- If an existing test fails, do not change it: stop with `NEEDS_CONTEXT`.

## Out of scope
- REQ-3, REQ-4, the CI classes of REQ-5, `githubChecks`, the root docs and the site: T075.
- CHANGELOG and version: the shared 🔐 release card.
- The real-channel desktop check (§7 DoD, K525): the release card.
- Migrating `history-1` or keying it per label (K524).

## Report contract
`.delix/report.md` (≤ 1K tokens) holds: the status token; the baseline count, the red and green counts, and the names
of the red tests; the Verification outputs (also in the evidence file); the `**PR:**` line and the branch;
assumptions; every hook denial. Do not write `STATE.json`. Read only this card and spec §3–§6 and §9.

## Review findings (filled by the lead)
- Round 1 (head `72cd98b`, 2026-12-02): deterministic gates green: CI `check` and `test` passed; the Stop gate's two
  commands `[exit 0]`; the lead's run from `git archive 72cd98b` 81 pass, 0 fail, `claude plugin validate` passed; no
  protected path, no existing test file changed. qa **ACCEPT** (P0 0, P1 0; two "unsure" notes, not findings).
  security **FIX**: one Low on documentation (a security sentence of A8/A9 is wider than the code; the sentence comes
  from this card's own text, not from the implementer), two "unsure" notes on existing behaviour. The lead reproduced
  the Low in a scratch copy of the head. Details stay in the lead's out-of-repo note (K418) until the maintainer
  decides. P2: none.
- Round 1 fix (maintainer's decision in chat, 2026-12-02): fix the Low in this card, documentation only: the store
  sentence in `docs/spec/delix-board.md` §8 and the store paragraph of the plugin README now name what `runs-1:` and
  `history-1` really hold, and that every session sweeps stale `runs-1:` keys. The exact text went to the
  implementer session in the fix message; code and tests do not change.
- Round 2 (head `3c5c712`, comprehensive, 2026-12-02): the fix commit's two files are byte for byte the lead's
  prototype (sha256). CI `check` and `test` passed; the lead's run from `git archive 3c5c712` 81 pass, 0 fail,
  validate passed. The Stop gate's suite failed once on a hook timing test (`tests/hook_tests.sh`, 0.141 s against
  0.1 s, machine load about 22); `scripts`, `tests` and `hooks` are identical to main, the same file run alone
  failed 1 of 3 times under that load, CI passed: a new event of intake I050 (`T076.R2.1`), not a card finding.
  qa **ACCEPT** (P0 0, P1 0, P2 0). security **CLEAN** (round-1 Low closed; two documentation wording notes on
  §5 and the README's fallback path, not findings, kept in the lead's note for the release card).
