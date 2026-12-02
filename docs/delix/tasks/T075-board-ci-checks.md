# T075 — delix-board: GitHub CI line (githubChecks), band classes 4–5, K520

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T075 | M | 3 | frontend | 42 | open |

**🔐 Approved:** 2026-12-02 tahircengiz

> Tier 3 🔐: this card modifies the protected path `plugins/delix-board/.claude-plugin/plugin.json`
> (`docs/delix/delix.json:17`, `plugins/*/.claude-plugin/**`; Spec H §6). It also adds a process (`gh`) that reaches
> the network, behind an option that is off by default. `plugins/delix-board/hooks/hooks.json` stays as it is.
> Filled by the lead at dispatch (2026-12-02):
> - Anchors are at base `713ee17`; the lead checked every quoted line with `git show 713ee17:<file> | sed -n <n>p`.
> - Baseline `claude plugin test plugins/delix-board` = **81 pass, 0 fail** (3 files); `bash tests/site_tests.sh` passes.
> - No CHANGELOG change (K511). The version stays 0.1.7.
> - Architect job B on `713ee17`; job C: no conflict (all other cards `accepted`; the Spec G draft is not approved,
>   so H does not wait for its T073, K493). Proposals P1–P17 are accepted as D9 writes them (K553).
> - Lead pre-check (2026-12-02, `git archive 713ee17` copy, the card applied by a script that reads only this card):
>   D1, A1–A7 give 82 pass, 0 fail (the 81 old tests unchanged, plus U11); `claude plugin validate` passes. A8–A13
>   give `site_tests` passing. Two kit facts were measured and changed C9 and C16 (K551, K552).
> - Intake I046 is not in this card (maintainer, gate 1, K555): no sentence about gate commands with a line break.
> - The lead's prototype gives these after-sha256 prefixes (reference for the review, not a gate): `ci.ts`
>   `e053a10f708b`, `data.ts` `8394cc6aeae8`, `gate.ts` `0b760a45e182`, `register.tsx` `4b4761cea265`, `views.tsx`
>   `a4f1ebb78fae`, `types/index.d.ts` `20f4e0e2865c`, `plugin.json` `9796ab517264`, `gate.test.ts` `3eac72eb16bd`,
>   plugin README `8892ccca2718`, `docs/spec/delix-board.md` `48bcfbebbe88`, `README.md` `0c0a70abf8b9`,
>   `README.tr.md` `e5c4e8d7f19b`, `site/usage.html` `f5900ddd85c2`, `site/tr/usage.html` `8c76c82017b5`.

**Goal (1 sentence):** The new `githubChecks` option is off by default and read once. When it is on, delix-board
reads origin's github.com repository id on each 20-second look. Every 60 s it runs one exact, read-only
`gh pr checks` call for each due PR of the open cards in scope. It lists each result in Bekleme under "GitHub CI" and
shows a failed CI, else a running CI, in the band after other sessions' runs and before pending gates. It toasts once
when a PR's checks stop being pending. It applies K520 to `gateState` and updates the plugin docs, root docs and site.

**Spec:** `docs/delix/specs/H-board-ci-status.md`:
- REQ-3, REQ-4, REQ-5 classes (4) and (5), and REQ-6 (the T075 sentences);
- the §4 rows `ci.ts`, the git argv for the repository id, `userConfig githubChecks`, `Snapshot.slug`, the `ci` atom;
- §5 and §6;
- decisions K497–K499, K502–K504, K507, K508, K510, K513, K520 and K527.

**Docs/site:** in this card:
- `plugins/delix-board/README.md` and `docs/spec/delix-board.md` (REQ-6);
- the sentence "no `git fetch` and no `gh`" in `README.md`, `README.tr.md`, `site/usage.html` and `site/tr/usage.html`.

CHANGELOG and version go to the shared 🔐 release card (K511). The site index pages are not touched.

## Files (disjoint ownership)
- Create: `plugins/delix-board/hooks/ci.ts` (D1)
- Modify: `plugins/delix-board/hooks/data.ts` (A1)
- Modify: `plugins/delix-board/hooks/gate.ts` (A2, K520)
- Modify: `plugins/delix-board/hooks/register.tsx` (A3)
- Modify: `plugins/delix-board/hooks/views.tsx` (A4)
- Modify: `plugins/delix-board/types/index.d.ts` (A5)
- Modify 🔐: `plugins/delix-board/.claude-plugin/plugin.json` (A6)
- Test (modify, append only): `plugins/delix-board/tests/gate.test.ts` (A7)
- Test (create): `plugins/delix-board/tests/ci.test.ts`
- Modify: `plugins/delix-board/README.md` (A8), `docs/spec/delix-board.md` (A9), `README.md` (A10),
  `README.tr.md` (A11), `site/usage.html` (A12), `site/tr/usage.html` (A13)
- Every other file stays byte for byte; Don'ts names them. (No path is written in this section other than the
  15 above, because the write gate reads every backticked path here as a Files entry.)

## Interfaces
- **Consumed, unchanged:**
  - `parse.ts`: `cut` (`parse.ts:819-822`), `OPEN_STATUSES` (`parse.ts:21`).
  - `data.ts`: `utf8Bytes` (`data.ts:60`), `GIT`, `common` (`data.ts:182-183`), `list` (`data.ts:186`; `list[0]` is
    the main checkout).
  - `gfx.tsx`: `ACCENT`, `BAD`, `GOOD`, `MERGE`, `WARN`, icons `x` and `merge`.
  - From T074 and T076 (K527): `Snapshot.selfCard`, `Ctx.gates`, `Ctx.others`, band classes (1)–(3) and (6).
- **Produced:**
  - `ci.ts` (pure: no `$`, no import from `claude-code`):
    - constants `CI_ROUND_MS`, `CI_MAX_PER_ROUND`, `CI_RECHECK_MS`, `CI_TIMEOUT_MS`, `CI_MAX_BYTES`, `MAX_FAILED`,
      `CI_ENV`, `CI_LOG`;
    - types `CiTarget`, `CiKind`;
    - `repoSlug(url): Slug | null`;
    - `prNumber(pr: string | number | null, slug): string | null`;
    - `ciTargets(cards, selfCard, slug): CiTarget[]`;
    - `ciDue(targets, rows, now): CiTarget[]`;
    - `checksArgv(n, slug): string[]`;
    - `parseChecks(stdout, exitCode): CiSummary | null`;
    - `ciKind`, `ciText`, `ciToast`, `rejectClass`.
  - Types:
    - `Slug = { owner; name }`;
    - `CiSummary = { pass; fail; pending; failed: string[] }`;
    - `CiRow = { pr; at; checks: CiSummary | null }`;
    - `Card.statePr`, `Snapshot.slug`;
    - `PluginState.ci: Shaped<Record<string, CiRow>>` (shape `ci-1`);
    - `Ctx.ci`.
  - Atom `snapshot` shape `snapshot-6` → `snapshot-7` (K513).
  - `data.ts`: `readSnapshot($, top, cache, now, github = false)`; `Cache.worktrees.slug`.
  - `userConfig.githubChecks` (boolean, default false).
  - Debug line `CI_LOG + <class>`.

## Lead decisions (D)

### D1 `ci.ts` (target text; write no `$.` and no `process.` in comments)
```ts
// Spec H REQ-3, REQ-4: the GitHub CI line. Pure: no I/O; data.ts reads the repository id with repoSlug,
// register.tsx runs `gh` with checksArgv and reads its output with parseChecks; views.tsx draws ciText.

import type { Card, CiRow, CiSummary, Slug } from '../types'
import { OPEN_STATUSES, cut } from './parse'

export const CI_ROUND_MS = 60_000
export const CI_MAX_PER_ROUND = 10
export const CI_RECHECK_MS = 300_000
export const CI_TIMEOUT_MS = 10_000
export const CI_MAX_BYTES = 1_048_576
export const MAX_FAILED = 5
/** K499: set over the host environment: no prompt, no update check, no colour, no debug output. */
export const CI_ENV: Readonly<Record<string, string>> = { GH_PROMPT_DISABLED: '1', GH_NO_UPDATE_NOTIFIER: '1', NO_COLOR: '1', GH_DEBUG: '0' }
/** REQ-3: the debug line's fixed prefix; only a class (`timeout`, `enoent`, `exit <k>`, `parse`) follows it. */
export const CI_LOG = 'delix-board: CI failed: '

const PREFIXES = ['https://github.com/', 'git@github.com:', 'ssh://git@github.com/']
const PART_RE = /^[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}$/
const PR_RE = /^#?(\d{1,7})$/
const DIGITS_RE = /^\d{1,7}$/
const CARD_RE = /^T\d{3}$/

export type CiTarget = { id: string; pr: string }
export type CiKind = 'failed' | 'running' | 'passed' | 'unknown'

/** K507: owner and name from origin's URL in one of the three github.com forms, a trailing `.git` dropped; null otherwise. */
export function repoSlug(url: string): Slug | null {
  const prefix = PREFIXES.find(p => url.startsWith(p))
  if (prefix === undefined) return null
  const parts = url.slice(prefix.length).split('/')
  if (parts.length !== 2) return null
  const owner = parts[0] ?? ''
  const name = (parts[1] ?? '').replace(/\.git$/, '')
  return PART_RE.test(owner) && PART_RE.test(name) ? { owner, name } : null
}

/** REQ-3: the PR number as digits from `#n`, `n` or this repository's pull URL; null for anything else. */
export function prNumber(pr: string | number | null, slug: Slug): string | null {
  if (pr === null) return null
  const text = typeof pr === 'number' ? String(pr) : pr
  const short = PR_RE.exec(text)?.[1]
  if (short !== undefined) return short
  const url = `https://github.com/${slug.owner}/${slug.name}/pull/`
  const tail = text.startsWith(url) ? text.slice(url.length) : ''
  return DIGITS_RE.test(tail) ? tail : null
}

