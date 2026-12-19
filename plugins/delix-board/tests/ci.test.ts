import type { On } from 'claude-code'
import { expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'

import type { Card, CiRow, CiSummary } from '../types'
import {
  CI_ENV,
  CI_LOG,
  CI_MAX_BYTES,
  CI_MAX_PER_ROUND,
  CI_RECHECK_MS,
  CI_ROUND_MS,
  CI_TIMEOUT_MS,
  checksArgv,
  ciDue,
  ciKind,
  ciNext,
  ciTargets,
  ciText,
  ciToast,
  parseChecks,
  prNumber,
  rejectClass,
  repoSlug,
} from '../hooks/ci'

// Spec H REQ-3, REQ-4 and the CI part of REQ-5 (T075).

const SURFACES = ['terminal', 'desktop'] as const

const PANE = {
  plugin: 'delix-board',
  component: 'Pane',
  requestId: 'delix-board',
  props: { title: 'delix', isFocused: false, bodyColumns: 80, placement: 'dock', scroll: { offset: 0, bodyRows: 200 }, view: {} },
} as const

const BAND = {
  plugin: 'delix-board',
  component: 'AbovePrompt',
  props: { hasSurvey: false, isWorking: false, maxRows: 6, bodyColumns: 80, scroll: { offset: 0, bodyRows: 6 }, view: {} },
} as const

// ---- fixtures ----

const NOW = 1_770_000_000_000

/** A distinct, rising clock per test, between board.test.tsx and gate.test.ts: the board's caches and `rt` live as long as the module. */
const T = (i: number) => 1.77e12 + i * 1e8

const P = '/p'
const W74 = '/p/.claude/worktrees/t074'
const W75 = '/p/.claude/worktrees/t075'
const R74 = `${W74}/.delix/test-result.txt`
const PASS = '$ pytest -q\nok\n[exit 0]\n\n'
const LIST = [
  [P, '1', 'main'],
  [W74, '2', 't074'],
  [W75, '3', 't075'],
]
  .map(([path, sha, branch]) => `worktree ${path}\nHEAD ${String(sha).repeat(40)}\nbranch refs/heads/${branch}\n`)
  .join('\n')

const ORIGIN = 'git@github.com:tahircengiz/delixcrew.git'
const SLUG = { owner: 'tahircengiz', name: 'delixcrew' }
const K263 = ['git', '--no-optional-locks', '-c', 'core.fsmonitor=false']
const ENV = { GH_PROMPT_DISABLED: '1', GH_NO_UPDATE_NOTIFIER: '1', NO_COLOR: '1', GH_DEBUG: '0' }
const ON = { options: { githubChecks: true } }

type Disk = Map<string, { text: string; mtimeMs: number }>
type StateCard = { status: string; tier?: number; pr?: string | number }

const stateOf = (cards: Record<string, StateCard>) => JSON.stringify({ cards, waves: [{ wave: 42, cards: Object.keys(cards) }] })

/** STATE in the main checkout (its mtime is the test's own, so the board's file cache reads it anew), `.delix/card` in both card worktrees. */
function diskOf(cards: Record<string, StateCard>, mtimeMs: number): Disk {
  return new Map([
    [`${P}/docs/delix/STATE.json`, { text: stateOf(cards), mtimeMs }],
    [`${W74}/.delix/card`, { text: 'docs/delix/tasks/T074-board-local-gate.md\n', mtimeMs: 1 }],
    [`${W75}/.delix/card`, { text: 'docs/delix/tasks/T075-board-ci.md\n', mtimeMs: 1 }],
  ])
}

/** The default STATE: T075 with a PR, T077 open at Tier 3 (one pending lock in the band). */
const DEFAULT: Record<string, StateCard> = { T075: { status: 'in_progress', tier: 2, pr: '#103' }, T077: { status: 'open', tier: 3 } }

function cardOf(id: string, over: Partial<Card>): Card {
  return {
    id,
    title: '',
    role: '',
    tier: 2,
    wave: 42,
    status: 'in_progress',
    isArchived: false,
    rounds: null,
    pr: null,
    statePr: null,
    isMerged: false,
    costUsd: null,
    durationMin: null,
    gateCount: 0,
    qa: null,
    security: null,
    approved: null,
    gates: [],
    files: [],
    reviewRounds: [],
    worktree: null,
    branch: null,
    report: null,
    test: null,
    agents: [],
    gate: null,
    ...over,
  }
}

const out = (stdout: string, exitCode = 0, stderr = '') => ({ value: { exitCode, stdout, stderr, isStdoutTruncated: false, isStderrTruncated: false } })
const checks = (list: unknown, exit = 0) => out(JSON.stringify(list), exit)

const sum = (pass: number, fail: number, pending: number, failed: string[] = []): CiSummary => ({ pass, fail, pending, failed })

type Answer = ReturnType<typeof out> | { deny: string }

type WorldOptions = {
  top: string
  t0: number
  disk: Disk
  /** origin's URL; null: not set (default ORIGIN). */
  origin?: string | null
  /** The answer to a gh call; may throw. */
  gh?: (argv: string[]) => Answer
}

/**
 * The engine for one session: git as `gate.test.ts`'s `gateWorld` plus origin's URL, gh answered by `o.gh`, the store as
 * `share.test.ts`'s four hooks with a call log, the debug log and toasts collected.
 */
function ciWorld(on: On, o: WorldOptions) {
  const runs: { argv: string[]; init: unknown }[] = []
  const toasts: string[] = []
  const logs: string[] = []
  const ops: string[] = []
  const store = new Map<string, string>()
  const origin = o.origin === undefined ? ORIGIN : o.origin
  const answer = o.gh ?? (() => checks([{ name: 'test', bucket: 'pass', workflow: 'ci' }]))
  const now = mock.clock(on, { now: o.t0 })
  const disk = o.disk
  const missing = (path: string) => new Error(`ENOENT: ${path}`)
  on('store.get', (_, e) => {
    ops.push('get ' + e.key)
    const text = store.get(e.key)
    return { value: text === undefined ? undefined : JSON.parse(text) }
  })
  on('store.set', (_, e) => {
    ops.push('set ' + e.key)
    store.set(e.key, JSON.stringify(e.value))
    return { value: undefined }
  })
  on('store.delete', (_, e) => {
    ops.push('delete ' + e.key)
    store.delete(e.key)
    return { value: undefined }
  })
  on('store.keys', () => {
    ops.push('keys')
    return { value: [...store.keys()] }
  })
  on('session.id', () => ({ value: 's1' }))
  on('ui.log', (_, e) => {
    logs.push(e.text)
    return { value: undefined }
  })
  on('process.run', (_, e) => {
    runs.push({ argv: [...e.argv], init: e.init })
    if (e.argv[0] === 'gh') return answer([...e.argv])
    if (e.argv.includes('remote.origin.url')) return origin === null ? out('', 1) : out(origin + '\n')
    if (e.argv.includes('--show-toplevel')) return out(`${o.top}\n`)
    if (e.argv.includes('--git-common-dir')) return out('/p/.git\n')
    if (e.argv.includes('-z')) return out(LIST.replace(/\n/g, '\0'))
    if (e.argv.includes('for-each-ref')) return out('')
    if (e.argv.includes('cat-file')) return out('', 128)
    if (e.argv.includes('status')) return out('')
    if (e.argv.includes('diff')) return out('', 0)
    if (e.argv.includes('log')) return out('\n')
    return out('', 1)
  })
  on('fs.exists', (_, e) => ({ value: disk.has(e.path) }))
  on('fs.stat', (_, e) => {
    const file = disk.get(e.path)
    if (file === undefined && [...disk.keys()].some(p => p.startsWith(e.path + '/'))) return { value: { kind: 'dir', size: 0, mtimeMs: 1, isLink: false } }
    if (file === undefined) throw missing(e.path)
    return { value: { kind: 'file', size: file.text.length, mtimeMs: file.mtimeMs, isLink: false } }
  })
  on('fs.read', (_, e) => {
    const file = disk.get(e.path)
    if (file === undefined) throw missing(e.path)
    return { value: file.text }
  })
  on('fs.list', (_, e) => {
    const prefix = e.path.replace(/\/$/, '') + '/'
    const children = new Map<string, boolean>()
    for (const p of disk.keys()) {
      if (!p.startsWith(prefix)) continue
      const [name, ...rest] = p.slice(prefix.length).split('/')
      if (name) children.set(name, (children.get(name) ?? false) || rest.length > 0)
    }
    if (children.size === 0) throw missing(e.path)
    return { value: [...children].map(([name, isDir]) => ({ name, kind: isDir ? 'dir' : 'file', size: 1, mtimeMs: 1, isLink: false })) }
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
  on('session.cwd', () => ({ value: o.top }))
  const gh = () => runs.filter(r => r.argv[0] === 'gh')
  const reads = () => runs.filter(r => r.argv.includes('remote.origin.url'))
  return { runs, gh, reads, toasts, logs, ops, now }
}

const start = async ($: Engine, top: string, now: { settle: () => Promise<unknown> }) => {
  await $.session.start({ cwd: top, surface: 'desktop', isInteractive: true })
  await now.settle()
}

/** Opens Bekleme on one surface, runs the checks, and goes back to Pano. */
async function bekleme($: Engine, surface: (typeof SURFACES)[number], check: (ui: Awaited<ReturnType<Engine['ui']['mount']>>) => Promise<void>) {
  const ui = await $.ui.mount({ ...PANE, surface })
  await ui.press({ key: 'tab-bekleme' })
  await check(ui)
  await ui.press({ key: 'tab-pano' })
  await ui.unmount()
}

/** Mounts the band on one surface and runs the checks. */
async function band($: Engine, surface: (typeof SURFACES)[number], check: (ui: Awaited<ReturnType<Engine['ui']['mount']>>) => Promise<void>) {
  const ui = await $.ui.mount({ ...BAND, surface })
  await check(ui)
  await ui.unmount()
}

// ---- unit: ci.ts ----

test('C1 repoSlug: the three github.com forms of origin, a trailing .git dropped; anything else is null (REQ-3, K507)', () => {
  for (const url of [ORIGIN, 'https://github.com/tahircengiz/delixcrew', 'ssh://git@github.com/tahircengiz/delixcrew.git']) {
    expect(repoSlug(url)).toEqual(SLUG)
  }
  expect(repoSlug('https://github.com/a_b/c.d-e')).toEqual({ owner: 'a_b', name: 'c.d-e' })
  const owner100 = 'a'.repeat(100)
  expect(repoSlug(`https://github.com/${owner100}/b`)).toEqual({ owner: owner100, name: 'b' })
  for (const url of [
    'https://gitlab.com/a/b',
    'http://github.com/a/b',
    'https://x@github.com/a/b',
    'https://github.com/a',
    'https://github.com/a/b/c',
    'https://github.com/a/b/',
    'https://github.com/-a/b',
    'https://github.com/a/.b',
    'https://github.com/a/.git',
    'https://github.com/a/b c',
    `https://github.com/${'a'.repeat(101)}/b`,
    '',
  ]) {
    expect(repoSlug(url)).toBeNull()
  }
})

test("C2 prNumber: #n, n or this repository's pull URL give the digits; anything else is null (REQ-3)", () => {
  for (const pr of ['#103', '103', 103, 'https://github.com/tahircengiz/delixcrew/pull/103']) {
    expect(prNumber(pr, SLUG)).toBe('103')
  }
  expect(prNumber('#1234567', SLUG)).toBe('1234567')
  for (const pr of [
    null,
    '#12; rm -rf ~',
    '-R evil/x',
    'https://github.com/other/repo/pull/5',
    '#12345678',
    'merge abc1234',
    '',
    '# 1',
    '1.5',
    1.5,
    -3,
    'https://github.com/tahircengiz/delixcrew/pull/103/files',
    'https://github.com/tahircengiz/delixcrew/pull/',
  ]) {
    expect(prNumber(pr, SLUG)).toBeNull()
  }
})

test('C3 constants: the one gh argv exactly, the environment, the limits (REQ-3, K499, K504)', () => {
  expect(checksArgv('103', SLUG)).toEqual(['gh', 'pr', 'checks', '103', '-R', 'github.com/tahircengiz/delixcrew', '--json', 'name,bucket,workflow'])
  expect(CI_ENV).toEqual(ENV)
  expect(CI_TIMEOUT_MS).toBe(10_000)
  expect(CI_ROUND_MS).toBe(60_000)
  expect(CI_MAX_PER_ROUND).toBe(10)
  expect(CI_RECHECK_MS).toBe(300_000)
  expect(CI_MAX_BYTES).toBe(1_048_576)
})

test('C4 parseChecks, ciKind, ciText: exits 0, 1 and 8; pass, pending, fail and cancel counted; names through cut (REQ-3, REQ-4)', () => {
  const five = JSON.stringify([
    { name: 'a', bucket: 'pass' },
    { name: 'b', bucket: 'pass' },
    { name: 'c', bucket: 'pending' },
    { name: 'd', bucket: 'skipping' },
    { name: 'e', bucket: 'weird' },
  ])
  const running = parseChecks(five, 8)
  expect(running).toEqual(sum(2, 0, 1))
  expect(ciText('T075', running)).toBe('T075 · CI 2/3 · 1 sürüyor')
  expect(ciKind(running)).toBe('running')

  const cancelled = parseChecks(JSON.stringify([{ name: 'x', bucket: 'cancel' }]), 0)
  expect(ciText('T075', cancelled)).toBe('T075 · CI kaldı: x')
  expect(ciKind(cancelled)).toBe('failed')

  for (const exit of [2, 4, 9, -1]) expect(parseChecks('[]', exit)).toBeNull()
  expect(parseChecks('not json', 0)).toBeNull()
  expect(parseChecks('{}', 0)).toBeNull()

  const empty = parseChecks('[]', 0)
  expect(empty).toEqual(sum(0, 0, 0))
  expect(ciText('T075', empty)).toBe('T075 · CI geçti (0/0)')

  expect(parseChecks(JSON.stringify([1, 'x', null, [], { bucket: 'pass' }]), 0)?.pass).toBe(1)

  expect(parseChecks(JSON.stringify([{ name: 5, bucket: 'fail' }]), 1)?.failed).toEqual(['?'])
  expect(parseChecks(JSON.stringify([{ name: '\u001B[2J\u202Etest', bucket: 'fail' }]), 1)?.failed).toEqual([' [2J test'])
  const long = parseChecks(JSON.stringify([{ name: 'a'.repeat(100), bucket: 'fail' }]), 1)?.failed[0] ?? ''
  expect(long).toHaveLength(40)
  expect(long.endsWith('…')).toBe(true)
  const seven = parseChecks(JSON.stringify(Array.from({ length: 7 }, (_, i) => ({ name: `f${i}`, bucket: 'fail' }))), 1)
  expect(seven?.fail).toBe(7)
  expect(seven?.failed).toHaveLength(5)

  expect(ciText('T075', null)).toBe('T075 · CI ?')
  expect(ciKind(null)).toBe('unknown')
  expect(ciText('T075', sum(3, 0, 0))).toBe('T075 · CI geçti (3/3)')
})

test('C5 ciDue: never asked, PR changed, pending, or 5 min old; oldest first, at most 10 (K504)', () => {
  const tg = (i: number) => ({ id: `T${String(100 + i)}`, pr: String(i) })
  const twelve = Array.from({ length: 12 }, (_, i) => tg(i))
  expect(ciDue(twelve, {}, NOW)).toEqual(twelve.slice(0, 10))

  const one = [tg(1)]
  const row = (at: number, checks: CiSummary | null, pr = '1'): Record<string, CiRow> => ({ T101: { pr, at, checks } })
  expect(ciDue(one, row(NOW - 299_999, sum(1, 0, 0)), NOW)).toEqual([])
  expect(ciDue(one, row(NOW - 300_000, sum(1, 0, 0)), NOW)).toEqual(one)
  expect(ciDue(one, row(NOW - 1000, sum(0, 0, 1)), NOW)).toEqual(one)
  expect(ciDue(one, row(NOW - 1000, null), NOW)).toEqual([])
  expect(ciDue(one, row(NOW - 300_000, null), NOW)).toEqual(one)
  expect(ciDue(one, row(NOW - 1000, sum(1, 0, 0), '2'), NOW)).toEqual(one)

  const A = { id: 'T201', pr: '1' }
  const B = { id: 'T202', pr: '2' }
  const C = { id: 'T203', pr: '3' }
  const rows: Record<string, CiRow> = { T201: { pr: '1', at: NOW - 400_000, checks: sum(1, 0, 0) }, T203: { pr: '3', at: NOW - 350_000, checks: sum(1, 0, 0) } }
  expect(ciDue([A, B, C], rows, NOW)).toEqual([B, A, C])
})

test('C6 ciToast: one toast when a result goes from pending to not (REQ-4)', () => {
  const pending = sum(0, 0, 1)
  expect(ciToast('T075', pending, sum(0, 1, 0, ['test']))).toBe('delix · T075 CI kaldı: test')
  expect(ciToast('T075', pending, sum(3, 0, 0))).toBe('delix · T075 CI geçti (3/3)')
  expect(ciToast('T075', undefined, sum(3, 0, 0))).toBeNull()
  expect(ciToast('T075', null, sum(3, 0, 0))).toBeNull()
  expect(ciToast('T075', sum(1, 0, 0), sum(3, 0, 0))).toBeNull()
  expect(ciToast('T075', pending, null)).toBeNull()
  expect(ciToast('T075', pending, sum(1, 0, 2))).toBeNull()
})

test('C7 rejectClass: enoent when gh is not found, else timeout; never throws', () => {
  expect(rejectClass(Object.assign(new Error('x'), { code: 'ENOENT' }))).toBe('enoent')
  expect(rejectClass(new Error('spawn gh ENOENT'))).toBe('enoent')
  expect(rejectClass(new Error('timed out'))).toBe('timeout')
  expect(rejectClass('s')).toBe('timeout')
  expect(rejectClass(undefined)).toBe('timeout')
  const hostile = new Proxy(
    {},
    {
      get() {
        throw new Error('boom')
      },
    },
  )
  expect(rejectClass(hostile)).toBe('timeout')
})

test('C8 ciTargets: open, not archived, not merged cards with a valid PR; STATE alone outside a card session; only selfCard inside one (K503)', () => {
  const cards = [
    cardOf('T075', { statePr: '#103', pr: '#103' }),
    cardOf('T076', { pr: '#104', statePr: null }),
    cardOf('T077', { status: 'accepted', pr: '#107', statePr: '#107' }),
    cardOf('T078', { status: 'rejected', pr: '#108', statePr: '#108' }),
    cardOf('T079', { status: 'in_review', isMerged: true, pr: '#109', statePr: '#109' }),
    cardOf('T080', { isArchived: true, pr: '#110', statePr: '#110' }),
    cardOf('X001', { pr: '#111', statePr: '#111' }),
    cardOf('T081', { status: 'fixing', pr: '106', statePr: '106' }),
  ]
  expect(ciTargets(cards, null, SLUG)).toEqual([
    { id: 'T075', pr: '103' },
    { id: 'T081', pr: '106' },
  ])
  expect(ciTargets(cards, 'T076', SLUG)).toEqual([{ id: 'T076', pr: '104' }])
  expect(ciTargets(cards, 'T077', SLUG)).toEqual([])
})

// ---- integration: the board in a project at /p ----

const C9_STATE: Record<string, StateCard> = {
  T075: { status: 'in_progress', tier: 2, pr: '#103' },
  T076: { status: 'in_review', tier: 2, pr: '104' },
  T077: { status: 'open', tier: 3, pr: '#105' },
}

/** REQ-3 varsayılan kapalı: no gh, no origin read, no GitHub CI section in ten minutes. */
async function offWorld($: Engine, on: On, t0: number) {
  const { runs, now } = ciWorld(on, { top: P, t0, disk: diskOf(C9_STATE, t0) })
  await start($, P, now)
  await now.advance(600_000)
  expect(runs.length).toBeGreaterThan(0)
  expect(runs.every(r => r.argv[0] === 'git')).toBe(true)
  expect(runs.some(r => r.argv.includes('remote.origin.url'))).toBe(false)
  await bekleme($, 'desktop', async ui => {
    expect(await ui.find({ type: 'Text', text: 'GitHub CI' })).toBeUndefined()
  })
}

test('C9 varsayılan kapalı (absent): without githubChecks no gh runs and origin is not read (REQ-3, K551)', { timeoutMs: 30_000 }, async ($, on) => {
  await offWorld($, on, T(1))
})

test('C9 varsayılan kapalı (false): githubChecks false runs no gh and does not read origin (REQ-3, K551)', { options: { githubChecks: false }, timeoutMs: 30_000 }, async ($, on) => {
  await offWorld($, on, T(2))
})

test("C10 tarihî PR'lar: 45 accepted cards with numeric PRs and no open card give no gh call (REQ-3, K503)",{ ...ON, timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(3)
  const cards: Record<string, StateCard> = {}
  for (let i = 1; i <= 45; i += 1) cards[`T${String(i).padStart(3, '0')}`] = { status: 'accepted', tier: 2, pr: i }
  const { gh, reads, now } = ciWorld(on, { top: P, t0, disk: diskOf(cards, t0) })
  await start($, P, now)
  await now.advance(130_000)
  expect(gh()).toEqual([])
  expect(reads().length).toBeGreaterThan(0)
})

test('C11 kötü PR alanı: a PR field outside the allowlist gives no gh call (REQ-3)', { ...ON, timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(4)
  const cards: Record<string, StateCard> = {
    T075: { status: 'in_progress', tier: 2, pr: '#12; rm -rf ~' },
    T076: { status: 'in_progress', tier: 2, pr: '-R evil/x' },
    T078: { status: 'in_progress', tier: 2, pr: 'https://github.com/other/repo/pull/5' },
    T079: { status: 'in_progress', tier: 2, pr: '#12345678' },
  }
  const { gh, reads, now } = ciWorld(on, { top: P, t0, disk: diskOf(cards, t0) })
  await start($, P, now)
  await now.advance(130_000)
  expect(gh()).toEqual([])
  expect(reads().length).toBeGreaterThan(0)
})

test('C12 kötü depo: an origin outside github.com gives no gh call and no GitHub CI section (REQ-3, K507)', { ...ON, timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(5)
  const { gh, reads, now } = ciWorld(on, { top: P, t0, disk: diskOf(DEFAULT, t0), origin: 'https://gitlab.com/a/b' })
  await start($, P, now)
  await now.advance(130_000)
  expect(gh()).toEqual([])
  expect(reads().length).toBeGreaterThan(0)
  await bekleme($, 'desktop', async ui => {
    expect(await ui.find({ type: 'Text', text: 'GitHub CI' })).toBeUndefined()
  })
})

test('C13 argv birebir: one origin read per look, the first round 60 s after start with the exact gh call (REQ-3, K499, K502)', { ...ON, timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(6)
  const { gh, reads, toasts, now } = ciWorld(on, { top: P, t0, disk: diskOf(DEFAULT, t0) })
  await start($, P, now)
  expect(reads()).toEqual([
    { argv: [...K263, 'config', '--no-includes', '--file', '/p/.git/config', '--get', 'remote.origin.url'], init: { cwd: '/p', timeoutMs: 5000 } },
  ])
  await now.advance(59_000)
  expect(gh()).toEqual([])
  await now.advance(1000)
  expect(gh()).toEqual([
    { argv: ['gh', 'pr', 'checks', '103', '-R', 'github.com/tahircengiz/delixcrew', '--json', 'name,bucket,workflow'], init: { cwd: '/', timeoutMs: 10000, env: ENV } },
  ])
  for (const surface of SURFACES) {
    await bekleme($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: 'GitHub CI' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: 'T075 · CI geçti (1/1)' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: "Bilgi amaçlı; merge kararı GitHub'da." })).toBeDefined()
    })
    await band($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: /kapı bekliyor/ })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: /CI/ })).toBeUndefined()
    })
  }
  expect(toasts).toEqual([])
})

