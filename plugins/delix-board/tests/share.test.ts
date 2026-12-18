import type { On } from 'claude-code'
import { expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'

import type { Run, SharedRun } from '../types'
import { CUSTOM_LABEL, isSweepable, readShared, sharedEntry } from '../hooks/share'

// Spec H REQ-7 and REQ-5 class 3 (T076): each session shares its running Bash runs under `runs-1:<session id>` in the
// plugin store; the same project's other sessions list them in Bekleme and, outside card worktrees, in the band.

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

// ---- unit fixtures ----

const NOW = 1_900_000_000_000
const PROJECT = '/q/.git'
const CTX = { key: 'runs-1:a', project: PROJECT, where: 'T076' }
const CTXQ = { key: 'runs-1:l', project: PROJECT, where: 'q' }

/** A running background `run_all.sh` as `register.tsx` builds one, with counts and an expected duration. */
function RUN(over: Partial<Run>): Run {
  return {
    id: 'r1',
    kind: 'bash',
    label: 'run_all.sh',
    command: 'bash tests/run_all.sh',
    startedAt: NOW - 5000,
    endedAt: null,
    status: 'running',
    isBackground: true,
    taskId: 't1',
    agentId: null,
    outputPath: '/tmp/t1.output',
    outputSize: 0,
    lastGrowthAt: NOW - 5000,
    suites: 0,
    pass: 2,
    fail: 1,
    tail: ['ok'],
    expectedMs: 60_000,
    expectedSuites: null,
    expectedChecks: null,
    ...over,
  }
}

const srun = (label: string, startedAt: number, pass = 0, fail = 0, expectedMs: number | null = null): SharedRun => ({
  label,
  startedAt,
  pass,
  fail,
  expectedMs,
})

const entry = (where: unknown, at: number, runs: unknown[], project = PROJECT) => ({ v: 1, project, where, at, runs })

// ---- integration: the board in a project at /q ----

const Q = '/q'
const W76 = '/q/.claude/worktrees/t076'
const W75 = '/q/.claude/worktrees/t075'
const R76 = `${W76}/.delix/test-result.txt`
const PASS = '$ pytest -q\nok\n[exit 0]\n\n'
const STATE =
  '{"cards":{"T075":{"status":"in_progress","tier":2},"T076":{"status":"in_progress","tier":2},"T077":{"status":"open","tier":3}},"waves":[{"wave":43,"cards":["T075","T076","T077"]}]}'

const trees = (rows: [string, string, string][]) =>
  rows.map(([path, sha, branch]) => `worktree ${path}\nHEAD ${sha.repeat(40)}\nbranch refs/heads/${branch}\n`).join('\n')
const LIST_Q = trees([
  [Q, '1', 'main'],
  [W76, '2', 't076'],
  [W75, '3', 't075'],
])
const LIST_Z = trees([['/z', '4', 'main']])

type Disk = Map<string, { text: string; mtimeMs: number }>

/** A distinct, rising clock per test: the board's caches and `written` live as long as the module. */
const T = (i: number) => 1.9e12 + i * 1e8

/** STATE in the main checkout (T077 gives the band one pending lock), `.delix/card` in t076 and t075, no worktree delix.json. */
function baseDisk(): Disk {
  return new Map([
    [`${Q}/docs/delix/STATE.json`, { text: STATE, mtimeMs: 1 }],
    [`${W76}/.delix/card`, { text: 'docs/delix/tasks/T076-board-shared-runs.md\n', mtimeMs: 1 }],
    [`${W75}/.delix/card`, { text: 'docs/delix/tasks/T075-board-ci.md\n', mtimeMs: 1 }],
  ])
}

type WorldOptions = {
  top: string
  t0: number
  disk: Disk
  id: string
  /** The store at the start, in key order: JSON text per key. */
  store?: [string, string][]
  /** Keys whose `get` rejects. */
  rejectGet?: string[]
  repo?: 'q' | 'z'
}

/**
 * The engine for one session: git and files as `gate.test.ts`'s `gateWorld`, and the store as four hooks of the test's
 * own over a map of JSON texts, with a call log and a rejecting `get` (`mock.store` has neither).
 */
function shareWorld(on: On, o: WorldOptions) {
  const toasts: string[] = []
  const logs: string[] = []
  const ops: string[] = []
  const store = new Map<string, string>(o.store ?? [])
  const ids = { current: o.id }
  const now = mock.clock(on, { now: o.t0 })
  const isZ = o.repo === 'z'
  const disk = o.disk
  const missing = (path: string) => new Error(`ENOENT: ${path}`)
  const out = (stdout: string, exitCode = 0) => ({ value: { exitCode, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
  on('store.get', (_, e) => {
    ops.push('get ' + e.key)
    if (o.rejectGet?.includes(e.key)) throw new Error('store locked')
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
  on('session.id', () => ({ value: ids.current }))
  on('session.end', (_, e) => ({ sessionId: e.sessionId }))
  on('ui.log', (_, e) => {
    logs.push(e.text)
    return { value: undefined }
  })
  on('process.run', (_, e) => {
    if (e.argv.includes('--show-toplevel')) return out(`${o.top}\n`)
    if (e.argv.includes('--git-common-dir')) return out(isZ ? '/z/.git\n' : '/q/.git\n')
    if (e.argv.includes('-z')) return out((isZ ? LIST_Z : LIST_Q).replace(/\n/g, '\0'))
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
  return { toasts, logs, ops, store, now, ids }
}

/** The background answer of `gate.test.ts` I4 with this task id. */
const bg = (id: string) => ({
  result: { stdout: '', stderr: '', interrupted: false, backgroundTaskId: id },
  text: `Command running in background with ID: ${id}. Output is being written to: /tmp/${id}.output`,
})

let rows = 0

/** The `completed` task notification of `gate.test.ts` I4 for this task id. */
const done = ($: Engine, id: string) => {
  rows += 1
  return $.session.append({
    door: 'delivery',
    origin: { kind: 'task-notification' },
    uuid: `row-${id}-${rows}`,
    message: { type: 'user', content: [{ type: 'text', text: `<task-notification><task-id>${id}</task-id><status>completed</status></task-notification>` }] },
  })
}

const start = ($: Engine, cwd: string) => $.session.start({ cwd, surface: 'desktop', isInteractive: true })
const runAll = ($: Engine) => $.tool.call({ tool: 'Bash', command: 'bash tests/run_all.sh', run_in_background: true })

test('S1 yayın ve bitiş: a running Bash run is shared under the session key with the listed fields only; it goes when the run or the session ends (REQ-7)', async ($, on) => {
  expect(sharedEntry([RUN({}), RUN({ id: 'g', kind: 'agent', label: 'delixcrew:qa' }), RUN({ id: 'p', status: 'passed' })], CTX, NOW)).toEqual({
    v: 1,
    project: PROJECT,
    where: 'T076',
    at: NOW,
    runs: [{ label: 'run_all.sh', startedAt: NOW - 5000, pass: 2, fail: 1, expectedMs: 60_000 }],
  })
  expect(sharedEntry([], CTX, NOW)).toBeNull()
  const seven = [1, 2, 3, 4, 5, 6, 7].map(i => RUN({ id: `r${i}`, startedAt: NOW - 1000 * i }))
  expect(sharedEntry(seven, CTX, NOW)?.runs.map(r => r.startedAt)).toEqual([1, 2, 3, 4, 5].map(i => NOW - 1000 * i))

  const t0 = T(1)
  const { store, now, ids } = shareWorld(on, { top: W76, t0, disk: baseDisk(), id: 'a' })
  on('tool.call', () => bg('b1'))
  await start($, W76)
  await runAll($)
  const text = store.get('runs-1:a') ?? ''
  expect(JSON.parse(text)).toEqual({
    v: 1,
    project: '/q/.git',
    where: 'T076',
    at: t0,
    runs: [{ label: 'run_all.sh', startedAt: t0, pass: 0, fail: 0, expectedMs: null }],
  })
  expect(text.includes('tests/')).toBe(false)
  expect(text.includes('/tmp/')).toBe(false)
  await done($, 'b1')
  expect(store.has('runs-1:a')).toBe(false)

  await now.advance(1000)
  await runAll($)
  expect(store.has('runs-1:a')).toBe(true)
  await $.session.end({ reason: 'clear', sessionId: 'a', resume: { id: 'a' } })
  expect(store.has('runs-1:a')).toBe(false)
  ids.current = 'a2'
  await now.advance(6000)
  expect(store.has('runs-1:a2')).toBe(true)
  expect(store.has('runs-1:a')).toBe(false)
  await done($, 'b1')
  expect(store.has('runs-1:a2')).toBe(false)
})

test('S2 özel desen: an extraPatterns label is the command text, so it is shared as özel desen (REQ-7)', { options: { extraPatterns: 'deploy.*' } }, async ($, on) => {
  expect(sharedEntry([RUN({ label: 'deploy --token x' })], CTX, NOW)?.runs[0]?.label).toBe(CUSTOM_LABEL)
  expect(CUSTOM_LABEL).toBe('özel desen')

  const t0 = T(2)
  const { store } = shareWorld(on, { top: W76, t0, disk: baseDisk(), id: 'a' })
  on('tool.call', () => bg('b2'))
  await start($, W76)
  await $.tool.call({ tool: 'Bash', command: 'deploy --token x', run_in_background: true })
  const text = store.get('runs-1:a') ?? ''
  expect(JSON.parse(text).runs[0].label).toBe('özel desen')
  expect(text.includes('token')).toBe(false)
  expect(text.includes('deploy')).toBe(false)
  await done($, 'b2')
  expect(store.has('runs-1:a')).toBe(false)
})

test("S3 lead band'i: the main checkout shows another session's run in the band and in Bekleme, with no toast (REQ-7, REQ-5 class 3)", async ($, on) => {
  const t0 = T(3)
  const { toasts, now } = shareWorld(on, {
    top: Q,
    t0,
    disk: baseDisk(),
    id: 'l',
    store: [['runs-1:b', JSON.stringify(entry('T076', t0 - 5000, [srun('run_all.sh', t0 - 42_000, 3, 0, 600_000)]))]],
  })
  await start($, Q)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T076 · run_all.sh 0:42' })).toBeDefined()
    if (surface === 'terminal') expect(await band.find({ type: 'Raster' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /kapı bekliyor/ })).toBeUndefined()
    await band.unmount()
  }
  await now.advance(4000)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T076 · run_all.sh 0:46' })).toBeDefined()
    await band.unmount()
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'Diğer oturumlar' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'T076 · run_all.sh' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: '0:46' })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
  expect(toasts).toEqual([])
})

test('S4a gösterilmeyenler: a stale entry, another project and the own key are not shown (REQ-7)', async ($, on) => {
  const t0 = T(4)
  shareWorld(on, {
    top: Q,
    t0,
    disk: baseDisk(),
    id: 'l',
    store: [
      ['runs-1:old', JSON.stringify(entry('T076', t0 - 61_000, [srun('run_all.sh', t0 - 70_000)]))],
      ['runs-1:other', JSON.stringify(entry('T076', t0 - 1000, [srun('run_all.sh', t0 - 10_000)], '/other/.git'))],
      ['runs-1:l', JSON.stringify(entry('q', t0 - 1000, [srun('run_all.sh', t0 - 10_000)]))],
    ],
  })
  await start($, Q)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: /kapı bekliyor/ })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /run_all\.sh/ })).toBeUndefined()
    await band.unmount()
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'Diğer oturumlar' })).toBeUndefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }

  const valid = (at: number) => entry('T076', at, [srun('run_all.sh', NOW - 70_000)])
  expect(readShared('runs-1:b', valid(NOW - 59_999), CTXQ, NOW)).toEqual(valid(NOW - 59_999))
  expect(readShared('runs-1:b', valid(NOW), CTXQ, NOW)).toEqual(valid(NOW))
  expect(readShared('runs-1:b', valid(NOW - 60_000), CTXQ, NOW)).toBeNull()
  expect(readShared('runs-1:b', valid(NOW + 1), CTXQ, NOW)).toBeNull()
  expect(readShared('runs-1:b', { ...valid(NOW), project: '/other/.git' }, CTXQ, NOW)).toBeNull()
  expect(readShared('runs-1:l', valid(NOW), CTXQ, NOW)).toBeNull()
  expect(readShared('runs-1:b', { ...valid(NOW), v: 2 }, CTXQ, NOW)).toBeNull()
})

