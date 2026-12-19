// Spec K (T104): the board opens by the session's scope (card, lead or side), the Kart view's CI line lives in
// ci.test.ts, and the Özet view. Its own world: board.test.tsx's world() with `session.cwd` answering the given top.
import type { On } from 'claude-code'
import { expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'

import type { Snapshot } from '../types'
import { defaultView } from '../hooks/views'
import { SCARD, SCOPE_COUNTS, SCOPE_FILES, SCOPE_TREES, SDET, SOTHER, SROOT, SSIDE } from './fixtures'

/** A distinct, rising clock per test, after pane.test.tsx: the board's caches and `rt` live as long as the module. */
const T = (i: number) => 1.87e12 + i * 1e8

const PANE = {
  plugin: 'delix-board',
  component: 'Pane',
  requestId: 'delix-board',
  props: { title: 'delix', isFocused: false, bodyColumns: 80, placement: 'dock', scroll: { offset: 0, bodyRows: 200 }, view: {} },
} as const

const ASKED = { command: 'delix-board', origin: { kind: 'composer' }, presentation: { isFullscreen: false, columns: 120 } } as const
const runBoard = ($: Engine, args = '') => $.command.run({ ...ASKED, args })

/** The engine beneath the plugin, as board.test.tsx's world(): the scope project on disk, git seen from `top`. */
function world(on: On, top: string, t0: number) {
  const files = SCOPE_FILES
  const toasts: string[] = []
  const now = mock.clock(on, { now: t0 })
  mock.store(on)
  const missing = (path: string) => new Error(`ENOENT: ${path}`)
  const out = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
  on('process.run', (_, e) => {
    if (e.argv.includes('rev-parse')) return out(`${top}\n${SROOT}/.git\n`)
    if (e.argv.includes('log')) return out('\n')
    if (e.argv.includes('status')) return out('')
    if (e.argv.includes('-z')) return out(SCOPE_TREES.replace(/\n/g, '\0'))
    return out(SCOPE_TREES)
  })
  on('fs.exists', (_, e) => ({ value: e.path in files }))
  on('fs.stat', (_, e) => {
    const text = files[e.path]
    if (text === undefined && Object.keys(files).some(p => p.startsWith(e.path + '/'))) return { value: { kind: 'dir', size: 0, mtimeMs: 1, isLink: false } }
    if (text === undefined) throw missing(e.path)
    return { value: { kind: 'file', size: text.length, mtimeMs: 1, isLink: false } }
  })
  on('fs.read', (_, e) => {
    const text = files[e.path]
    if (text === undefined) throw missing(e.path)
    return { value: text }
  })
  on('fs.list', (_, e) => {
    const prefix = e.path.replace(/\/$/, '') + '/'
    const names = Object.keys(files)
      .filter(p => p.startsWith(prefix) && !p.slice(prefix.length).includes('/'))
      .map(p => p.slice(prefix.length))
    if (names.length === 0) throw missing(e.path)
    return { value: names.map(name => ({ name, kind: 'file', size: 1, mtimeMs: 1, isLink: false })) }
  })
  on('command.register', () => ({ value: { command: 'delix-board' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('ui.status', () => ({ value: undefined }))
  on('ui.toast', (_, e) => {
    toasts.push(e.text)
    return { value: undefined }
  })
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('session.attach', (_, e) => ({ clientId: e.clientId }))
  on('session.surfaces', () => ({ value: [] }))
  on('session.cwd', () => ({ value: top }))
  return { toasts, now }
}

async function start($: Engine, top: string, now: { settle: () => Promise<unknown> }) {
  await $.session.start({ cwd: top, surface: 'desktop', isInteractive: true })
  await now.settle()
}

const COUNTS = `sürüyor ${SCOPE_COUNTS.in_progress} · incelemede ${SCOPE_COUNTS.in_review} · düzeltiliyor ${SCOPE_COUNTS.fixing} · kapı bekleyen ${SCOPE_COUNTS.gates}`

test('K-1 defaultView: null and lead open Pano, card opens Kart on its own card, side opens Özet (REQ-2)', () => {
  const snap = (scope: Snapshot['scope'], selfCard: string | null) => ({ scope, selfCard }) as Snapshot
  expect(defaultView(null)).toEqual({ view: 'pano', selected: null })
  expect(defaultView(snap('lead', null))).toEqual({ view: 'pano', selected: null })
  expect(defaultView(snap('card', 'T104'))).toEqual({ view: 'kart', selected: 'T104' })
  expect(defaultView(snap('side', null))).toEqual({ view: 'ozet', selected: null })
})

test('K-2 kart oturumu: a card worktree opens Kart on its card; Pano is one press and a refresh keeps it (REQ-1, REQ-2, K752)', async ($, on) => {
  const { now } = world(on, SCARD, T(2))
  await start($, SCARD, now)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: 'T104' })).toBeDefined()
  expect(await ui.find({ type: 'Button', key: 'card-T105' })).toBeUndefined()
  await ui.press({ key: 'tab-pano' })
  expect(await ui.find({ type: 'Button', key: 'card-T105' })).toBeDefined()
  await now.advance(4_100)
  expect(await ui.find({ type: 'Button', key: 'card-T105' })).toBeDefined()
  await ui.unmount()
})

test('K-3 ana checkout: the main checkout opens the full Pano (REQ-1, REQ-2)', async ($, on) => {
  const { now } = world(on, SROOT, T(3))
  await start($, SROOT, now)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Button', key: 'card-T104' })).toBeDefined()
  await ui.unmount()
})

test('K-4 yan oturum: a side worktree opens Özet with its last verify record, the counts and the lead line (REQ-4)', async ($, on) => {
  const { now } = world(on, SSIDE, T(4))
  await start($, SSIDE, now)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  const record = await ui.find({ type: 'Text', text: /ACCEPT/ })
  expect(record?.text).toMatch(/2026-12-10/)
  expect(record?.text).toContain('docs/delix/verifications/2026-12-10-github-pages.md')
  expect(await ui.find({ type: 'Text', text: COUNTS })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: 'Lead: /s · main' })).toBeDefined()
  for (const key of ['tab-pano', 'tab-kart', 'tab-olcum']) expect(await ui.find({ type: 'Button', key })).toBeDefined()
  await ui.unmount()
})

test('K-5 kayıtsız dal: a branch with no verify record says so (REQ-4)', async ($, on) => {
  const { now } = world(on, SOTHER, T(5))
  await start($, SOTHER, now)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: 'Bu dal için verify kaydı yok: claude/x' })).toBeDefined()
  await ui.unmount()
})

test('K-6 dal yok: a detached checkout says so (REQ-4)', async ($, on) => {
  const { now } = world(on, SDET, T(6))
  await start($, SDET, now)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: 'Dal yok (detached)' })).toBeDefined()
  await ui.unmount()
})

test('K-7 argümansız komut: /delix-board goes back to the scope view and names it; a card argument keeps the view (REQ-2, K758)', async ($, on) => {
  const { now } = world(on, SSIDE, T(7))
  await start($, SSIDE, now)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'tab-pano' })
  expect(await ui.find({ type: 'Text', text: COUNTS })).toBeUndefined()
  expect((await runBoard($)).text).toBe('delix panosu açıldı (Özet).')
  expect(await ui.find({ type: 'Text', text: COUNTS })).toBeDefined()
  expect((await runBoard($, 'T105')).text).toBe('delix panosu açıldı (Özet).')
  expect(await ui.find({ type: 'Text', text: COUNTS })).toBeDefined()
  await ui.unmount()
})