test('C14 ayrıştırma ve terminal kaçışı: a running CI in the band, then a failed one with its name cleaned, one toast (REQ-3, REQ-4, REQ-5)', { ...ON, timeoutMs: 30_000 }, async ($, on) => {
  const t0 = T(7)
  let calls = 0
  const { gh, toasts, now } = ciWorld(on, {
    top: P,
    t0,
    disk: diskOf(DEFAULT, t0),
    gh: () => {
      calls += 1
      if (calls === 1) {
        return checks(
          [
            { name: 'a', bucket: 'pass' },
            { name: 'b', bucket: 'pass' },
            { name: 'c', bucket: 'pending' },
            { name: 'd', bucket: 'skipping' },
            { name: 'e', bucket: 'weird' },
          ],
          8,
        )
      }
      return checks(
        [
          { name: '\u001B[2J\u202Etest', bucket: 'fail' },
          { name: 'a', bucket: 'pass' },
          { name: 'b', bucket: 'pass' },
        ],
        1,
      )
    },
  })
  await start($, P, now)
  await now.advance(60_000)
  for (const surface of SURFACES) {
    await band($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: 'T075 · CI 2/3 · 1 sürüyor' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: /kapı bekliyor/ })).toBeUndefined()
    })
  }
  await now.advance(60_000)
  expect(gh()).toHaveLength(2)
  expect(toasts).toEqual(['delix · T075 CI kaldı:  [2J test'])
  for (const surface of SURFACES) {
    await band($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: 'T075 · CI kaldı:  [2J test' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: /[\u001B\u202E]/ })).toBeUndefined()
    })
    await bekleme($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: 'T075 · CI kaldı:  [2J test' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: /[\u001B\u202E]/ })).toBeUndefined()
    })
  }
  expect(toasts.some(t => /[\u001B\u202E]/.test(t))).toBe(false)
  await now.advance(240_000)
  expect(gh()).toHaveLength(2)
  await now.advance(60_000)
  expect(gh()).toHaveLength(3)
  expect(toasts).toHaveLength(1)
})