test("S4b gösterilmeyenler: a card worktree's band does not show another session's run; its Bekleme does (K522)", async ($, on) => {
  const t0 = T(5)
  shareWorld(on, {
    top: W75,
    t0,
    disk: baseDisk(),
    id: 't75',
    store: [['runs-1:b', JSON.stringify(entry('T076', t0 - 5000, [srun('run_all.sh', t0 - 42_000, 3, 0, 600_000)]))]],
  })
  await start($, W75)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: /kapı bekliyor/ })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /run_all\.sh/ })).toBeUndefined()
    await band.unmount()
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'Diğer oturumlar' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'T076 · run_all.sh' })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('S4c gösterilmeyenler: outside a delix project nothing is shared or read (REQ-7)', async ($, on) => {
  const t0 = T(6)
  const { ops, now } = shareWorld(on, {
    top: '/z',
    t0,
    disk: new Map(),
    id: 'z',
    repo: 'z',
    store: [['runs-1:b', JSON.stringify(entry('T076', t0 - 5000, [srun('run_all.sh', t0 - 42_000)], '/z/.git'))]],
  })
  on('tool.call', () => bg('b4'))
  await start($, '/z')
  await now.settle()
  ops.length = 0
  await runAll($)
  await now.advance(8000)
  expect(ops.filter(op => op === 'keys' || op.startsWith('set ') || op.startsWith('delete ') || op.startsWith('get runs-1:'))).toEqual([])
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'run_all.sh' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'Diğer oturumlar' })).toBeUndefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
  await done($, 'b4')
})

