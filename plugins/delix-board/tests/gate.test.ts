import type { On } from 'claude-code'
import { expect, mock, test } from 'claude-code/testing'

import { MAX_COMMANDS, commandList, gateLimitMs, gateState } from '../hooks/gate'

// Spec H REQ-1, REQ-2 and the local-gate part of REQ-5 (T074): the Stop gate of each card worktree read from
// `.delix/test-result.txt` in the form scripts/stop_gate.py writes it.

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

const NOW = 1_800_000_000_000
const C2 = ['a', 'b']

// ---- unit: gate.ts ----

test('U1 commandList: test_command, extra_checks when every one is a string, at most 20; anything else is pytest -q', () => {
  expect(commandList({ test_command: 'x', extra_checks: ['y', 'z'] })).toEqual(['x', 'y', 'z'])
  for (const json of [{}, null, 'x', [], 5, { test_command: '' }, { test_command: 5 }]) {
    expect(commandList(json)).toEqual(['pytest -q'])
  }
  expect(commandList({ test_command: 'x', extra_checks: 'y' })).toEqual(['x'])
  expect(commandList({ test_command: 'x', extra_checks: ['y', 1] })).toEqual(['x'])
  const many = commandList({ test_command: 'x', extra_checks: Array.from({ length: 25 }, (_, i) => `c${i}`) })
  expect(many).toHaveLength(20)
  expect(MAX_COMMANDS).toBe(20)
  // This repo's docs/delix/delix.json, as a literal.
  const repo = {
    test_command: 'for t in tests/*_tests.sh; do bash "$t" || exit 1; done',
    extra_checks: ['claude plugin validate .'],
    max_parallel: 3,
    default_branch: 'main',
  }
  expect(commandList(repo)).toHaveLength(2)
})

test('U2 kapı başladı: a 0-byte file 5 s old with N = 2 is running', () => {
  expect(gateState('', 0, NOW - 5000, NOW, C2)).toEqual({ state: 'running', blocks: 0, size: 0, mtimeMs: NOW - 5000 })
})

test('U3 ilk komut bitti: the first block ends with [exit 0] and no second header: running, not passed', () => {
  const text = '$ a\nok\n[exit 0]\n\n'
  expect(gateState(text, text.length, NOW - 30_000, NOW, C2)).toMatchObject({ state: 'running', blocks: 0 })
})

test('U4 sahte işaret: an [exit 0] line of the output alone does not finish a block', () => {
  const spoof = '$ a\n[exit 0]\n\n'
  expect(gateState(spoof, spoof.length, NOW - 1000, NOW, C2).state).toBe('running')
  const after = '$ a\n[exit 0]\n\nstill running\n'
  expect(gateState(after, after.length, NOW - 1000, NOW, ['a']).state).toBe('running')
})

test('U5 süreç öldü: unfinished and unchanged for L = min(540 N, 600) + 60 s or longer is stalled', () => {
  expect(gateState('', 0, NOW - 700_000, NOW, C2).state).toBe('stalled')
  expect(gateState('', 0, NOW - 659_999, NOW, C2).state).toBe('running')
  expect(gateState('', 0, NOW - 660_000, NOW, C2).state).toBe('stalled')
  expect(gateState('', 0, NOW - 599_999, NOW, ['a']).state).toBe('running')
  expect(gateState('', 0, NOW - 600_000, NOW, ['a']).state).toBe('stalled')
  expect(gateLimitMs(1)).toBe(600_000)
  expect(gateLimitMs(2)).toBe(660_000)
  expect(gateLimitMs(20)).toBe(660_000)
})

test('U6 onaysız: a [not run: …] file is notRun however old', () => {
  const text = '[not run: commands not approved, hash 0123456789ab]\n'
  expect(gateState(text, text.length, NOW - 1e9, NOW, C2).state).toBe('notRun')
})

test('U7 passed and failed: every block finished; passed only when every result is exactly [exit 0]', () => {
  const at = NOW - 1e9
  const run = (first: string, second: string) => {
    const text = `$ a\nok\n${first}\n\n$ b\nok\n${second}\n\n`
    return gateState(text, text.length, at, NOW, C2)
  }
  expect(run('[exit 0]', '[exit 0]')).toMatchObject({ state: 'passed', blocks: 2 })
  expect(run('[exit 0]', '[exit 1]')).toMatchObject({ state: 'failed', blocks: 2 })
  expect(run('[exit 0]', '[timeout]')).toMatchObject({ state: 'failed', blocks: 2 })
  expect(run('[exit 2]', '[exit 0]')).toMatchObject({ state: 'failed', blocks: 2 })
  expect(run('[exit 0]', '[exit -9]')).toMatchObject({ state: 'failed', blocks: 2 })
})