test('C15 kapı ve CI birlikte: a running local gate before a failed CI in the band; Bekleme lists both (REQ-5)', { ...ON, timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(8)
  const disk = diskOf(
    {
      T074: { status: 'in_progress', tier: 2 },
      T075: { status: 'in_progress', tier: 2, pr: '#103' },
      T076: { status: 'in_review', tier: 2, pr: '104' },
      T077: { status: 'open', tier: 3 },
    },
    t0,
  )
  disk.set(R74, { text: '', mtimeMs: t0 - 3000 })
  const { toasts, now } = ciWorld(on, {
    top: P,
    t0,
    disk,
    gh: argv => {
      if (argv[3] === '103') {
        return checks(
          [
            { name: 'test', bucket: 'fail' },
            { name: 'lint', bucket: 'pass' },
          ],
          1,
        )
      }
      return checks([{ name: 'build', bucket: 'pending' }], 8)
    },
  })
  await start($, P, now)
  await now.advance(60_000)
  for (const surface of SURFACES) {
    await band($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: 'T074 · yerel kapı 1:03' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: /CI/ })).toBeUndefined()
    })
    await bekleme($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: 'T074 · yerel kapı 1:03' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: 'GitHub CI' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: 'T075 · CI kaldı: test' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: 'T076 · CI 0/1 · 1 sürüyor' })).toBeDefined()
    })
  }
  disk.set(R74, { text: PASS, mtimeMs: t0 + 61_000 })
  await now.advance(4000)
  for (const surface of SURFACES) {
    await band($, surface, async ui => {
      expect(await ui.find({ type: 'Text', text: 'T075 · CI kaldı: test' })).toBeDefined()
      expect(await ui.find({ type: 'Text', text: '+1' })).toBeUndefined()
      expect(await ui.find({ type: 'Text', text: /yerel kapı/ })).toBeUndefined()
      expect(await ui.find({ type: 'Text', text: /kapı bekliyor/ })).toBeUndefined()
    })
  }
  expect(toasts).toEqual(['delix · T074 yerel kapı geçti · 1 dk 4 sn'])
})