/**
 * REQ-3 scope (K503): open, not archived, not merged cards with a valid PR; only `selfCard` when set. Outside a card
 * session the PR comes from STATE alone (`statePr`); a card session may fall back to its report (`pr`).
 */
export function ciTargets(cards: Card[], selfCard: string | null, slug: Slug): CiTarget[] {
  const targets: CiTarget[] = []
  for (const c of cards) {
    if (!CARD_RE.test(c.id) || c.isArchived || c.isMerged || !OPEN_STATUSES.includes(c.status)) continue
    if (selfCard !== null && c.id !== selfCard) continue
    const pr = prNumber(selfCard === null ? c.statePr : c.pr, slug)
    if (pr !== null) targets.push({ id: c.id, pr })
  }
  return targets
}

/** K504: this round's targets: never asked, PR changed, last result pending, or asked 5 min ago or more; oldest first, at most 10. */
export function ciDue(targets: CiTarget[], rows: Record<string, CiRow>, now: number): CiTarget[] {
  const due: { t: CiTarget; at: number; i: number }[] = []
  targets.forEach((t, i) => {
    const row = rows[t.id]
    const at = row === undefined || row.pr !== t.pr ? 0 : row.at
    if (at === 0 || (row?.checks?.pending ?? 0) > 0 || now - at >= CI_RECHECK_MS) due.push({ t, at, i })
  })
  return due.sort((a, b) => a.at - b.at || a.i - b.i).slice(0, CI_MAX_PER_ROUND).map(d => d.t)
}

/** REQ-3: the one call, exactly; the host is explicit (K502, K507). */
export function checksArgv(n: string, slug: Slug): string[] {
  return ['gh', 'pr', 'checks', n, '-R', `github.com/${slug.owner}/${slug.name}`, '--json', 'name,bucket,workflow']
}

/** REQ-3: exits 0, 1 and 8 carry a JSON list; pass, pending, fail and cancel (as failed) are counted, other buckets left out; names through `cut` (REQ-4). */
export function parseChecks(stdout: string, exitCode: number): CiSummary | null {
  if (exitCode !== 0 && exitCode !== 1 && exitCode !== 8) return null
  let list: unknown
  try {
    list = JSON.parse(stdout)
  } catch {
    return null
  }
  if (!Array.isArray(list)) return null
  const sum: CiSummary = { pass: 0, fail: 0, pending: 0, failed: [] }
  for (const item of list) {
    if (typeof item !== 'object' || item === null) continue
    const { bucket, name } = item as { bucket?: unknown; name?: unknown }
    if (bucket === 'pass') sum.pass += 1
    else if (bucket === 'pending') sum.pending += 1
    else if (bucket === 'fail' || bucket === 'cancel') {
      sum.fail += 1
      if (sum.failed.length < MAX_FAILED) sum.failed.push(typeof name === 'string' ? cut(name, 40) : '?')
    }
  }
  return sum
}

export function ciKind(checks: CiSummary | null): CiKind {
  return checks === null ? 'unknown' : checks.fail > 0 ? 'failed' : checks.pending > 0 ? 'running' : 'passed'
}

/** REQ-3, REQ-4: a card's CI line: fixed words, numbers, and names already through `cut`. */
export function ciText(id: string, checks: CiSummary | null): string {
  if (checks === null) return `${id} · CI ?`
  const total = checks.pass + checks.fail + checks.pending
  if (checks.fail > 0) return `${id} · CI kaldı: ${checks.failed[0] ?? '?'}`
  if (checks.pending > 0) return `${id} · CI ${checks.pass}/${total} · ${checks.pending} sürüyor`
  return `${id} · CI geçti (${checks.pass}/${total})`
}

/** REQ-4: one toast when a PR's result goes from holding pending to not; null otherwise. */
export function ciToast(id: string, before: CiSummary | null | undefined, after: CiSummary | null): string | null {
  if (!before || before.pending === 0 || after === null || after.pending > 0) return null
  return after.fail > 0 ? `delix · ${id} CI kaldı: ${after.failed[0] ?? '?'}` : `delix · ${id} CI geçti (${after.pass}/${after.pass})`
}

/** The class of a rejected gh call: `enoent` when gh is not found, else `timeout`; never throws. */
export function rejectClass(error: unknown): 'enoent' | 'timeout' {
  try {
    if (typeof error !== 'object' || error === null) return 'timeout'
    const { code, message } = error as { code?: unknown; message?: unknown }
    return code === 'ENOENT' || (typeof message === 'string' && message.includes('ENOENT')) ? 'enoent' : 'timeout'
  } catch {
    return 'timeout'
  }
}
```

### D2 `register.tsx`: option, timer, call
- The option is read once in `register`: `rt.isCiOn = options.githubChecks === true`. Only boolean `true` turns it
  on (K508); a change applies after a restart.
- In `activate`, only when `rt.isCiOn`: `$.clock.every(CI_ROUND_MS, () => ciRound($))`. The first round comes 60 s
  after start. With the option off, no timer is registered, no `gh` runs, and `readSnapshot` gets `github = false`
  (no origin read).
- `rt.isCiBusy` stops a new round from starting while one runs. `register` resets it, because module state outlives
  a test.
- The toast is `$.ui.toast(text)`, as `wait.ts:158`. Results go only to the `ci` atom (`$.state`): no `$.store`, no
  file, no log text.
```ts
/** Spec H REQ-3: one `gh pr checks` call; null shows `CI ?`, and the debug log gets only the fixed class (REQ-4). */
async function askChecks($: EngineInterface, pr: string, slug: Slug): Promise<CiSummary | null> {
  const failed = (cls: string) => {
    $.ui.log(CI_LOG + cls, { to: 'debug' })
    return null
  }
  const ran = await $.process.run(checksArgv(pr, slug), { cwd: '/', timeoutMs: CI_TIMEOUT_MS, env: CI_ENV }).then(result => result, (error: unknown) => rejectClass(error))
  if (typeof ran === 'string') return failed(ran)
  if (ran.exitCode !== 0 && ran.exitCode !== 1 && ran.exitCode !== 8) return failed(`exit ${ran.exitCode}`)
  if (ran.isStdoutTruncated || utf8Bytes(ran.stdout) > CI_MAX_BYTES) return failed('parse')
  return parseChecks(ran.stdout, ran.exitCode) ?? failed('parse')
}

/** Spec H REQ-3 (K504): every 60 s the due PRs of the cards in scope, at most 10; no round starts while one runs. Results only in the `ci` atom. */
async function ciRound($: EngineInterface) {
  if (rt.isCiBusy) return
  rt.isCiBusy = true
  try {
    const now = await $.clock.now()
    const snap = await read($, snapshotAtom)
    const slug = snap?.isDelix ? snap.slug : null
    const targets = snap?.isDelix && slug !== null ? ciTargets(snap.cards, snap.selfCard, slug) : []
    const prev = await read($, ciAtom)
    const rows: Record<string, CiRow> = {}
    for (const t of targets) {
      const row = prev[t.id]
      if (row !== undefined && row.pr === t.pr) rows[t.id] = row
    }
    if (JSON.stringify(rows) !== JSON.stringify(prev)) await update($, ciAtom, () => ({ ...rows }))
    if (slug === null) return
    for (const t of ciDue(targets, rows, now)) {
      const checks = await askChecks($, t.pr, slug)
      const toast = ciToast(t.id, rows[t.id]?.checks, checks)
      if (toast !== null) $.ui.toast(toast)
      rows[t.id] = { pr: t.pr, at: now, checks }
      await update($, ciAtom, () => ({ ...rows }))
    }
  } catch {
    // A state error ends the round quietly (REQ-4: nothing but the fixed classes reaches the debug log).
  } finally {
    rt.isCiBusy = false
  }
}
```

### D3 `data.ts`: repository id and the two new fields
- With `github` on and a known `common`, the look makes one call in the main checkout (`list[0]?.path ?? top`):
  `[...GIT, 'config', '--no-includes', '--file', join(common, 'config'), '--get', 'remote.origin.url']`. That gives
  a budget of 5 + 3N. No other git call is added, and none at all while the option is off.
- `slug` is kept in `cache.worktrees` and copied to `Snapshot.slug`.
- `Card.statePr = s?.pr ?? null`: STATE alone. `Card.pr` keeps its report fallback.

### D4 `views.tsx`: Bekleme and band
- Bekleme: after "Diğer oturumlar" comes a "GitHub CI" section (`sectionHead(k, 'merge', MERGE, 'GitHub CI', n)`).
  - It has one `<Text color={CI_TONE[kind]}>` per card in scope, in card order.
  - It ends with the caption `Bilgi amaçlı; merge kararı GitHub'da.`
  - It is not drawn when there are no rows.