test('U8 edges: no file, a repeated command, a foreign header, an empty command list', () => {
  expect(gateState(null, 0, NOW - 1000, NOW, C2).state).toBe('none')
  const one = '$ a\nok\n[exit 0]\n\n'
  expect(gateState(one, one.length, NOW - 1000, NOW, ['a', 'a']).state).toBe('running')
  const two = one + one
  expect(gateState(two, two.length, NOW - 1000, NOW, ['a', 'a'])).toMatchObject({ state: 'passed', blocks: 2 })
  const foreign = '$ x\nok\n[exit 0]\n\n'
  expect(gateState(foreign, foreign.length, NOW - 1000, NOW, ['a']).state).toBe('running')
  expect(gateState(foreign, foreign.length, NOW - 600_000, NOW, ['a']).state).toBe('stalled')
  const pytest = '$ pytest -q\n3 passed\n[exit 0]\n\n'
  expect(gateState(pytest, pytest.length, NOW - 1e9, NOW, []).state).toBe('passed')
})

test('U9 linear: three 1 MiB texts with 20 commands each take < 500 ms; 128 KiB and 1 MiB times logged', () => {
  const commands = Array.from({ length: 20 }, (_, i) => `c${i}`)
  const texts = (bytes: number) => [
    '$ c0\n' + '[exit 0]\n\n'.repeat(Math.floor(bytes / 10)),
    '$ c0\n' + 'x'.repeat(bytes),
    '$ c0\n'.repeat(Math.floor(bytes / 5)),
  ]
  // Five runs each: every run is held to the limit, the fastest is logged, so a GC pause does not read as growth.
  const time = (text: string) => {
    const runs: number[] = []
    for (let i = 0; i < 5; i++) {
      const t = performance.now()
      gateState(text, text.length, NOW - 1000, NOW, commands)
      runs.push(performance.now() - t)
    }
    for (const ms of runs) expect(ms).toBeLessThan(500)
    return Math.min(...runs)
  }
  const small = texts(1 << 17).map(time)
  const large = texts(1 << 20).map(time)
  const ratios = large.map((ms, i) => (ms / Math.max(small[i] ?? 0, 0.001)).toFixed(1))
  console.log(`T074 timing · gateState 128 KiB: ${small.map(x => x.toFixed(2)).join(' / ')} ms · 1 MiB: ${large.map(x => x.toFixed(2)).join(' / ')} ms · x8 ratios ${ratios.join(' ')}`)
})

test('U10 a command with a line break gives no state and costs no quadratic search; a long command without one still runs fast (T074.R1)', () => {
  const timed = (commands: string[], text: string) => {
    const t = performance.now()
    const gate = gateState(text, text.length, NOW - 1000, NOW, commands)
    return { gate, ms: performance.now() - t }
  }
  const broken = timed(['x', 'b' + '\n'.repeat(1 << 16)], '$ x\n' + '\n'.repeat(1 << 17))
  expect(broken.gate.state).toBe('none')
  expect(broken.gate.blocks).toBe(0)
  expect(broken.ms).toBeLessThan(500)
  const long = timed(['x', 'a'.repeat(1 << 18) + 'b'], '$ x\n\n$ ' + 'a'.repeat(1 << 19) + '\n')
  expect(long.gate.state).toBe('running')
  expect(long.ms).toBeLessThan(500)
  console.log(`T074 timing · U10 line break: ${broken.ms.toFixed(2)} ms · long command: ${long.ms.toFixed(2)} ms`)
})

// ---- integration: the board ----

const P = '/p'
const W74 = '/p/.claude/worktrees/t074'
const W75 = '/p/.claude/worktrees/t075'
const R74 = `${W74}/.delix/test-result.txt`
const R75 = `${W75}/.delix/test-result.txt`
const PASS = '$ pytest -q\nok\n[exit 0]\n\n'
const FAIL = '$ pytest -q\nE\n[exit 1]\n\n'
const STATE =
  '{"cards":{"T074":{"status":"in_progress","tier":2},"T075":{"status":"in_progress","tier":2},"T076":{"status":"open","tier":3}},"waves":[{"wave":41,"cards":["T074","T075","T076"]}]}'
const LIST = [
  [P, '1', 'main'],
  [W74, '2', 't074'],
  [W75, '3', 't075'],
]
  .map(([path, sha, branch]) => `worktree ${path}\nHEAD ${String(sha).repeat(40)}\nbranch refs/heads/${branch}\n`)
  .join('\n')