test('C16 hatalar: gh missing, a timeout, another exit, bad or oversized output show CI ? and log only the class (REQ-3, REQ-4)', { ...ON, timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(9)
  const cards: Record<string, StateCard> = {}
  for (let i = 0; i < 5; i += 1) cards[`T07${5 + i}`] = { status: 'in_progress', tier: 2, pr: `#${201 + i}` }
  const { logs, ops, toasts, now } = ciWorld(on, {
    top: P,
    t0,
    disk: diskOf(cards, t0),
    gh: argv => {
      if (argv[3] === '201') return { deny: 'spawn gh ENOENT' }
      if (argv[3] === '202') throw new Error('timed out after 10000 ms')
      if (argv[3] === '203') return out('STDOUT-TEXT', 4, 'STDERR-TEXT')
      if (argv[3] === '204') return out('not json STDOUT-TEXT')
      return out('[' + ' '.repeat(1_048_575) + ']')
    },
  })
  await start($, P, now)
  await now.advance(60_000)
  await bekleme($, 'desktop', async ui => {
    for (const id of ['T075', 'T076', 'T077', 'T078', 'T079']) expect(await ui.find({ type: 'Text', text: `${id} · CI ?` })).toBeDefined()
  })
  expect(logs.filter(l => l.startsWith(CI_LOG))).toEqual(['enoent', 'timeout', 'exit 4', 'parse', 'parse'].map(c => CI_LOG + c))
  expect(logs.some(l => /STDOUT-TEXT|STDERR-TEXT|timed out|spawn/.test(l))).toBe(false)
  expect(ops.some(op => op.startsWith('set '))).toBe(false)
  expect(toasts).toEqual([])
})