- Band, after class (3) and before (6):
  - (4) the first failed CI (icon `x`, `BAD`); (5) else the first running CI (icon `merge`, `MERGE`).
  - One `<Text weight="semibold">{ciText(...)}</Text>`; `+k` only within the same class; then the Pano button.
  - A passed or `CI ?` row is not a band class.
- Kind colours: `CI_TONE = { failed: BAD, running: ACCENT, passed: GOOD, unknown: WARN }`.
- No new colour, icon or component.

### D5 Types: see A5.

### D6 K520
In `gateState`, an unfinished gate counts as running only when `age >= -60_000 && age < gateLimitMs(n)`, where
`age = now - mtimeMs`. The rule: an mtime more than 60 s in the future is not a running gate. One test (U11) covers
it. Nothing else in `gate.ts` changes.

### D7 `plugin.json`
Add only `userConfig.githubChecks` (A6). `version` stays `0.1.7`. The `extraPatterns` object stays byte for byte,
apart from the comma after its closing brace.

### D8 Docs
A8–A13 as written. Keep each file's wrap width (≤ 120 characters; table rows exempt). The EN/TR twins say the same
thing. The site's Source/Kaynak lines (`usage.html:244`, `tr/usage.html:244`) already name README Known limits and
stay unchanged.

### D9 Lead's resolutions (K551–K554)
- **K551 (measured):** the engine checks `userConfig` values before the module loads. With `githubChecks` declared
  `boolean`, the values `'true'`, `'false'`, `'0'`, `''`, `0` and `1` fail the load ("options do not fit
  plugin.json userConfig: GitHub CI checks must be a boolean"), and `test()` itself refuses `null`. No board code runs
  with them, so no `gh` either. C9 therefore tests the two values that load: absent and `false`. The code keeps
  `=== true` anyway.
- **K552 (measured):** in the test kit, a `process.run` hook that throws makes the call reject with "no implementation
  for process.run" (the thrown error is not passed on), so `rejectClass` gives `timeout`. A hook that answers
  `{ deny: 'spawn gh ENOENT' }` makes it reject with "delix-board: $.process.run: spawn gh ENOENT", so `enoent`. C16
  uses these two. The real engine's message for a missing `gh` was not measured; the release card's real-channel
  check covers it.
- **K553:** P1 `Card.statePr` (strict REQ-3: outside a card session the PR comes from STATE only); P2 the `ci` atom
  holds `CiRow { pr, at, checks | null }` under `ci-1`, because §4's shape cannot say `CI ?` or which PR was asked;
  P3 `cancel` counts as failed, `skipping` and unknown buckets are left out of the total; P4 the texts as in D1 and
  D4; P5 one toast per pending → not-pending transition (a re-run PR may toast again); P8 the K520 bound is `>=`
  (an mtime exactly 60 s ahead still runs, as `share.ts` treats `at − now > SKEW_MS`); P10 the first round comes
  60 s after start; P12 with the option on, the origin read also runs in a non-delix repository (local, no `gh`);
  P9, P11, P13–P17 as written.
- **K554:** K520 is described only as the rule "an mtime more than 60 s in the future is not a running gate" and
  its test (see Don'ts).

## Edit anchors (base `713ee17`)
`wc -l` at base: register 279, views 773, data 429, types 193, gate 92, gate.test 403, plugin.json 21, plugin README
105, delix-board.md 274. Line numbers are base numbers. Match the quoted content with the Edit tool. If a quoted line
differs, stop with `NEEDS_CONTEXT`.

### A1 `data.ts`
- Line 7 becomes `import type { Card, CardReport, GateState, Slug, Snapshot, TestResult } from '../types'`.
- Insert after line 26 `import { commandList, gateState } from './gate'`: `import { repoSlug } from './ci'`
- Line 37 becomes
  `  worktrees: { at: number; list: { path: string; branch: string }[]; root: string | null; slug: Slug | null; git: GitLook }`
- Line 40 becomes
  `export const newCache = (): Cache => ({ files: new Map(), texts: new Map(), worktrees: { at: 0, list: [], root: null, slug: null, git: { worktrees: {} } } })`
- Line 178 becomes `async function worktrees($: EngineInterface, cache: Cache, top: string, now: number, github: boolean) {`
- Insert after line 186 `  const list = listText === null ? [] : parseWorktrees(listText)`:
  ```ts
    // Spec H REQ-3 (K507): with githubChecks on, origin's URL from the shared config file alone (no include, no
    // worktree config), in the main checkout: the look's fifth repository call (5 + 3N).
    const origin = github && common !== null ? stdout(await git(list[0]?.path ?? top, ['config', '--no-includes', '--file', join(common, 'config'), '--get', 'remote.origin.url'])) : null
    const slug = origin === null ? null : repoSlug(origin.split('\n')[0] ?? '')
  ```
- Lines 226–228 (`    at: now,` / `    list,` / `    root,`; line 410 also reads `    root,`, so match all three): insert
  `    slug,` after line 228.
- Insert after line 308 `  selfCard: null,`: `  slug: null,`
- Line 312 becomes
  `export async function readSnapshot($: EngineInterface, top: string, cache: Cache, now: number, github = false): Promise<Snapshot> {`
- Line 313 becomes `  const seen = await worktrees($, cache, top, now, github)`
- Insert after line 387 `      pr,` (between `      rounds: …` and `      isMerged,`): `      statePr: s?.pr ?? null,`
- Insert after line 427 `    selfCard,`: `    slug: seen.slug,`

### A2 `gate.ts`
- Insert after line 65 `  const blocks = results.length`:
  ```ts
    // K520: an mtime more than 60 s in the future is not a running gate (the same 60 s as share.ts SKEW_MS).
    const age = now - mtimeMs
  ```
- Line 72 `      : now - mtimeMs < gateLimitMs(n)` becomes `      : age >= -60_000 && age < gateLimitMs(n)`.

### A3 `register.tsx`
- Line 9 becomes `import type { CiRow, CiSummary, Run, ShareCtx, SharedEntry, Slug, Snapshot, View } from '../types'`.
- Line 10 `import { basename, findTop, newCache, readSnapshot } from './data'` becomes two lines:
  `import { CI_ENV, CI_LOG, CI_MAX_BYTES, CI_ROUND_MS, CI_TIMEOUT_MS, checksArgv, ciDue, ciTargets, ciToast, parseChecks, rejectClass } from './ci'`
  `import { basename, findTop, newCache, readSnapshot, utf8Bytes } from './data'`
- Line 18: `shape: 'snapshot-6'` becomes `shape: 'snapshot-7'`; nothing else on the line changes.
- Insert after line 25 (`const othersAtom = …`):
  `const ciAtom = atom({ plugin: 'delix-board', key: 'ci' } as const, {}, { shape: 'ci-1' })`
- Line 29 becomes
  `type Runtime = { isActive: boolean; top: string | null; isRefreshing: boolean; cache: ReturnType<typeof newCache>; extra: string[]; isCiOn: boolean; isCiBusy: boolean }`
- Line 31 becomes
  `const rt: Runtime = { isActive: false, top: null, isRefreshing: false, cache: newCache(), extra: [], isCiOn: false, isCiBusy: false }`
- Line 38 becomes `    const next = await readSnapshot($, rt.top, rt.cache, now, rt.isCiOn)`
- Insert before line 90 `function openPane($: EngineInterface) {`: `askChecks`, a blank line, `ciRound` (D2), a blank line.
- Insert after line 102 `  void sweepShared($)`: `  if (rt.isCiOn) $.clock.every(CI_ROUND_MS, () => ciRound($))`
- Insert after line 115 `    others: await read($, othersAtom),`: `    ci: await read($, ciAtom),`
- Insert after line 124 `    .filter(Boolean)`:
  ```ts
    // Spec H REQ-3 (K508): read once; only `true` turns the CI line on, and a change applies after a restart.
    rt.isCiOn = options.githubChecks === true
    rt.isCiBusy = false
  ```

### A4 `views.tsx`
- Line 8 becomes
  `import type { Card, CiRow, CiSummary, GateKind, GateTrack, Run, SharedEntry, Snapshot, View } from '../types'`.
- Insert after line 8: `import { ciKind, ciText, type CiKind } from './ci'`
- Insert after line 54 (`const TONE: …`):
  `/** Spec H REQ-3: a CI line's colour by its kind. */`
  `const CI_TONE: Record<CiKind, string> = { failed: BAD, running: ACCENT, passed: GOOD, unknown: WARN }`
- Insert after line 68 `  others: SharedEntry[]`: `  ci: Record<string, CiRow>`
- Insert before line 446 `function bekleme(ctx: Ctx): RenderElement {` (then a blank line):
  ```tsx
  /** Spec H REQ-3: the CI rows of this session's scope in card order (the `ci` atom holds only cards in scope). */
  function ciList(ctx: Ctx): { id: string; checks: CiSummary | null }[] {
    const rows: { id: string; checks: CiSummary | null }[] = []
    for (const c of ctx.snap?.isDelix ? ctx.snap.cards : []) {
      const row = ctx.ci[c.id]
      if (row) rows.push({ id: c.id, checks: row.checks })
    }
    return rows
  }

  /** Spec H REQ-3, REQ-4 Bekleme: each card's last CI result; informational, merge decisions stay on GitHub. */
  function ciRows(ctx: Ctx): RenderElement | null {
    const { k } = ctx
    const { Box, Text } = k
    const rows = ciList(ctx)
    if (rows.length === 0) return null
    return (
      <Box flexDirection="column">
        {sectionHead(k, 'merge', MERGE, 'GitHub CI', rows.length)}
        {rows.map(r => (
          <Text color={CI_TONE[ciKind(r.checks)]}>{ciText(r.id, r.checks)}</Text>
        ))}
        <Text dimColor size="caption">Bilgi amaçlı; merge kararı GitHub'da.</Text>
      </Box>
    )
  }
  ```
- Insert after line 465 `      {otherRows(ctx)}`: `      {ciRows(ctx)}`
- Line 703 (band doc comment) becomes:
  ``/** The band (REQ-5): the session's own running wait, else the first running local gate in scope (`selfCard`), else another session's newest run (only when `selfCard` is null, REQ-7), else the first failed CI, else the first running CI (REQ-3; `+k` within a class), else the pending gates, else nothing (null). */``
- Insert after line 710 (`  const others = …`):
  ```tsx
    const ci = ciList(ctx)
    const failedCi = ci.filter(r => ciKind(r.checks) === 'failed')
    const runningCi = ci.filter(r => ciKind(r.checks) === 'running')
  ```
- Line 711 becomes
  `  if (!run && gates.length === 0 && others.length === 0 && failedCi.length === 0 && runningCi.length === 0 && pending.length === 0) return null`
- Insert before line 763 `  return (`. It is the line after the `  }` that closes `if (newest && shared) {`, and line
  765 is `      {k.icon('lock', WARN)}`:
  ```tsx
    const shownCi = failedCi.length > 0 ? failedCi : runningCi
    const firstCi = shownCi[0]
    if (firstCi) {
      return (
        <Box flexDirection="row" gap={1} alignItems="center">
          {failedCi.length > 0 ? k.icon('x', BAD) : k.icon('merge', MERGE)}
          <Text weight="semibold">{ciText(firstCi.id, firstCi.checks)}</Text>
          {shownCi.length > 1 ? <Text dimColor>{'+' + (shownCi.length - 1)}</Text> : null}
          {open}
        </Box>
      )
    }
  ```

### A5 `types/index.d.ts`
- Insert after line 76 `  pr: string | null`:
  `  /** Spec H REQ-3: STATE's PR field alone, without the report fallback of \`pr\`; scopes CI outside a card session. */`
  `  statePr: string | null`
- Insert after line 132 `  selfCard: string | null`:
  `  /** Spec H REQ-3 (K507): origin's github.com repository when \`githubChecks\` is on; null otherwise. */`
  `  slug: Slug | null`
- Insert after line 178 (`export type SharedEntry = …`) a blank line, then:
  ```ts
  /** Spec H REQ-3: the GitHub repository of origin (K507). */
  export type Slug = { owner: string; name: string }

  /** Spec H REQ-3: one PR's checks: counts by bucket (cancel counts as failed) and the first 5 failed names through `cut`. */
  export type CiSummary = { pass: number; fail: number; pending: number; failed: string[] }

  /** One card's last CI answer in this session: the PR asked, when, and its checks; null checks show `CI ?`. */
  export type CiRow = { pr: string; at: number; checks: CiSummary | null }
  ```
- Insert after line 190 `      others: Shaped<SharedEntry[]>`: `      ci: Shaped<Record<string, CiRow>>`
- Delete nothing.

### A6 `plugin.json` 🔐
Line 19 `    }` becomes `    },`. Insert after it:
```json
    "githubChecks": {
      "type": "boolean",
      "title": "GitHub CI checks",
      "description": "Off by default. When on, the board runs the read-only gh pr checks, with your own gh login, for the pull requests of open cards on github.com and shows the result in the band and the Wait view; informational only. Read when a session starts: restart the session to apply.",
      "default": false
    }
```

### A7 `gate.test.ts` (append only)
After line 403 `})`, add a blank line and:
```ts
test('U11 K520: an mtime more than 60 s in the future is not a running gate; 30 s ahead still runs', () => {
  expect(gateState('', 0, NOW + 1e9, NOW, C2).state).toBe('stalled')
  expect(gateState('', 0, NOW + 30_000, NOW, C2).state).toBe('running')
})
```

### A8 `plugins/delix-board/README.md`
- Line 27 becomes two lines:
  ```text
  There is no `git fetch`, and no `gh` unless the `githubChecks` option is on (see GitHub CI below), so remote data is
  as of the last fetch, whose time the header shows. A card is
  ```
- Line 54 (the `bekleme` row): append before the last `|`:
  `; GitHub CI: the checks of the open cards' pull requests when `githubChecks` is on, informational`
- Insert after line 71 (`when a gate seen running ends. … whether the card can close.`), with no blank line:
  ```text
  An unfinished gate whose `test-result.txt` has a modification time more than 60 seconds in the future is shown as
  stalled, not running.
  ```
- Insert after line 87 (`one label's estimate comes a run late. When the store cannot be read, no history is written.`)
  a blank line and:
  ```text
  GitHub CI (the `githubChecks` option, off by default). The board reads the option once when a session starts; only
  `true` turns it on, and a change applies after you restart the session. Off, it runs no `gh` and does not read the
  repository id. On, each 20-second look makes a fifth repository call in the main checkout (5 + 3N),
  `git … config --no-includes --file <common dir>/config --get remote.origin.url`, and accepts only
  `https://github.com/<owner>/<name>`, `git@github.com:<owner>/<name>` and `ssh://git@github.com/<owner>/<name>`
  (a trailing `.git` dropped); any other remote gets no CI line. Every 60 seconds it asks about at most 10 pull
  requests, without a shell, from `/`, with a 10-second timeout and `GH_PROMPT_DISABLED=1`, `GH_NO_UPDATE_NOTIFIER=1`,
  `NO_COLOR=1` and `GH_DEBUG=0` added to the environment:
  `gh pr checks <n> -R github.com/<owner>/<name> --json name,bucket,workflow`. It uses your own `gh` login and reads
  no token. A pull request whose checks are still pending is asked again every round, any other one after 5 minutes.
  It covers the open cards (not archived, not merged) whose PR field is `#<n>`, `<n>` or this repository's pull
  request URL; a card worktree's session asks only about its own card, and there the PR may also come from
  `.delix/report.md`. The band shows a failed check before a running one, both after the other sessions' runs and
  before pending gates: `T075 · CI kaldı: test`, `T075 · CI 2/3 · 1 sürüyor`. Bekleme lists every result under
  GitHub CI (`T075 · CI geçti (3/3)`; `T075 · CI ?` when `gh` is missing, fails, times out or its output cannot be
  read). When a pull request's checks stop being pending, a toast says so once: `delix · T075 CI geçti (3/3)`.
  Check names are cut to 40 characters with control and format characters turned into spaces; the results stay in
  the session's memory and are written to no file, store or log (the debug log gets only `timeout`, `enoent`,
  `exit <k>` or `parse`). Both the CI line and the local gate line are informational: merge decisions stay on GitHub.
  ```

### A9 `docs/spec/delix-board.md` (Turkish)
- Line 101 (`  amaçlıdır; kararı Stop kapısı verir (K490).`) becomes:
  ```text
    amaçlıdır; kararı Stop kapısı verir (K490). Bitmemiş kapının dosyası 60 sn'den fazla ileri tarihliyse (mtime)
    kapı sürüyor sayılmaz, yarım kaldı görünür (K520).
  ```
- Insert after line 117 (`  gecikir. `history-1` okunamazsa yazılmaz (K529).`):
  ```text
  - **GitHub CI (Spec H REQ-3, REQ-4, T075).** `userConfig.githubChecks` varsayılan kapalıdır; `register` onu bir kez
    okur ve yalnız `true` (boolean) açar, değişiklik oturum yeniden başlayınca geçer (K508). Kapalıyken `gh` çalışmaz
    ve depo kimliği okunmaz. Açıkken 20 sn'lik bakış ana checkout'ta beşinci depo çağrısını yapar (5 + 3N):
    `config --no-includes --file <common_dir>/config --get remote.origin.url`; yalnız `https://github.com/<o>/<n>`,
    `git@github.com:<o>/<n>` ve `ssh://git@github.com/<o>/<n>` kabul edilir, sondaki `.git` atılır, her parça
    `^[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}$` (K507); başka uzak depoda CI satırı yok. Kapsam (K503): arşivlenmemiş,
    açık durumlu, merge edilmemiş kartlar; kart oturumunda yalnız kendi kartı. PR numarası `#n`, `n` ya da bu deponun
    `https://github.com/<o>/<n>/pull/<n>` adresi (en çok 7 rakam); lead oturumunda yalnız STATE'ten, kart oturumunda
    STATE boşsa `.delix/report.md`'nin `**PR:**` satırından. 60 sn'de bir tur, turda en çok 10 PR; sonucu `pending`
    içeren PR her turda, öteki 5 dk sonra yeniden sorulur; tur bitmeden yenisi başlamaz (K504). İlk tur açılıştan
    60 sn sonradır. Çağrı `/`'da, kabuksuz:
    `gh pr checks <n> -R github.com/<o>/<n> --json name,bucket,workflow`, 10 sn zaman aşımı, ortama
    `GH_PROMPT_DISABLED=1`, `GH_NO_UPDATE_NOTIFIER=1`, `NO_COLOR=1`, `GH_DEBUG=0` eklenir (K499); kullanıcının `gh`
    oturumu kullanılır, mod token okumaz. Çıkış 0, 1 ve 8'de en çok 1 MiB stdout JSON olarak okunur: `pass`, `fail`,
    `cancel` (kaldı sayılır) ve `pending` sayılır, `skipping` ve bilinmeyen kova atlanır. Başka çıkış, zaman aşımı,
    `gh` yok ya da okunamayan çıktı `CI ?` yapar ve debug loga yalnız sınıf (`timeout`, `enoent`, `exit <k>`,
    `parse`) yazılır. Kontrol adları `cut(ad, 40)` ile çizilir (REQ-4, K510); sonuç yalnız `ci` atomunda (`$.state`),
    dosyaya, `$.store`'a, loga ve model bağlamına gitmez. Sonucu `pending` içerenden içermeyene geçen PR için tek
    toast: `delix · T075 CI kaldı: test` ya da `delix · T075 CI geçti (3/3)`. Satır bilgi amaçlıdır; merge kararı
    GitHub'da kalır.
  ```
- Insert after line 154 (`süre, beklenen süre varsa çubuk, sayım varsa GEÇTİ/KALDI; en yeni girdi önce. Bilgi amaçlıdır.`):
  ```text
  Altında **GitHub CI** (Spec H REQ-3, yalnız `githubChecks` açıkken): kapsamdaki her kartın son CI sonucu, kart
  sırasıyla: `T075 · CI geçti (3/3)`, `T075 · CI 2/3 · 1 sürüyor`, `T075 · CI kaldı: test` ya da `T075 · CI ?`.
  Bilgi amaçlıdır; merge kararı GitHub'da.
  ```
- Line 170 (`Spec H REQ-7); (4) bekleyen kapı varsa "2 kapı bekliyor: T011 kilit · T012 merge"; (5) yoksa band boş (`next(e)`).`)
  becomes:
  ```text
  Spec H REQ-7); (4) kalan CI `T075 · CI kaldı: test`; (5) süren CI `T075 · CI 2/3 · 1 sürüyor` (ikisi de yalnız
  `githubChecks` açıkken, aynı sınıfta birden çoksa `+k`, Spec H REQ-3, REQ-5); (6) bekleyen kapı varsa "2 kapı
  bekliyor: T011 kilit · T012 merge"; (7) yoksa band boş (`next(e)`).
  ```
- Line 214 (`  Ağ yok: `git fetch` ve `gh` yok; uzak bilgi son fetch anının hâlidir.`) becomes:
  ```text
    `git fetch` yok. `githubChecks` açık değilse `gh` de yok ve board ağa çıkmaz. Açıkken iki istisna var: 20 sn'lik
    bakışa ana checkout'ta beşinci depo çağrısı
    `config --no-includes --file <common_dir>/config --get remote.origin.url` eklenir (5 + 3N) ve §5'teki salt-okur
    `gh pr checks` koşar. Uzak dal bilgisi son fetch anının hâlidir.
  ```
- Insert after line 239 (`  .claude-plugin/plugin.json      name delix-board, … userConfig.extraPatterns`): 34 spaces,
  then `ve userConfig.githubChecks (Spec H REQ-3)`.
- Insert after line 249 (`                                  kuralları (Spec H REQ-7)`):
  - `  hooks/ci.ts` followed by 21 spaces (the description starts at column 35), then
    `saf (I/O yok): GitHub CI'ın depo kimliği, PR numarası, gh argv'si, sonucu ve metni`;
  - 34 spaces, then `(Spec H REQ-3, REQ-4)`.
- Insert after line 255 (`  tests/share.test.ts             Spec H REQ-7, …`): `  tests/ci.test.ts` followed by
  16 spaces, then `Spec H REQ-3, REQ-4, REQ-5 sınıf 4–5 (GitHub CI)`.

### A10 `README.md`
Lines 479–480 become three lines (line 481 continues unchanged):
```text
`/delixcrew:status` and delix-board read only local files and local git: they run no `git fetch` and no `gh`
(unless delix-board's `githubChecks` option is on; it is off by default), so remote branch data is as of your last
fetch (the header shows its time). A card shows under Ready to merge only when
```

### A11 `README.tr.md`
Lines 482–483 become three lines (line 484 continues unchanged):
```text
`/delixcrew:status` ve delix-board yalnız yerel dosyaları ve yerel git'i okur: `git fetch` ve `gh` çalıştırmaz
(delix-board'un `githubChecks` seçeneği açık değilse; varsayılan kapalıdır), bu yüzden uzak dal bilgisi son fetch
anının hâlidir (başlık zamanını gösterir). Bir kart Ready to merge altında yalnız
```

### A12 `site/usage.html` line 229 (substring edit; the rest of the line stays)
`and no <code>gh</code>: remote branch data` →
`and no <code>gh</code> (unless delix-board's <code>githubChecks</code> option is on; it is off by default): remote branch data`

### A13 `site/tr/usage.html` line 229 (substring edit)
`<code>gh</code> çalıştırmaz: uzak dal` →
`<code>gh</code> çalıştırmaz (delix-board'un <code>githubChecks</code> seçeneği açık değilse; varsayılan kapalıdır): uzak dal`

## Tests
New tests: 20 in `plugins/delix-board/tests/ci.test.ts` and 1 in `gate.test.ts` (U11), so 81 → **102**.

**`ci.test.ts` header:**
- `// Spec H REQ-3, REQ-4 and the CI part of REQ-5 (T075).`
- Import `expect, mock, test` from `claude-code/testing` and the `ci.ts` exports; types as `share.test.ts`.
- `SURFACES`, `PANE` and `BAND` as `gate.test.ts:9-22`.

**Fixtures:**
- `NOW = 1_770_000_000_000` and `T(i) = 1.77e12 + i * 1e8`, rising per test. This range sits between `board.test.tsx`
  (≤ 1.7623e12) and `gate.test.ts` (1.8e12). The board's caches and `rt` live as long as the module, so its clock
  must not go backwards whatever the file order.
- `P`, `W74`, `W75`, `R74`, `LIST`, `PASS` as `gate.test.ts:149-164`.
- `ORIGIN = 'git@github.com:tahircengiz/delixcrew.git'`; `SLUG = { owner: 'tahircengiz', name: 'delixcrew' }`.
- `K263 = ['git', '--no-optional-locks', '-c', 'core.fsmonitor=false']`.
- `ENV = { GH_PROMPT_DISABLED: '1', GH_NO_UPDATE_NOTIFIER: '1', NO_COLOR: '1', GH_DEBUG: '0' }`.
- `ON = { options: { githubChecks: true } }`.
- `stateOf(cards)` = `JSON.stringify({ cards, waves: [{ wave: 42, cards: Object.keys(cards) }] })`.
- `diskOf(cards)`: `${P}/docs/delix/STATE.json` = `stateOf(cards)`, plus `.delix/card` in W74 and W75 (as
  `gate.test.ts:172-178`).
- `cardOf(id, over: Partial<Card>): Card` fills every Card field. Defaults: `status 'in_progress'`, `tier 2`,
  `wave 42`, `pr null`, `statePr null`, `isArchived false`, `isMerged false`, `gate null`; lists empty; the rest null
  or 0.
- `out(stdout, exitCode = 0, stderr = '')` = `{ value: { exitCode, stdout, stderr, isStdoutTruncated: false, isStderrTruncated: false } }`;
  `checks(list, exit = 0)` = `out(JSON.stringify(list), exit)`.
- Write ESC as `\u001B` and RLO as `\u202E`, never raw.

**Helper `ciWorld(on, o)`.** `o = { top, t0, disk, origin?: string | null (default ORIGIN; null: not set), gh?: (argv) => answer }`.
It returns `{ runs, gh, reads, toasts, logs, ops, now }`.
- `mock.clock(on, { now: t0 })`. The store is `share.test.ts:130-149`'s four hooks with `ops` (no `mock.store`),
  `session.id` answers `'s1'`, and `ui.log` pushes to `logs`.
- `process.run`:
  - push `{ argv: [...e.argv], init: e.init }` to `runs`;
  - if `argv[0] === 'gh'`, return `o.gh(argv)` (default `checks([{ name: 'test', bucket: 'pass', workflow: 'ci' }])`;
    `o.gh` may throw);
  - if argv includes `'remote.origin.url'`, return `out('', 1)` when origin is null, else `out(origin + '\n')`;
  - every other branch as `gate.test.ts:190-198`.
- fs, command, ui and session hooks as `gate.test.ts:200-233`.
- `gh()` = runs whose `argv[0]` is `'gh'`; `reads()` = runs whose argv includes `'remote.origin.url'`.
- `start` = `$.session.start({ cwd: top, surface: 'desktop', isInteractive: true })`, then `now.settle()`.
- Bekleme is opened as `share.test.ts:308-314` does (mount PANE, press `tab-bekleme`, assert, press `tab-pano`,
  unmount).

**Unit tests**
- **C1 repoSlug** (REQ-3, K507).
  - Equal to `SLUG`: `ORIGIN`, `https://github.com/tahircengiz/delixcrew`, `ssh://git@github.com/tahircengiz/delixcrew.git`.
  - `https://github.com/a_b/c.d-e` gives `{ owner: 'a_b', name: 'c.d-e' }`; a 100-character owner is kept.
  - null for:
    - `https://gitlab.com/a/b`, `http://github.com/a/b`, `https://x@github.com/a/b`;
    - `https://github.com/a`, `https://github.com/a/b/c`, `https://github.com/a/b/`;
    - `https://github.com/-a/b`, `https://github.com/a/.b`, `https://github.com/a/.git`, `https://github.com/a/b c`;
    - a 101-character owner, `''`.
- **C2 prNumber** (with `SLUG`).
  - `'#103'`, `'103'`, `103` and `https://github.com/tahircengiz/delixcrew/pull/103` give `'103'`; `'#1234567'` gives
    `'1234567'`.
  - null for: `null`, `'#12; rm -rf ~'`, `'-R evil/x'`, `https://github.com/other/repo/pull/5`, `'#12345678'`,
    `'merge abc1234'`, `''`, `'# 1'`, `'1.5'`, `1.5`, `-3`, `…/pull/103/files`, `…/pull/`.
- **C3 constants**.
  - `checksArgv('103', SLUG)` toEqual `['gh','pr','checks','103','-R','github.com/tahircengiz/delixcrew','--json','name,bucket,workflow']`.
  - `CI_ENV` toEqual `ENV`.
  - `CI_TIMEOUT_MS 10_000`, `CI_ROUND_MS 60_000`, `CI_MAX_PER_ROUND 10`, `CI_RECHECK_MS 300_000`, `CI_MAX_BYTES 1_048_576`.
- **C4 parseChecks / ciKind / ciText**.
  - Exit 8 with 2 `pass`, 1 `pending`, 1 `skipping` and 1 `weird`: `{ pass: 2, fail: 0, pending: 1, failed: [] }`,
    `ciText('T075', …)` is `'T075 · CI 2/3 · 1 sürüyor'`, `ciKind` is `'running'`.
  - `cancel` counts as failed: `'T075 · CI kaldı: x'`, kind `'failed'`.
  - null for exits 2, 4, 9 and -1, for `'not json'` and for `'{}'`.
  - `'[]'` gives zeros and `'T075 · CI geçti (0/0)'`.
  - `[1, 'x', null, [], { bucket: 'pass' }]` gives pass 1.
  - Failed names:
    - a non-string name gives `'?'`;
    - `'\u001B[2J\u202Etest'` gives `' [2J test'`;
    - `'a'.repeat(100)` gives a 40-character name ending in `'…'`;
    - 7 fails give `fail 7` and `failed.length 5`.
  - `ciText('T075', null)` is `'T075 · CI ?'` and `ciKind(null)` is `'unknown'`; 3 passes give `'T075 · CI geçti (3/3)'`.
- **C5 ciDue** (K504).
  - 12 never-asked targets: the first 10.
  - A row at `NOW − 299_999` is not due; at `NOW − 300_000` it is.
  - A pending row at `NOW − 1000` is due. A null-checks row at `NOW − 1000` is not; at `NOW − 300_000` it is.
  - A row whose `pr` differs from the target's is due.
  - Order: A (row at `NOW − 400_000`), B (no row), C (row at `NOW − 350_000`) give `[B, A, C]`.
- **C6 ciToast**.
  - pending → fail gives `'delix · T075 CI kaldı: test'`; pending → 3 passes gives `'delix · T075 CI geçti (3/3)'`.
  - null when: before is undefined or null, before has no pending, after is null, or after is still pending.
- **C7 rejectClass**.
  - `Object.assign(new Error('x'), { code: 'ENOENT' })` and `new Error('spawn gh ENOENT')` give `'enoent'`.
  - `new Error('timed out')`, `'s'`, `undefined` give `'timeout'`.
  - A `Proxy` whose `get` throws gives `'timeout'` without throwing.
- **C8 ciTargets** (built with `cardOf`).
  - Lead (selfCard null):
    - in: T075 (`statePr '#103'`), T081 (`fixing`, `statePr '106'`);
    - out: T076 (`pr '#104'`, `statePr null`), T077 (`accepted`), T078 (`rejected`), T079 (`in_review`, `isMerged`),
      T080 (`isArchived`), `X001`;
    - result `[{ id: 'T075', pr: '103' }, { id: 'T081', pr: '106' }]`.
  - selfCard `'T076'` gives `[{ id: 'T076', pr: '104' }]`; selfCard `'T077'` gives `[]`.

**Integration tests** (top `P` unless noted). Default STATE: T075 `{ status: 'in_progress', tier: 2, pr: '#103' }` and
T077 `{ status: 'open', tier: 3 }` (one pending lock).
- **C9 ×2 varsayılan kapalı** (REQ-3, K551). One test per `githubChecks` value that loads: absent and `false`.
  Name: `C9 varsayılan kapalı (<value>): …`. The other values of the spec's scenario stop the module from loading
  (K551); do not add tests for them.
  - Options `{ options: { githubChecks: <value> }, timeoutMs: 30_000 }`; the absent case has only `timeoutMs`.
  - STATE has 3 open cards with PRs: T075 `'#103'`, T076 `in_review` `'104'`, T077 open tier 3 `'#105'`. Origin is
    `ORIGIN`.
  - `advance(600_000)`. Then: every run's `argv[0] === 'git'`; no run includes `remote.origin.url`; Bekleme (desktop)
    has no `'GitHub CI'`.
- **C10 tarihî PR'lar** (`ON`, 15 s). STATE: T001–T045 `accepted` with `pr: <i>` (numbers), no open card.
  `advance(130_000)`: `gh()` is empty and `reads().length > 0`.
- **C11 kötü PR alanı** (`ON`, 15 s). STATE: in_progress cards with these PR fields:
  - T075 `'#12; rm -rf ~'`;
  - T076 `'-R evil/x'`;
  - T078 `'https://github.com/other/repo/pull/5'`;
  - T079 `'#12345678'`.

  `advance(130_000)`: `gh()` is empty and `reads().length > 0`.
- **C12 kötü depo** (`ON`, 15 s). Origin `https://gitlab.com/a/b`, default STATE. `advance(130_000)`: `gh()` is
  empty, `reads().length > 0`, and Bekleme has no `'GitHub CI'`.
- **C13 argv birebir** (`ON`, 15 s).
  - After start, `reads()` has exactly 1 entry, toEqual
    `{ argv: [...K263, 'config', '--no-includes', '--file', '/p/.git/config', '--get', 'remote.origin.url'], init: { cwd: '/p', timeoutMs: 5000 } }`.
  - `advance(59_000)`: `gh()` is empty.
  - `advance(1000)`: `gh()` toEqual
    `[{ argv: ['gh','pr','checks','103','-R','github.com/tahircengiz/delixcrew','--json','name,bucket,workflow'], init: { cwd: '/', timeoutMs: 10000, env: ENV } }]`.
  - Bekleme on both surfaces: `'GitHub CI'`, `'T075 · CI geçti (1/1)'`, `"Bilgi amaçlı; merge kararı GitHub'da."`.
  - Band on both surfaces: /kapı bekliyor/ and no /CI/.
  - `toasts` toEqual `[]`.
- **C14 ayrıştırma ve terminal kaçışı** (`ON`, 30 s). `gh` answers in order:
  - first call: exit 8 with `[{name:'a',bucket:'pass'},{name:'b',bucket:'pass'},{name:'c',bucket:'pending'},{name:'d',bucket:'skipping'},{name:'e',bucket:'weird'}]`;
  - every later call: exit 1 with `[{name:'\u001B[2J\u202Etest',bucket:'fail'},{name:'a',bucket:'pass'},{name:'b',bucket:'pass'}]`.

  Steps:
  - `advance(60_000)`: the band on both surfaces shows `'T075 · CI 2/3 · 1 sürüyor'` and no /kapı bekliyor/.
  - `advance(60_000)`: 2 gh calls.
    - `toasts` toEqual `['delix · T075 CI kaldı:  [2J test']` (two spaces: the cleaned name begins with one).
    - The band and Bekleme on both surfaces show `'T075 · CI kaldı:  [2J test'`.
    - No Text there, and no toast, matches `/[\u001B\u202E]/`.
  - `advance(240_000)`: still 2 calls.
  - `advance(60_000)`: 3 calls; `toasts.length` is still 1.
- **C15 kapı ve CI birlikte** (REQ-5; `ON`, 15 s).
  - STATE: T074 in_progress, T075 in_progress `'#103'`, T076 `in_review` `'104'`, T077 open tier 3.
  - Disk: `R74` = `''` at `t0 − 3000`.
  - `gh` by `argv[3]`: `'103'` → exit 1 `[{name:'test',bucket:'fail'},{name:'lint',bucket:'pass'}]`; `'104'` → exit 8
    `[{name:'build',bucket:'pending'}]`.
  - `advance(60_000)`:
    - band on both surfaces: `'T074 · yerel kapı 1:03'` and no /CI/;
    - Bekleme on both surfaces: `'T074 · yerel kapı 1:03'`, `'GitHub CI'`, `'T075 · CI kaldı: test'`,
      `'T076 · CI 0/1 · 1 sürüyor'`.
  - Set `R74` = `PASS` at `t0 + 61_000`, then `advance(4000)`:
    - band on both surfaces: `'T075 · CI kaldı: test'`, no `'+1'`, no /yerel kapı/, no /kapı bekliyor/;
    - `toasts` toEqual `['delix · T074 yerel kapı geçti · 1 dk 4 sn']`.
- **C16 hatalar** (`ON`, 15 s). STATE: T075–T079 in_progress with `'#201'`…`'#205'`. `gh` by `argv[3]`:
  - `'201'`: answer `{ deny: 'spawn gh ENOENT' }` (the call rejects naming it: class `enoent`, K552);
  - `'202'`: throw `new Error('timed out after 10000 ms')` (the kit rejects the call without it: class `timeout`,
    K552);
  - `'203'`: `out('STDOUT-TEXT', 4, 'STDERR-TEXT')`;
  - `'204'`: `out('not json STDOUT-TEXT')`;
  - `'205'`: `out('[' + ' '.repeat(1_048_575) + ']')` (valid JSON, 1 MiB + 1 byte).

  `advance(60_000)`:
  - Bekleme (desktop) shows `'T075 · CI ?'` … `'T079 · CI ?'`.
  - The logs that start with `CI_LOG` equal those of the classes `enoent`, `timeout`, `exit 4`, `parse`, `parse`, in
    that order.
  - No log matches `/STDOUT-TEXT|STDERR-TEXT|timed out|spawn/`; no op starts with `set `; `toasts` toEqual `[]`.
- **C17 kart oturumu** (top `W75`; `ON`).
  - STATE: T075 in_progress with no `pr`; T076 in_progress `'104'`.
  - Disk adds `${W75}/.delix/report.md` = `'**PR:** #103\n'`.
  - `advance(60_000)`: exactly 1 gh call, with `argv[3] === '103'`.
- **C18 lead oturumu** (top `P`, the same disk as C17; `ON`). `advance(60_000)`: exactly 1 gh call, with
  `argv[3] === '104'`; Bekleme has `'T076 · CI geçti (1/1)'` and no /T075 · CI/.
- **C19 ritim ve bütçe** (`ON`, 30 s). STATE: T080–T091 in_progress with `pr` 301–312 (numbers).
  - After start, clear the call log (`runs.length = 0`).
    `advance(20_100)`: git runs are > 0 and ≤ 14 (5 + 3N, N = 3); `reads().length`
    is 1; `gh()` is empty.
  - Then gh counts: `advance(39_900)` → 10 calls, `argv[3]` `'301'`…`'310'` in order; `advance(60_000)` → 12;
    `advance(180_000)` → 12; `advance(60_000)` → 22; `advance(60_000)` → 24.

**U11** (`gate.test.ts`, A7).

**Red before the change:** C1–C8, C10–C19 and U11 (19 tests). The 2 C9 tests pass on the base code because they
assert only absences.

## Global Constraints (verbatim from the spec, plus the lead's rules)
- §2: "`$.http.fetch` ile GitHub API'si, token okumak, `git fetch`; CI yeniden başlatma, log indirme, PR'a yazma
  düğmesi." "github.com dışındaki uzak depolar (GHE, GitLab): CI satırı yok (K507)." "CI sonucunu oturumlar arasında
  paylaşmak". "`/delixcrew:status`, `scripts/board.py` ve `parse.ts` (parite ikizi yok, K497)." "delix-board sürüm
  artışı ve H'nin CHANGELOG maddesi: G ve H için ortak 🔐 sürüm kartı".
- REQ-3: "Kapalıyken board hiçbir `gh` süreci başlatmaz ve depo kimliğini okumaz." "önceki tur bitmeden yeni tur
  başlamaz" "debug loga yalnız sabit sınıf (`timeout`, `enoent`, `exit <k>`, `parse`) yazılır, stdout ya da stderr
  değil."
- REQ-4: "bu metin dosyaya, `$.store`'a, debug loga ya da model bağlamına yazılmaz."
- §5: "CI sonucu yalnız `$.state`'te."
- §6: "`gh` yalnız okur: tek argv biçimi birebir test edilir, kabuk yok, PR numarası ve depo kimliği allowlist'ten
  (K498, K507); kullanıcının mevcut `gh` oturumu kullanılır, mod token okumaz, `$.http.fetch` yok." "Depo kimliği
  `--no-includes --file <common_dir>/config` ile okunur; `config.worktree`, include ve `insteadOf` okunmaz."
- K497: "`parse.ts` ve parite fixture'ı değişmez". K513: "T075 `Snapshot`'a `slug` eklerken atom şeklini
  `snapshot-7`'ye çıkarır".
- Lead: "No secret-shaped literal in tests (the push is gitleaks-scanned since T077). No new dependency. No raw
  control/format characters in source or tests: write them as `\uXXXX` escapes."
- Design: there is no DESIGN.md; the tokens are `gfx.tsx` and `docs/spec/delix-board.md` §7. Use only `gfx.tsx`
  exports; no new colour, icon, component or emoji.

## Steps
1. **Baseline.** `claude plugin test plugins/delix-board` → 81 pass, 0 fail, 3 files. `bash tests/site_tests.sh`
   passes. Check `wc -l` against the anchors. Each of the A12 and A13 substrings occurs exactly once in its file.
   If anything differs, stop with `NEEDS_CONTEXT`.
2. **Interface first.**
   - Apply A5 and A6 (the C9 `false` test needs the declared field to load).
   - Create `ci.ts` with D1's header, imports, constants and types; every function body is
     `throw new Error('T075: not implemented')`.
   - Apply A1. `repoSlug` is only called with `github` on, and nothing turns it on yet.
   - Run: 81 pass.
3. **Red.** Write `ci.test.ts` and apply A7. Expect 83 pass, 19 fail, 102 total; the 19 are the names under "Red
   before the change". If the total is not 102, stop with `NEEDS_CONTEXT`.
4. **Green.** Write the D1 bodies, then apply A2, A3 and A4. Run: 102 pass, 0 fail, 4 files. If an old test
   fails, do not change it: stop with `NEEDS_CONTEXT` and quote the failure.
5. **Docs.** Apply A8–A13. Then run `bash tests/site_tests.sh`.
6. Run Verification and write its output to `.delix/evidence/verification.txt`, one block per command.
7. **Commit and open the PR**, each command in its own call:
   - `git add` with the 15 paths by name.
   - `git commit -m "T075: delix-board GitHub CI satırı, githubChecks ve K520 (Spec H REQ-3, REQ-4, REQ-5 sınıf 4–5, REQ-6)"`
   - `git push -u origin HEAD`
   - Write `.delix/pr-body.md` with the Write tool, holding `## How I tested`.
   - `gh pr create --title "<subject>" --body-file .delix/pr-body.md`

## Verification command → expected output
- `claude plugin test plugins/delix-board` → 102 pass, 0 fail, 4 files.
- `claude plugin validate plugins/delix-board` → passes; `claude plugin validate .` → exit 0.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0 (includes `site_tests.sh`).
- `git diff --name-only origin/main...HEAD` → exactly the 15 Files paths.
- `git diff --quiet origin/main...HEAD -- CHANGELOG.md .claude-plugin scripts site/index.html site/tr/index.html tests/fixtures/board_parity.json plugins/delix-board/hooks/hooks.json plugins/delix-board/hooks/parse.ts plugins/delix-board/hooks/gfx.tsx plugins/delix-board/hooks/share.ts plugins/delix-board/hooks/wait.ts plugins/delix-board/tests/board.test.tsx plugins/delix-board/tests/share.test.ts plugins/delix-board/tests/fixtures.ts plugins/delix-board/tests/board_parity.ts`
  → exit 0.
- `git diff origin/main...HEAD -- plugins/delix-board/tests/gate.test.ts plugins/delix-board/types/index.d.ts | grep -c '^-[^-]'`
  → `0`.
- `python3 -c "import json; d=json.load(open('plugins/delix-board/.claude-plugin/plugin.json')); g=d['userConfig']['githubChecks']; print(d['version'], g['type'], g['default'], sorted(d['userConfig']))"`
  → `0.1.7 boolean False ['extraPatterns', 'githubChecks']`.
- `grep -cE "from 'claude-code'|[$][.]|process[.]|fetch[(]" plugins/delix-board/hooks/ci.ts` → `0`.
- `git diff -U0 origin/main...HEAD -- plugins/delix-board/hooks | grep '^+' | grep -cE 'process[.]run|fs[.]write|http[.]fetch|store[.](set|delete)|env[.]get'`
  → `1` (the `askChecks` call).
- Exact strings, with `grep -cF`:
  - `"shape: 'snapshot-7'"` in register.tsx → `1`; `"snapshot-6"` in register.tsx → `0`;
  - `"shape: 'ci-1'"` in register.tsx → `1`; `"options.githubChecks === true"` in register.tsx → `1`;
  - `"age >= -60_000 && age < gateLimitMs(n)"` in gate.ts → `1`.
- `grep -cF githubChecks README.md README.tr.md site/usage.html site/tr/usage.html` → `1` for each file.
- Raw control or format characters:
  `python3 -c "import sys,unicodedata as u; [print(f, sum(1 for c in open(f,encoding='utf-8').read() if c != '\n' and u.category(c) in ('Cc','Cf'))) for f in sys.argv[1:]]" plugins/delix-board/hooks/ci.ts plugins/delix-board/tests/ci.test.ts plugins/delix-board/tests/gate.test.ts`
  → `0` for each.
- Doc line lengths:
  - `git diff -U0 origin/main...HEAD -- plugins/delix-board/README.md docs/spec/delix-board.md README.md README.tr.md | python3 -c "import sys; [print(len(l)) for l in sys.stdin.read().splitlines() if l.startswith('+') and not l.startswith(('+++','+|')) and len(l) > 121]"`
    → no output.
  - `git diff -U0 origin/main...HEAD | LC_ALL=C awk '/^\+/ && !/^\+\+\+/ && / $/'` → no output.

## Review Focus
- **Off by default:** only `=== true` turns it on, read once. With it off: no timer, no `gh`, no origin read
  (C9 ×2; the engine refuses non-boolean values, K551).
- **The one call:** the exact argv, cwd `/`, the 4 env vars, the 10 s timeout, no shell (C13). The PR and the
  repository id come from allowlists (C1, C2, C11, C12). The origin read uses only the `--no-includes --file` form.
- **Nothing from `gh` leaks:** the debug log gets `CI_LOG` plus a class only (C16); the size limit applies before the
  parse (C16's 1 MiB of spaces); no store or file write (the grep counts exactly 1 added process call). The names
  pass through `cut` (C14).
- **Rhythm and budget:** busy flag, at most 10 a round, pending asked again each round, others after 5 min (C5, C19);
  the look makes 5 + 3N calls with the option on, and the K257 tests are unchanged. The busy rule has no integration
  test: read it.
- **Scope:** `OPEN_STATUSES`, not archived or merged, `selfCard`; STATE-only PRs outside a card session (C8, C17, C18).
- **Band order** (1)…(7) and `+k` within a class only (C15).
- **K520:** the one changed condition and U11. **plugin.json:** only `userConfig.githubChecks`; the version is 0.1.7.
- **Docs:** the EN/TR twins match; the network and process facts are exact; wrap widths are kept.

## Don'ts
- Untouchable:
  - hooks: `parse.ts`, `gfx.tsx`, `share.ts`, `wait.ts`, `plugins/delix-board/hooks/hooks.json`;
  - tests: `board.test.tsx`, `share.test.ts`, `fixtures.ts`, `board_parity.ts`, `tests/fixtures/board_parity.json`;
  - in `gate.test.ts`, every existing line (append only);
  - also `scripts/**`, `docs/delix/**`, `CHANGELOG.md`, the root `.claude-plugin/**`, `site/index.html` and
    `site/tr/index.html`.
- No `$.http.fetch`, no `$.env.get`, no token, no `gh` argv other than `checksArgv`, no shell. Do not run
  `gh pr checks` yourself; the tests answer it.
- No version bump and no CHANGELOG change.
- No secret-shaped literal in tests; no new dependency; no raw control or format characters.
- In code, tests, docs, the commit message and the PR body, describe K520 only as the rule "an mtime more than 60 s
  in the future is not a running gate" and its test, and name it "K520" only.
- If an existing test fails, do not change it: stop with `NEEDS_CONTEXT`.

## Out of scope
- REQ-7 and T076's parts.
- CHANGELOG, the version and the real-channel desktop check (§7 DoD): the shared 🔐 release card.
- GHE and mirrors (K507); sharing CI results across sessions; `parse.ts` and the `cut` surrogate note (§8 P2).

## Report contract
`.delix/report.md` (≤ 1K tokens) holds:
- the status token;
- the baseline, red and green counts, and the names of the red tests;
- the Verification outputs (also in the evidence file);
- the `**PR:**` line and the branch;
- assumptions, and every hook denial.

Do not write `STATE.json`. Read only this card and spec §3–§6 and §9.

## Review findings (filled by the lead)
- Round 1 (head `77efacb`, 2026-12-02): deterministic gates green: CI `check` and `test` passed; the Stop gate's two
  commands `[exit 0]`; the lead's run from `git archive 77efacb` 102 pass, 0 fail, `claude plugin validate` and
  `bash tests/site_tests.sh` passed. The diff is the 15 Files paths; the one protected path is `plugin.json` (🔐,
  approved); no existing test changed (U11 appended). Thirteen of the fourteen prototyped files are byte for byte the
  lead's prototype; `gate.ts` differs only in `>=` on line 74: the lead box's `gate.ts` prefix `0b760a45e182` came
  from a prototype taken before the bound became `>=`; the card's text asks for `>=`, and the right prefix is
  `cd6fba9ab8ba` (the implementer's concern 1, the lead's error). qa **ACCEPT** (P0 0, P1 0, P2 0). security
  **🔐 HUMAN_APPROVAL** (no finding; the protected path alone). `/security-review` (Tier 3, run on the head commit in
  an isolated worktree): no vulnerability. Two "unsure" notes, not findings:
  - A STATE card id that is a built-in object property name (`constructor`) stops the band and Bekleme from
    drawing. The lead reproduced it in scratch copies on the head and on base `c329324` alike: older than this
    card. Intake I051 (`T075.R1.1`, `defer` by the table).
  - The sentence "written to no file, store or log": the engine reference says `$.state` values are held by the
    host for the session and only `$.store` keeps a value past it; the sentence stands.
  The implementer's concern 2 (the write gate refused a file outside the worktree) is the documented rule (A13);
  concern 3 (`gh pr checks` not run by hand): the lead read it, CI green.