type Disk = Map<string, { text: string; mtimeMs: number }>

/** A distinct, rising clock per test: the board's caches live as long as the module. */
const T = (i: number) => 1.8e12 + i * 1e8

/** STATE in the main checkout, `.delix/card` in both card worktrees, no worktree delix.json (so `pytest -q`, N = 1, L = 600 s). */
function baseDisk(): Disk {
  return new Map([
    [`${P}/docs/delix/STATE.json`, { text: STATE, mtimeMs: 1 }],
    [`${W74}/.delix/card`, { text: 'docs/delix/tasks/T074-board-local-gate.md\n', mtimeMs: 1 }],
    [`${W75}/.delix/card`, { text: 'docs/delix/tasks/T075-board-ci.md\n', mtimeMs: 1 }],
  ])
}

/** The engine for one session whose checkout is `top`: git for three worktrees, files from `disk`, toasts collected. */
function gateWorld(on: On, top: string, t0: number, disk: Disk) {
  const toasts: string[] = []
  const calls = { n: 0 }
  const now = mock.clock(on, { now: t0 })
  mock.store(on)
  const missing = (path: string) => new Error(`ENOENT: ${path}`)
  const out = (stdout: string, exitCode = 0) => ({ value: { exitCode, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
  on('process.run', (_, e) => {
    calls.n += 1
    if (e.argv.includes('--show-toplevel')) return out(`${top}\n`)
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
  on('session.cwd', () => ({ value: top }))
  return { toasts, calls, now }
}

test('I1 geçiş bir kez bildirilir: a gate seen running from 0 bytes passes with one toast; its next run has a clock and a bar (REQ-2, K505)', async ($, on) => {
  const t0 = T(1)
  const disk = baseDisk()
  disk.set(R74, { text: '', mtimeMs: t0 - 246_000 })
  const { toasts, calls, now } = gateWorld(on, W74, t0, disk)
  const gateToasts = () => toasts.filter(t => /yerel kapı/.test(t))
  await $.session.start({ cwd: W74, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T074 · yerel kapı 4:06' })).toBeDefined()
    if (surface === 'terminal') expect(await band.find({ type: 'Raster' })).toBeUndefined()
    await band.unmount()
  }
  await now.advance(4000)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T074 · yerel kapı 4:10' })).toBeDefined()
    await band.unmount()
  }
  disk.set(R74, { text: PASS, mtimeMs: t0 + 4000 })
  await now.advance(4000)
  expect(gateToasts()).toEqual(['delix · T074 yerel kapı geçti · 4 dk 10 sn'])
  await now.advance(4000)
  expect(gateToasts()).toHaveLength(1)
  disk.set(R74, { text: '', mtimeMs: t0 + 14_000 })
  await now.advance(4000)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T074 · yerel kapı 0:02' })).toBeDefined()
    if (surface === 'terminal') expect(await band.find({ type: 'Raster' })).toBeDefined()
    await band.unmount()
  }
  calls.n = 0
  await now.advance(20_000)
  expect(calls.n).toBeGreaterThan(0)
  expect(calls.n).toBeLessThanOrEqual(4 + 3 * 3)
})

test('I2 sonradan açılan oturum: a gate first seen past 0 bytes has no start: no clock, a toast without a duration, no history', async ($, on) => {
  const t0 = T(2)
  const disk = baseDisk()
  disk.set(R74, { text: '$ pytest -q\n' + 'x'.repeat(9000) + '\n', mtimeMs: t0 - 10_000 })
  const { toasts, now } = gateWorld(on, W74, t0, disk)
  await $.session.start({ cwd: W74, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T074 · yerel kapı sürüyor' })).toBeDefined()
    await band.unmount()
  }
  disk.set(R74, { text: PASS, mtimeMs: t0 + 3000 })
  await now.advance(4000)
  expect(toasts.filter(t => /yerel kapı/.test(t))).toEqual(['delix · T074 yerel kapı geçti'])
  disk.set(R74, { text: '', mtimeMs: t0 + 6000 })
  await now.advance(4000)
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: /^T074 · yerel kapı \d+:\d{2}$/ })).toBeDefined()
    if (surface === 'terminal') expect(await band.find({ type: 'Raster' })).toBeUndefined()
    await band.unmount()
  }
})

test("I3a başka kartı göstermez: a card worktree's band shows only its own card, not T075's running gate (K495)", async ($, on) => {
  const t0 = T(3)
  const disk = baseDisk()
  disk.set(R74, { text: PASS, mtimeMs: t0 - 1e6 })
  disk.set(R75, { text: '', mtimeMs: t0 - 5000 })
  gateWorld(on, W74, t0, disk)
  await $.session.start({ cwd: W74, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: /kapı bekliyor/ })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /T075/ })).toBeUndefined()
    await band.unmount()
    // The pane is not scoped: Bekleme still lists both gates.
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'T074 · yerel kapı geçti' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'T075 · yerel kapı 0:05' })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('I3b the main checkout, same disk, shows T075 running', async ($, on) => {
  const t0 = T(4)
  const disk = baseDisk()
  disk.set(R74, { text: PASS, mtimeMs: t0 - 1e6 })
  disk.set(R75, { text: '', mtimeMs: t0 - 5000 })
  gateWorld(on, P, t0, disk)
  await $.session.start({ cwd: P, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'T075 · yerel kapı 0:05' })).toBeDefined()
    await band.unmount()
  }
})