test('S5 heartbeat: while a run goes on its key is rewritten every 20 s, so a reader sees it under 25 s old (REQ-7)', { timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(7)
  const { ops, store, now } = shareWorld(on, { top: W76, t0, disk: baseDisk(), id: 'a' })
  on('tool.call', () => bg('b5'))
  await start($, W76)
  await runAll($)
  for (let i = 0; i < 45; i += 1) {
    await now.advance(2000)
    expect(now.now() - JSON.parse(store.get('runs-1:a') ?? 'null').at).toBeLessThan(25_000)
  }
  expect(ops.filter(op => op === 'set runs-1:a')).toHaveLength(5)
  await done($, 'b5')
  expect(store.has('runs-1:a')).toBe(false)
})

test('S6 alt ajan paylaşılmaz: a delixcrew subagent run is shown but never written to the store (K522)', async ($, on) => {
  expect(sharedEntry([RUN({ id: 'g', kind: 'agent', label: 'delixcrew:qa' }), RUN({ id: 'p', status: 'passed' })], CTX, NOW)).toBeNull()

  const t0 = T(8)
  const { ops, now } = shareWorld(on, { top: W76, t0, disk: baseDisk(), id: 'a' })
  on('tool.call', () => ({ result: { status: 'async_launched', agentId: 'ag1', description: 'review', prompt: 'p', outputFile: '/tmp/ag1.output' } }))
  on('agent.list', () => ({ value: [{ id: 'ag1', description: 'review', type: 'delixcrew:qa', status: 'running' }] }))
  await start($, W76)
  await $.tool.call({ tool: 'Agent', description: 'review', prompt: 'p', subagent_type: 'delixcrew:qa' })
  for (let i = 0; i < 5; i += 1) await now.advance(2000)
  const band = await $.ui.mount({ ...BAND, surface: 'desktop' })
  expect(await band.find({ type: 'Text', text: 'delixcrew:qa' })).toBeDefined()
  await band.unmount()
  expect(ops.filter(op => op.startsWith('set ') || op.startsWith('delete '))).toEqual([])
})

