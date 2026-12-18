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