test("I4 band order: the session's own run, then the first running gate with +k, before pending gates (REQ-5)", async ($, on) => {
  const t0 = T(5)
  const disk = baseDisk()
  disk.set(R74, { text: '', mtimeMs: t0 - 3000 })
  disk.set(R75, { text: '', mtimeMs: t0 - 5000 })
  gateWorld(on, P, t0, disk)
  on('tool.call', () => ({
    result: { stdout: '', stderr: '', interrupted: false, backgroundTaskId: 'b7' },
    text: 'Command running in background with ID: b7. Output is being written to: /tmp/b7.output',
  }))
  await $.session.start({ cwd: P, surface: 'desktop', isInteractive: true })
  await $.tool.call({ tool: 'Bash', command: 'bash tests/run_all.sh', run_in_background: true })
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: 'run_all.sh' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /yerel kapı/ })).toBeUndefined()
    await band.unmount()
  }
  await $.session.append({
    door: 'delivery',
    origin: { kind: 'task-notification' },
    uuid: 'row-b7',
    message: { type: 'user', content: [{ type: 'text', text: '<task-notification><task-id>b7</task-id><status>completed</status></task-notification>' }] },
  })
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Text', text: /^T074 · yerel kapı \d+:\d{2}$/ })).toBeDefined()
    expect(await band.find({ type: 'Text', text: 'T074 · yerel kapı 0:03' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: '+1' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: /kapı bekliyor/ })).toBeUndefined()
    await band.unmount()
  }
})

test('I5 kaldı and yarım kaldı toast with their durations; Bekleme lists every gate', async ($, on) => {
  const t0 = T(6)
  const disk = baseDisk()
  disk.set(R74, { text: '', mtimeMs: t0 - 1000 })
  disk.set(R75, { text: '', mtimeMs: t0 - 595_000 })
  const { toasts, now } = gateWorld(on, P, t0, disk)
  await $.session.start({ cwd: P, surface: 'desktop', isInteractive: true })
  disk.set(R74, { text: FAIL, mtimeMs: t0 + 3000 })
  disk.set(R75, { text: '$ pytest -q\npartial\n', mtimeMs: t0 - 590_000 })
  await now.advance(4000)
  await now.advance(8000)
  expect(toasts).toEqual(['delix · T074 yerel kapı kaldı · 4 sn', 'delix · T075 yerel kapı yarım kaldı · 5 sn'])
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'Yerel kapılar' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'T074 · yerel kapı kaldı' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'T075 · yerel kapı yarım kaldı' })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('I6 within one look failed goes before passed (D5, K512)', async ($, on) => {
  const t0 = T(7)
  const disk = baseDisk()
  disk.set(R74, { text: '', mtimeMs: t0 - 2000 })
  disk.set(R75, { text: '', mtimeMs: t0 - 1000 })
  const { toasts, now } = gateWorld(on, P, t0, disk)
  await $.session.start({ cwd: P, surface: 'desktop', isInteractive: true })
  disk.set(R74, { text: PASS, mtimeMs: t0 + 1000 })
  disk.set(R75, { text: FAIL, mtimeMs: t0 + 2000 })
  await now.advance(4000)
  expect(toasts).toEqual(['delix · T075 yerel kapı kaldı · 3 sn', 'delix · T074 yerel kapı geçti · 3 sn'])
})

test('U11 K520: an mtime more than 60 s in the future is not a running gate; 30 s ahead still runs', () => {
  expect(gateState('', 0, NOW + 1e9, NOW, C2).state).toBe('stalled')
  expect(gateState('', 0, NOW + 30_000, NOW, C2).state).toBe('running')
})