test('S7 temizlik: at start, runs-1 keys an hour old, a minute ahead or not an entry go; other keys stay (REQ-7)', async ($, on) => {
  const t0 = T(9)
  const { ops, store, now } = shareWorld(on, {
    top: Q,
    t0,
    disk: baseDisk(),
    id: 'l',
    store: [
      ['history-1', '{}'],
      ['runs-1:c', JSON.stringify(entry('T076', t0 - 3_601_000, [srun('run_all.sh', t0 - 3_700_000)]))],
      ['runs-1:d', JSON.stringify(entry('T076', t0 - 61_000, [srun('run_all.sh', t0 - 70_000)]))],
      ['runs-1:e', '[]'],
      ['runs-1:f', JSON.stringify(entry('T076', t0 + 120_000, [srun('run_all.sh', t0 - 10_000)]))],
    ],
  })
  await start($, Q)
  await now.settle()
  expect(ops.filter(op => op.startsWith('delete '))).toEqual(['delete runs-1:c', 'delete runs-1:e', 'delete runs-1:f'])
  expect([...store.keys()]).toEqual(['history-1', 'runs-1:d'])

  expect(isSweepable(null, NOW)).toBe(true)
  expect(isSweepable({ at: 'x' }, NOW)).toBe(true)
  expect(isSweepable({ at: NOW - 3_600_000 }, NOW)).toBe(true)
  expect(isSweepable({ at: NOW + 60_001 }, NOW)).toBe(true)
  expect(isSweepable({ at: NOW - 3_599_999 }, NOW)).toBe(false)
  expect(isSweepable({ at: NOW + 60_000 }, NOW)).toBe(false)
  expect(isSweepable({ v: 2, at: NOW }, NOW)).toBe(false)
})