const SPLIT: Record<string, StateCard> = { T075: { status: 'in_progress', tier: 2 }, T076: { status: 'in_progress', tier: 2, pr: '104' } }

/** C17 and C18: T075 has its PR only in its worktree's report; T076 has it in STATE. */
function splitDisk(t0: number): Disk {
  const disk = diskOf(SPLIT, t0)
  disk.set(`${W75}/.delix/report.md`, { text: '**PR:** #103\n', mtimeMs: t0 })
  return disk
}

test("C17 kart oturumu: a card worktree's session asks only about its own card, its PR from the report (REQ-3, K503)", ON, async ($, on) => {
  const t0 = T(10)
  const { gh, now } = ciWorld(on, { top: W75, t0, disk: splitDisk(t0) })
  await start($, W75, now)
  await now.advance(60_000)
  expect(gh()).toHaveLength(1)
  expect(gh()[0]?.argv[3]).toBe('103')
})

test('C18 lead oturumu: outside a card session the PR comes from STATE alone (REQ-3, K503)', ON, async ($, on) => {
  const t0 = T(11)
  const { gh, now } = ciWorld(on, { top: P, t0, disk: splitDisk(t0) })
  await start($, P, now)
  await now.advance(60_000)
  expect(gh()).toHaveLength(1)
  expect(gh()[0]?.argv[3]).toBe('104')
  await bekleme($, 'desktop', async ui => {
    expect(await ui.find({ type: 'Text', text: 'T076 · CI geçti (1/1)' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /T075 · CI/ })).toBeUndefined()
  })
})

