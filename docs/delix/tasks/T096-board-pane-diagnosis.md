# T096 — delix-board: pane open diagnosis, honest reply, render fallback (I072)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T096 | S | 2 | backend | 58 | open |

> **Lead prototype (2026-12-18):** a scratch copy of `1e7bf12`; a script applied this card's own blocks (E1–E9, D1–D5,
> the test file).
> - Red (test file and E9): 108 pass, 7 fail (T096-1 … T096-5, S9, `the file ran to its end`), 5 files.
> - Green: 114 pass, 0 fail, 5 files, on Claude Code 2.1.334 (the CLI) and 2.1.346 (the VS Code extension's engine).
>   One 2.1.334 run had I1 (`gate.test.ts`) time out at 5 s under load average 20; three reruns were green.
> - `claude plugin validate plugins/delix-board` and `claude plugin validate .`: passed with warnings; against the base
>   only the call line (`$.ui.panes (via ownPane)`) differs and S9's warning lines move down by one.
> - Repository suite (Step 5): exit 0, 31 files, 7 min 58 s.
> - numstat: register.tsx 57/9 · pane.test.tsx 177/0 · share.test.ts 2/1 · README.md 13/0 · delix-board.md 17/1.
> - sha256 after (first 12): register.tsx `6b92d2e863f4` · pane.test.tsx `1f196d590c61` · share.test.ts `5201bef21a8f`
>   · README.md `54d7ab5a7579` · delix-board.md `509b6fca80af`.
> - Added `.md` lines at most 120 characters, no trailing space, no Cc/Cf character in any added line.

**Goal (1 sentence):** every pane open, the first drawing after it and a failed drawing leave one bounded debug
line; `/delix-board` says honestly whether the pane is drawn; a throwing Pane render draws one line of text
instead of being unloaded; so a real VS Code run after the merge can show the cause. · **Spec:** none (size S; gate 1
is this card's approval). Source: intake I072 (`docs/delix/intake.json`) and the maintainer's decisions D1–D3 in chat,
2026-12-18 (K672–K674).

## Behaviour (what the maintainer approves at gate 1)
1. Each open, from any of the three callers (the board's start, `/delix-board`, the band's Pano button), writes one
   debug line: the host's `isPlaced`, the `reason` when it is false, and this plugin's pane from `$.ui.panes()`. A
   refused open writes `pane open rejected` and never leaves an unhandled rejection.
2. `/delix-board` replies:
   - `delix panosu açıldı (<view>).` when the host says placed (unchanged);
   - `delix panosu açık ama bu yüzeyde çizilmedi: <reason>` when it is open but not drawn;
   - `delix panosu açılamadı; nedeni debug log'da.` when the open is refused.
3. The first Pane render after each open writes the surface and the seat (D2); later renders write nothing.
4. A Pane render that throws writes `pane render failed` and draws one Text line.
5. Not changed: the start rule (K568, D1), no automatic reopen, no `ui.close` hook, delix-board stays 0.2.1.
6. One existing test changes one assertion: S9 in `share.test.ts` expected no debug line at all; it now expects
   exactly the board's two pane lines (sorted), which carry host fields only, so the bad entries still add none.

## Files (base `1e7bf12`; these five only)
- Modify: `plugins/delix-board/hooks/register.tsx` (E1–E8: lines 7, 13, 31, 33, 136–138, 174–175, 199–204, 319–322)
- Create (test): `plugins/delix-board/tests/pane.test.tsx` (new file; exactly the block under Steps)
- Modify (existing test, one assertion only): `plugins/delix-board/tests/share.test.ts` (E9: line 526, S9)
- Modify: `plugins/delix-board/README.md` (D1: after line 128)
- Modify: `docs/spec/delix-board.md` (D2–D5: after lines 208, 213, 233 and 301; line 269)

## Interfaces
- **Produced** (inside register.tsx, not exported):
  - `openPane($): Promise<UiOpenResult | null>` (null = refused, already logged);
  - `diag($, text)`, which never throws and keeps at most 300 characters;
  - `ownPane($): Promise<string>`;
  - `rt.isRenderOwed`.
- **Debug lines, all `{ to: 'debug' }`:**
  - `delix-board: pane open isPlaced <b>[ reason <r>] · <own pane>`;
  - `delix-board: pane open rejected: <e>`;
  - `delix-board: pane render surface <s> placement <p>`;
  - `delix-board: pane render failed: <e>`.
- **Consumed, unchanged:**
  - `cut(raw, n)` (`plugins/delix-board/hooks/parse.ts:819-822`; control and format characters become spaces, ends
    in `…`);
  - `PANE`, `VIEWS`, `pane`, `band` (`views.tsx:17,19,714,736`);
  - `makeKit` (`gfx.tsx:141`);
  - host `$.ui.open`, `$.ui.panes`, `$.ui.log`, `$.ui.resolve`.

## Global Constraints (verbatim)
- Spec §8 (`docs/spec/delix-board.md:230-233`): "`/delix-board` komutu her oturumda kaydedilir; UI çizmez. … mod
  `session.attach`'e, yani oturum açılana dek başlamaz … (K568)."
- D1: `/delix-board` while the board is not active stays out of scope; the command calls no `activate`, no `findTop`
  and no timer.
- D2: "the first Pane render after each open writes one debug line with the surface name".
- I072 reason: "The open result and render errors are never recorded and the closed-pane reply has no test".
- Host, `unload`: "`unload` drops a pane nothing draws any more (its plugin unloaded, or its drawing threw): it is gone
  before the hooks hear of it, and its opener's hooks do not run."
- Text rules:
  - added `.md` lines are at most 120 characters (measure with python3 `len()`, not awk);
  - no trailing space;
  - no raw control or format character (write `\uXXXX` in code and tests).
- No visual change beyond the one fallback Text line (no colour, no token).

## Edit anchors (`register.tsx`, base `1e7bf1282cfd41bdb85971190bc80a46992389d2`)
Use the Edit tool for every anchor. Each Find occurs exactly once, and no Find or Replace starts or ends with a space.

**E1** line 7: Find `import type { EngineInterface, Register } from 'claude-code'` → Replace
`import type { EngineInterface, Register, UiOpenResult } from 'claude-code'`.

**E2** line 13: Find `import { backgroundOutputPath, matchCommand } from './parse'` → Replace
`import { backgroundOutputPath, cut, matchCommand } from './parse'`.

**E3** line 31: Find `isCiOn: boolean; isCiBusy: boolean }` → Replace
`isCiOn: boolean; isCiBusy: boolean; isRenderOwed: boolean }`.

**E4** line 33: Find `isCiOn: false, isCiBusy: false }` → Replace `isCiOn: false, isCiBusy: false, isRenderOwed: false }`.

**E5** lines 136–138: Find the whole current `openPane` (`function openPane($: EngineInterface) {` /
`  return $.ui.open({ id: PANE, title: 'delix' })` / `}`). Replace:
```ts
/** I072: the most a pane diagnosis line holds; its variable parts are cut to 200 characters first. */
const DIAG_MAX = 300

/** I072: one debug line of at most DIAG_MAX characters; a `$.ui.log` that throws loses the line, nothing else. */
function diag($: EngineInterface, text: string) {
  try {
    $.ui.log(text.slice(0, DIAG_MAX), { to: 'debug' })
  } catch {
    // the line is lost; the caller goes on
  }
}

/** I072: this plugin's own pane as `$.ui.panes()` lists it; `panes ?` when the call fails or this build lacks it. */
async function ownPane($: EngineInterface): Promise<string> {
  try {
    const p = (await $.ui.panes()).find(x => x.id === PANE)
    return p === undefined ? 'pane not listed' : `shown ${p.isShown} focused ${p.isFocused} placed ${p.isPlaced}`
  } catch {
    return 'panes ?'
  }
}

/**
 * I072: opens the pane for its three callers (activate, the command, the band's Pano button) and writes one debug
 * line. A refused open is logged and gives null, so the `void` callers leave no unhandled rejection.
 */
async function openPane($: EngineInterface): Promise<UiOpenResult | null> {
  rt.isRenderOwed = true
  const opened = await $.ui.open({ id: PANE, title: 'delix' }).catch((error: unknown) => {
    diag($, `delix-board: pane open rejected: ${cut(String(error), 200)}`)
    return null
  })
  if (opened === null) return null
  const reason = opened.isPlaced ? '' : ` reason ${cut(opened.reason, 200)}`
  diag($, `delix-board: pane open isPlaced ${opened.isPlaced}${reason} · ${await ownPane($)}`)
  return opened
}
```

**E6** lines 174–175: Find `rt.isCiOn = options.githubChecks === true\n  rt.isCiBusy = false` → Replace the same
text, then a newline, then `  rt.isRenderOwed = false`.

**E7** lines 199–204: Find `const opened = await openPane($)\n    return {` → Replace
``const opened = await openPane($)\n    if (opened === null) return { text: `delix panosu açılamadı; nedeni debug log'da.` }\n    return {``.
Then Find `: 'delix panosu bu yüzeyde açılamadı.',` → Replace
``: `delix panosu açık ama bu yüzeyde çizilmedi: ${cut(opened.reason, 200)}`,``.

**E8** lines 319–322: Find:
```text
on('ui.render', { component: 'Pane', requestId: 'delix-board' }, async ($, e) => {
    const k = makeKit($, e, e.props.bodyColumns)
    return pane($, await context($, k))
  })
```
Replace:
```text
// I072: the first render after each open says where it drew (D2); a throw draws one line, so the host does not
  // unload the pane, and writes one debug line.
  on('ui.render', { component: 'Pane', requestId: 'delix-board' }, async ($, e) => {
    if (rt.isRenderOwed) {
      rt.isRenderOwed = false
      diag($, `delix-board: pane render surface ${cut(String(e.surface), 20)} placement ${cut(String(e.props.placement), 20)}`)
    }
    try {
      const k = makeKit($, e, e.props.bodyColumns)
      return pane($, await context($, k))
    } catch (error) {
      diag($, `delix-board: pane render failed: ${cut(String(error), 200)}`)
      const { Text } = $.ui.resolve(e)
      return <Text>delix panosu çizilemedi; ayrıntı debug log'da.</Text>
    }
  })
```

**E9** `plugins/delix-board/tests/share.test.ts` line 526 (S9), the only change to an existing test: Find
`expect(logs).toEqual([])` (once in the file) → Replace these two lines (the second keeps the two-space indent):
```text
// T096 (I072): the board's own pane lines carry host fields only; the bad entries add no line.
  expect([...logs].sort()).toEqual(['delix-board: pane open isPlaced true · panes ?', 'delix-board: pane render surface terminal placement dock'])
```

## Doc anchors
**D1** `plugins/delix-board/README.md`, after line 128
(``gives no toast; a run that began before you opened it stays untracked.``), add these lines.
```text
In the VS Code extension the board uses the desktop app's views; Claude Code's plugin types say the editor draws each
SVG as an image. Where the extension places the pane is not documented and has not been checked.
`/delix-board` answers `delix panosu açıldı (<view>).` when Claude Code reports the pane placed: the host's word that
it drew the pane, not a check that it is in view. When the pane is open but not drawn on this surface, it answers
`delix panosu açık ama bu yüzeyde çizilmedi: <reason>` with Claude Code's reason, and when Claude Code refuses the
open, `delix panosu açılamadı; nedeni debug log'da.` The board writes one line to Claude Code's debug log for each
open: `delix-board: pane open isPlaced <true|false>` (with `reason <text>` when false) and the pane's shown, focused
and placed state as Claude Code lists it, or `delix-board: pane open rejected: <error>`; for the first drawing after
each open, `delix-board: pane render surface <surface> placement <seat>`; for a drawing that fails,
`delix-board: pane render failed: <error>`, and the pane then shows one line of text instead of the board.
If `isPlaced true` lines come with no render line, Claude Code did not ask the board to draw; a render line with no
failed line means the board handed over its drawing. The variable parts are cut to 200 characters, with control and
format characters turned into spaces.
```

**D2** `docs/spec/delix-board.md`, after line 208
(``**Açılış:** mod başlayınca (§8) delix projesi bulunursa pane bir kez açılır.``), add:
```text
**Açılış yanıtı (I072, T096):** host `isPlaced: true` derse `delix panosu açıldı (<görünüm>).` (host pane'i
yerleştirdi; görünür olduğu doğrulanmaz), `false` derse `delix panosu açık ama bu yüzeyde çizilmedi: <reason>`,
açılışı reddederse `delix panosu açılamadı; nedeni debug log'da.` Üç açılış yolu (mod başlangıcı, komut, banddaki
Pano) aynı `openPane`'i kullanır. Pane render'ı hata atarsa tek satır metin çizilir; host hata atan pane'i `unload`
ile düşürür. Debug log satırları §8'de.
```

**D3** after line 233
(``satırı çizmez, toast vermez; açılmadan önce başlayan koşu sonra da izlenmez (K568).``), add a bullet.
```text
- Debug log (I072, T096; yalnız `{ to: 'debug' }`): her pane açılışı bir satır yazar:
  `delix-board: pane open isPlaced <true|false>`, `false` ise `reason <host metni>`, ardından `$.ui.panes()`'te kendi
  pane'inin shown, focused, placed alanları (çağrı başarısızsa `panes ?`); reddedilen açılış
  `delix-board: pane open rejected: <hata>`. Her açılıştan sonraki ilk Pane render'ı
  `delix-board: pane render surface <yüzey> placement <yer>`, hata atan render `delix-board: pane render failed: <hata>`
  yazar. Değişken alanlar `cut(…, 200)` ile kesilir (kontrol ve biçim karakterleri boşluk), satır en çok 300
  karakter; yalnız sabit önek, host alanları ve hata metni. `$.ui.log` hata atarsa satır düşer, açılış ve çizim sürer.
```

**D4** Two edits:
- After line 213
  (``  lock, git-merge, timer, check-circle, x-circle, alert-triangle, flask, users, file). Çubuk ve sparkline Svg.``),
  add `  VS Code eklentisi Svg'yi görüntü olarak çizer (Claude Code eklenti tipleri, 2.1.346); pane'in VS Code'da nereye`
  and `  yerleştiği belgelenmemiş ve doğrulanmadı (I072).`
- Line 269: Find ``   `desktop` yüzeyinde.`` → Replace
  ``   `desktop` yüzeyinde; (e) pane açılış yanıtı, debug log satırları, render yedeği ve `vscode` yüzeyinde dört görünüm``
  + newline + ``   ile band (I072, `tests/pane.test.tsx`).``

**D5** after line 301 (``  tests/ci.test.ts                Spec H REQ-3, REQ-4, REQ-5 sınıf 4–5 (GitHub CI)``), add
``  tests/pane.test.tsx             I072: pane açılış tanısı ve yanıtı, render yedeği, vscode yüzeyi``. The description
starts at column 35, as on line 301.

## Steps
1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `git diff --quiet 1e7bf1282cfd41bdb85971190bc80a46992389d2 HEAD -- plugins/delix-board/hooks/register.tsx plugins/delix-board/tests/share.test.ts plugins/delix-board/README.md docs/spec/delix-board.md`
     → exit 0;
   - `test ! -e plugins/delix-board/tests/pane.test.tsx` → exit 0;
   - `grep -cF` of each Find → `1`;
   - `claude plugin test plugins/delix-board` → 108 pass, 0 fail, 4 files.
2. **Red.** Write `plugins/delix-board/tests/pane.test.tsx` with the Write tool, exactly this block, apply E9 to
   `share.test.ts`, and run `claude plugin test plugins/delix-board` → 108 pass, 7 fail: T096-1 … T096-5, S9, and the
   kit's `the file ran to its end` line (the base leaves the refused open of T096-3 unhandled). T096-6 passes on the
   base: it is a coverage test. Any other result: stop with `NEEDS_CONTEXT`.
```tsx
// T096 (I072): the pane open's debug lines, the command's reply, the render fallback and the VS Code surface. Its own world: board.test.tsx's world() answers every open with isPlaced true, and test hooks nest first
// outermost, so a later ui.open hook there would never be asked.
import type { On } from 'claude-code'
import { expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'

import { FILES, ROOT, WORKTREES } from './fixtures'

/** A distinct, rising clock per test, between gate.test.ts and share.test.ts: the board's caches and `rt` live as long as the module. */
const T = (i: number) => 1.85e12 + i * 1e8

const PANE = {
  plugin: 'delix-board',
  component: 'Pane',
  requestId: 'delix-board',
  props: { title: 'delix', isFocused: false, bodyColumns: 80, placement: 'dock', scroll: { offset: 0, bodyRows: 200 }, view: {} },
} as const

const BAND = {
  plugin: 'delix-board',
  component: 'AbovePrompt',
  props: { hasSurvey: false, isCollapsed: false, isWorking: false, maxRows: 6, bodyColumns: 80, scroll: { offset: 0, bodyRows: 6 }, view: {} },
} as const

const ASKED = { command: 'delix-board', origin: { kind: 'composer' }, presentation: { isFullscreen: false, columns: 120 } } as const
const runBoard = ($: Engine, args = '') => $.command.run({ ...ASKED, args })

type Open = { isPlaced: true } | { isPlaced: false; reason: string } | 'deny'
type Line = { to: string; text: string }

/** board.test.tsx's fixture project; the open answers `open`; the debug log and the opens are kept. */
function paneWorld(on: On, t0: number, open: Open = { isPlaced: true }) {
  const logs: Line[] = []
  const opens: string[] = []
  const now = mock.clock(on, { now: t0 })
  mock.store(on)
  const missing = (path: string) => new Error(`ENOENT: ${path}`)
  const out = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
  on('process.run', (_, e) => {
    if (e.argv.includes('rev-parse')) return out(`${ROOT}\n.git\n`)
    if (e.argv.includes('log')) return out('\n')
    if (e.argv.includes('status')) return out('')
    if (e.argv.includes('-z')) return out(WORKTREES.replace(/\n/g, '\0'))
    return out(WORKTREES)
  })
  on('fs.exists', (_, e) => ({ value: e.path in FILES }))
  on('fs.stat', (_, e) => {
    const text = FILES[e.path]
    if (text === undefined && Object.keys(FILES).some(p => p.startsWith(e.path + '/'))) return { value: { kind: 'dir', size: 0, mtimeMs: 1, isLink: false } }
    if (text === undefined) throw missing(e.path)
    return { value: { kind: 'file', size: text.length, mtimeMs: 1, isLink: false } }
  })
  on('fs.read', (_, e) => {
    const text = FILES[e.path]
    if (text === undefined) throw missing(e.path)
    return { value: text }
  })
  on('fs.list', (_, e) => {
    const prefix = e.path.replace(/\/$/, '') + '/'
    const names = Object.keys(FILES).filter(p => p.startsWith(prefix) && !p.slice(prefix.length).includes('/')).map(p => p.slice(prefix.length))
    if (names.length === 0) throw missing(e.path)
    return { value: names.map(name => ({ name, kind: 'file', size: 1, mtimeMs: 1, isLink: false })) }
  })
  on('command.register', () => ({ value: { command: 'delix-board' } }))
  on('ui.open', (_, e) => {
    opens.push(e.id)
    return open === 'deny' ? { deny: 'pane delix-board is held by another plugin' } : { value: open }
  })
  on('ui.panes', () => ({ value: [{ id: 'delix-board', title: 'delix', isShown: true, isFocused: false, isPlaced: open !== 'deny' && open.isPlaced }] }))
  on('ui.log', (_, e) => {
    logs.push({ to: e.to, text: e.text })
    return { value: undefined }
  })
  on('ui.status', () => ({ value: undefined }))
  on('ui.toast', () => ({ value: undefined }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('session.attach', (_, e) => ({ clientId: e.clientId }))
  on('session.surfaces', () => ({ value: [] }))
  on('session.cwd', () => ({ value: ROOT }))
  const lines = (prefix: string) => logs.filter(l => l.text.startsWith(prefix)).map(l => l.text)
  return { logs, opens, now, lines }
}

/** An interactive session in the fixture project: the board starts and opens the pane once. */
async function start($: Engine, now: { settle: () => Promise<unknown> }) {
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  await now.settle()
}

/** Every line went to the debug log, is at most 300 characters and holds no control or format character. */
const clean = (logs: Line[]) => logs.every(l => l.to === 'debug' && l.text.length <= 300 && !/[\p{C}\u2028\u2029]/u.test(l.text))

test('T096-1 a placed open: /delix-board asks for one open, names the view, and each open writes one line (I072)', async ($, on) => {
  const { logs, opens, now, lines } = paneWorld(on, T(1))
  await start($, now)
  expect(opens).toEqual(['delix-board'])
  expect((await runBoard($, 'bekleme')).text).toBe('delix panosu açıldı (Bekleme).')
  expect(opens).toHaveLength(2)
  expect(lines('delix-board: pane open ')).toEqual(Array(2).fill('delix-board: pane open isPlaced true · shown true focused false placed true'))
  expect(clean(logs)).toBe(true)
})

test('T096-2 an open not drawn: the reply says so with the host reason, cleaned and cut (I072)', async ($, on) => {
  const reason = `surfaces place nothing: vscode\u0007\u202E${'x'.repeat(400)}`
  const shown = `surfaces place nothing: vscode ${'x'.repeat(400)}`.slice(0, 199) + '…'
  const { logs, now, lines } = paneWorld(on, T(2), { isPlaced: false, reason })
  await start($, now)
  expect((await runBoard($)).text).toBe(`delix panosu açık ama bu yüzeyde çizilmedi: ${shown}`)
  expect(lines('delix-board: pane open isPlaced')).toEqual(Array(2).fill(`delix-board: pane open isPlaced false reason ${shown} · shown true focused false placed false`))
  expect(clean(logs)).toBe(true)
})

test('T096-3 a refused open: one rejected line per open; the command and the band button still answer (I072)', async ($, on) => {
  const { logs, opens, now, lines } = paneWorld(on, T(3), 'deny')
  await start($, now)
  expect((await runBoard($)).text).toBe(`delix panosu açılamadı; nedeni debug log'da.`)
  const band = await $.ui.mount({ ...BAND, surface: 'desktop' })
  await band.press({ key: 'band-open' })
  await band.unmount()
  expect(opens).toHaveLength(3)
  expect(lines('delix-board: pane open rejected: ')).toHaveLength(3)
  expect(lines('delix-board: pane open isPlaced')).toEqual([])
  expect(clean(logs)).toBe(true)
})

test('T096-4 a Pane render that throws writes one failed line and draws one Text instead (I072)', async ($, on) => {
  const broken = { isOn: false }
  on('state.get', { plugin: 'delix-board', key: 'ci' }, (_, e, next) => (broken.isOn ? { deny: 'T096 test: read refused' } : next(e)))
  const { logs, now, lines } = paneWorld(on, T(4))
  await start($, now)
  broken.isOn = true
  const ui = await $.ui.mount({ ...PANE, surface: 'desktop' })
  expect((await ui.findAll({ type: 'Text' })).map(t => t.text)).toEqual([`delix panosu çizilemedi; ayrıntı debug log'da.`])
  await ui.unmount()
  expect(lines('delix-board: pane render failed: ')).toHaveLength(1)
  expect(clean(logs)).toBe(true)
})

test('T096-5 the first Pane render after each open writes the surface and the seat; later renders write none (I072 D2)', async ($, on) => {
  const { logs, now, lines } = paneWorld(on, T(5))
  await start($, now)
  for (const surface of ['vscode', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
  expect(lines('delix-board: pane render ')).toEqual(['delix-board: pane render surface vscode placement dock'])
  await runBoard($)
  const ui = await $.ui.mount({ ...PANE, surface: 'desktop', props: { ...PANE.props, placement: 'inline' } })
  await ui.unmount()
  expect(lines('delix-board: pane render ')).toEqual(['delix-board: pane render surface vscode placement dock', 'delix-board: pane render surface desktop placement inline'])
  expect(clean(logs)).toBe(true)
})

test('T096-6 Pano, Bekleme, Kart, Ölçüm and the band draw on vscode, with Svg (I072)', async ($, on) => {
  const { now } = paneWorld(on, T(7))
  await start($, now)
  const ui = await $.ui.mount({ ...PANE, surface: 'vscode' })
  expect(await ui.find({ type: 'Button', key: 'card-T002' })).toBeDefined()
  expect(await ui.find({ type: 'Svg' })).toBeDefined()
  await ui.press({ key: 'tab-bekleme' })
  expect(await ui.find({ type: 'Text', text: 'Bekleyen koşu yok' })).toBeDefined()
  expect(await ui.find({ type: 'Svg' })).toBeDefined()
  await ui.press({ key: 'tab-olcum' })
  expect(await ui.find({ type: 'Text', text: '$5.39' })).toBeDefined()
  expect(await ui.find({ type: 'Svg' })).toBeDefined()
  await ui.press({ key: 'tab-pano' })
  await ui.press({ key: 'card-T002' })
  expect(await ui.find({ type: 'Text', text: /compose\.yaml/ })).toBeDefined()
  await ui.press({ key: 'tab-pano' })
  await ui.unmount()
  const band = await $.ui.mount({ ...BAND, surface: 'vscode' })
  expect((await band.find({ type: 'Text', text: /kapı bekliyor/ }))?.text).toMatch(/1 kapı bekliyor/)
  expect(await band.find({ type: 'Button', key: 'band-open' })).toBeDefined()
  await band.unmount()
})
```
3. **Implement.** Apply E1–E8, then run `claude plugin test plugins/delix-board` → **114 pass, 0 fail, 5 files**. If
   an existing test fails, stop with `NEEDS_CONTEXT`: change no other existing test and no helper. Under heavy load
   the timing test I1 in `gate.test.ts` can hit its 5 s timeout (seen once in the lead prototype at load average 20):
   rerun once and report both runs.
4. **Docs.** Apply D1–D5.
5. **Full suite.** Run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` once in the foreground, with
   `timeout` 600000 → exit 0.
6. **Evidence.** Write the Verification outputs to `.delix/evidence/verification.txt`, one block per command:
   `$ <command>`, its output, `[exit <code>]`.
7. **Commit and PR**, one call each:
   - `git add` with the 5 paths by name;
   - `git commit -m "T096: delix-board pane açılış tanısı, dürüst yanıt ve render yedeği (I072)"`;
   - `git push origin <branch>`, where `<branch>` comes from `git branch --show-current`;
   - write `.delix/pr-body.md` with `## How I tested` (Steps 1–5 with outputs) and `## Merge sonrası (kullanıcı)`: no
     tag, no version change;
   - `gh pr create --title "<commit subject>" --body-file .delix/pr-body.md`.

## Verification command → expected output
- `claude plugin test plugins/delix-board` → 114 pass, 0 fail, 5 files.
- `claude plugin validate plugins/delix-board` and `claude plugin validate .` → pass (list any warning the base also
  gives).
- `bash tests/board_tests.sh` → `ALL PASSED`; the repo suite (Step 5) → exit 0.
- `grep -cF` in register.tsx:
  - `'bu yüzeyde açılamadı'` → 0;
  - `'delix-board: pane open rejected:'` → 1;
  - `'delix-board: pane open isPlaced'` → 1;
  - `'delix-board: pane render '` → 2;
  - `'ui.close'` → 0.
- D1 is unchanged in register.tsx: `grep -c 'activate('` → 3, `grep -c 'findTop('` → 1, `grep -c 'clock.every'` → 3.
- `git diff --name-only origin/main...HEAD` → exactly the 5 Files; `git diff --numstat` of `share.test.ts` → 2 added, 1 removed.
- The added `.md` lines are at most 120 characters (python3 `len()`); added lines have no trailing space; the Cc/Cf
  count over the added lines is 0.

## Review Focus
- `openPane` never rejects. Each open writes exactly one line. The command answers on null; the `void` callers and the
  band press stay quiet.
- The lines hold only fixed prefixes, host fields and the cut error text, and are at most 300 characters. Watch for a
  render error message that carries data the render read; if needed, the alternative is to log only `error.name`.
- The fallback Text draws on every surface. `isRenderOwed` is reset in `register`.
- S9's new assertion is exact (sorted list of the two pane lines), not a filter: any other debug line still fails it.
- The docs claim no more than the code and the host types.

## Don'ts
- D1: do not make `/delix-board` start the board. No `activate`, `findTop` or `$.clock.every` in the command; no
  automatic reopen from a timer, a close or a render.
- No `ui.close` hook: an event name an older build does not know refuses the whole module (host types), and the
  test kit cannot raise it.
- Touch nothing outside Files. In particular, do not touch:
  - plugins/delix-board/.claude-plugin/** (the version stays 0.2.1), hooks/hooks.json, views.tsx, gfx.tsx, data.ts,
    wait.ts, gate.ts, share.ts, parse.ts, ci.ts, types/;
  - board.test.tsx, ci.test.ts, gate.test.ts, fixtures.ts, board_parity.ts, assets/; in share.test.ts nothing but
    E9;
  - the root README.md, README.tr.md, CHANGELOG.md, site/**, docs/delix/**, the root tests/**, scripts/**, skills/**.
- Do not change the existing debug lines. No new dependency. No tag, release or merge.

## Out of scope (each with the reason)
- **Board version and plugin.json:** a protected path, so Tier 3; a separate card.
- **CHANGELOG:** the version card writes the item that names the version (K564; T090 A25).
- **Site:** the board section names no surface (site/usage.html:206-213; the Turkish page is the same).
- **The root cause and an automatic reopen:** the real VS Code run after the merge comes first.

## Report contract
`.delix/report.md` (at most 1K tokens):
- the status token;
- the baseline, red and green outputs and Verification, with the evidence file;
- the `**PR:**` line and the branch;
- every hook denial and your assumptions.

Do not write STATE.json. Read only this card and the files it names.

## Review findings (filled by the lead)
- Round 1: …