test('S8 okuma ve silme sınırı: at most 64 deletes at start and 20 runs-1 gets per refresh (REQ-7)', { timeoutMs: 15_000 }, async ($, on) => {
  const t0 = T(10)
  const seeded: [string, string][] = []
  for (let i = 0; i < 100; i += 1) seeded.push([`runs-1:s${i}`, JSON.stringify(entry('T076', t0 - 7_200_000, [srun('run_all.sh', t0 - 7_300_000)]))])
  for (let i = 0; i < 30; i += 1) seeded.push([`runs-1:f${i}`, JSON.stringify(entry(`w${i}`, t0 - 1000, [srun('build.sh', t0 - 10_000)]))])
  const { ops, now } = shareWorld(on, { top: Q, t0, disk: baseDisk(), id: 'l', store: seeded })
  await start($, Q)
  await now.settle()
  expect(ops.filter(op => op.startsWith('delete '))).toEqual(Array.from({ length: 64 }, (_, i) => `delete runs-1:s${i}`))
  ops.length = 0
  await now.advance(4000)
  expect(ops.filter(op => op.startsWith('get runs-1:'))).toEqual(Array.from({ length: 20 }, (_, i) => `get runs-1:f${i + 10}`))
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'w10 · build.sh 0:14' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: '+9' })).toBeDefined()
    await band.unmount()
  }
})

/** The bad entry of S9: a `where` with an escape and 200 characters, two bad runs, then three good ones. */
const badX = (t: number) =>
  entry('\u001B[2J' + 'x'.repeat(200), t - 2000, [
    { label: 'run_all.sh', startedAt: 'abc', pass: 0, fail: 0, expectedMs: null },
    { label: 'rm -rf ~', startedAt: t - 5000, pass: 0, fail: 0, expectedMs: null },
    srun('run_all.sh', t - 30_000, 1),
    srun('build.sh', t - 20_000, 0, 0, 60_000),
    srun('özel desen', t - 10_000, 0, 2),
  ])