test('C19 ritim ve bütçe: the look makes 5 + 3N calls; at most 10 PRs a round, a finished one again after 5 min (REQ-3, K504)', { ...ON, timeoutMs: 30_000 }, async ($, on) => {
  const t0 = T(12)
  const cards: Record<string, StateCard> = {}
  for (let i = 0; i < 12; i += 1) cards[`T0${80 + i}`] = { status: 'in_progress', tier: 2, pr: 301 + i }
  const { runs, gh, reads, now } = ciWorld(on, { top: P, t0, disk: diskOf(cards, t0) })
  await start($, P, now)
  runs.length = 0
  await now.advance(20_100)
  const git = runs.filter(r => r.argv[0] === 'git').length
  expect(git).toBeGreaterThan(0)
  expect(git).toBeLessThanOrEqual(5 + 3 * 3)
  expect(reads()).toHaveLength(1)
  expect(gh()).toEqual([])
  await now.advance(39_900)
  expect(gh().map(r => r.argv[3])).toEqual(Array.from({ length: 10 }, (_, i) => String(301 + i)))
  await now.advance(60_000)
  expect(gh()).toHaveLength(12)
  await now.advance(180_000)
  expect(gh()).toHaveLength(12)
  await now.advance(60_000)
  expect(gh()).toHaveLength(22)
  await now.advance(60_000)
  expect(gh()).toHaveLength(24)
})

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

test("C-K1 kart görünümünde CI: a card session's Kart shows its card's CI line, and none for a card outside its scope (Spec K REQ-3)", ON, async ($, on) => {
  const t0 = T(14)
  const { now } = ciWorld(on, { top: W75, t0, disk: splitDisk(t0) })
  await start($, W75, now)
  await now.advance(60_000)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: 'T075 · CI geçti (1/1)' })).toBeDefined()
  await ui.press({ key: 'card-next' })
  expect(await ui.find({ type: 'Text', text: 'T076' })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /· CI/ })).toBeUndefined()
  await ui.unmount()
})