test('S9 kötü değer: untrusted entries are checked field by field; refresh does not fail (REQ-7)', async ($, on) => {
  const t0 = T(11)
  const { logs } = shareWorld(on, {
    top: Q,
    t0,
    disk: baseDisk(),
    id: 'l',
    store: [
      ['runs-1:x', JSON.stringify(badX(t0))],
      ['runs-1:w5', JSON.stringify(entry(5, t0 - 1000, [srun('run_all.sh', t0 - 5000)]))],
      ['runs-1:ro', JSON.stringify({ ...entry('T091', t0 - 1000, []), runs: {} })],
      ['runs-1:nu', 'null'],
      ['runs-1:pr', '{"__proto__":' + JSON.stringify(entry('T092', t0 - 1000, [srun('run_all.sh', t0 - 5000)])) + '}'],
    ],
  })
  await start($, Q)
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect((await ui.findAll({ type: 'Text', text: /^\? · / })).map(el => el.text)).toEqual(['? · run_all.sh', '? · build.sh', '? · özel desen'])
    expect(await ui.find({ type: 'Text', text: /T09[12]|rm -rf/ })).toBeUndefined()
    await ui.press({ key: 'tab-pano' })
    expect(await ui.find({ type: 'Button', key: 'card-T076' })).toBeDefined()
    await ui.unmount()
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: '? · run_all.sh 0:30' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: '+2' })).toBeDefined()
    await band.unmount()
  }
  // T096 (I072): the board's own pane lines carry host fields only; the bad entries add no line.
  expect([...logs].sort()).toEqual(['delix-board: pane open isPlaced true · panes ?', 'delix-board: pane render surface terminal placement dock'])

  const x = readShared('runs-1:x', JSON.parse(JSON.stringify(badX(NOW))), CTXQ, NOW)
  expect(x?.where).toBe('?')
  expect(x?.runs).toEqual([srun('run_all.sh', NOW - 30_000, 1), srun('build.sh', NOW - 20_000, 0, 0, 60_000), srun('özel desen', NOW - 10_000, 0, 2)])
  const trap = new Proxy(
    {},
    {
      get() {
        throw new Error('trap')
      },
    },
  )
  expect(readShared('runs-1:p', trap, CTXQ, NOW)).toBeNull()
  const named = (where: string) => readShared('runs-1:b', entry(where, NOW - 1000, [srun('build.sh', NOW - 5000)]), CTXQ, NOW)?.where
  expect(named('a'.repeat(40))).toBe('a'.repeat(40))
  expect(named('a'.repeat(41))).toBe('?')
  const extra = { ...entry('T076', NOW - 1000, [{ ...srun('build.sh', NOW - 5000), note: 'x' }]), note: 'y' }
  expect(readShared('runs-1:b', extra, CTXQ, NOW)).toEqual(entry('T076', NOW - 1000, [srun('build.sh', NOW - 5000)]))
})

test('S10 okunamayan geçmiş: when history-1 cannot be read, no run and no gate writes it (K529)', async ($, on) => {
  const t0 = T(12)
  const disk = baseDisk()
  disk.set(R76, { text: '', mtimeMs: t0 - 1000 })
  const { toasts, ops, now } = shareWorld(on, { top: W76, t0, disk, id: 'a', rejectGet: ['history-1'] })
  on('tool.call', () => ({ result: { stdout: 'ok\n', stderr: '', interrupted: false } }))
  await start($, W76)
  await $.tool.call({ tool: 'Bash', command: 'bash tests/run_all.sh' })
  expect(toasts.some(t => /run_all\.sh bitti/.test(t))).toBe(true)
  disk.set(R76, { text: PASS, mtimeMs: t0 + 3000 })
  await now.advance(4000)
  expect(toasts).toContain('delix · T076 yerel kapı geçti · 4 sn')
  expect(ops).not.toContain('set history-1')
  expect(ops.filter(op => op === 'get history-1').length).toBeGreaterThanOrEqual(2)
})

test('S11 REQ-5 order: a running local gate before another session run, that before pending gates; a stale entry leaves the band', async ($, on) => {
  const t0 = T(13)
  const disk = baseDisk()
  disk.set(R76, { text: '', mtimeMs: t0 - 3000 })
  const { now } = shareWorld(on, {
    top: Q,
    t0,
    disk,
    id: 'l',
    store: [['runs-1:b', JSON.stringify(entry('T076', t0 - 1000, [srun('build.sh', t0 - 50_000)]))]],
  })
  await start($, Q)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T076 · yerel kapı 0:03' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /build\.sh/ })).toBeUndefined()
    await band.unmount()
  }
  disk.set(R76, { text: PASS, mtimeMs: t0 + 1000 })
  await now.advance(4000)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T076 · build.sh 0:54' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /kapı bekliyor/ })).toBeUndefined()
    expect(await band.find({ type: 'Text', text: /yerel kapı/ })).toBeUndefined()
    await band.unmount()
  }
  await now.advance(60_000)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: /1 kapı bekliyor/ })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /build\.sh/ })).toBeUndefined()
    await band.unmount()
  }
})
