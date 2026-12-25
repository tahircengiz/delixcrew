import type { On } from 'claude-code'
import { expect, mock, test } from 'claude-code/testing'

import { cut, minutes, parseCard, parseMetrics, parseState, runProgress } from '../hooks/parse'
import { FILES, IMPL, LAYOUT, LAYOUT_COMMITS, LAYOUT_TREES, MAIN, MAIN_TREE, ORCH, ROOT, RUN_ALL, TEMPLATE_STATE, TIE, WORKTREES } from './fixtures'
import { derive, type Raw } from '../hooks/parse'
import { PARITY } from './board_parity'
import { plain } from '../hooks/parse'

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

/** Git as a worktree sees it: STATE's last commit time (s) and uncommitted STATE changes per worktree, file mtimes. */
type Repo = { top: string; common: string; trees: string; commits?: Record<string, number>; dirty?: string[]; mtimes?: Record<string, number> }

/** The engine beneath the plugin: a project on disk, git, commands, panes, toasts. `git` may change mid-test. */
function world(on: On, files: Record<string, string>, git: Repo = { top: ROOT, common: '.git', trees: WORKTREES }) {
  const toasts: string[] = []
  const now = mock.clock(on, { now: 1_000_000 })
  mock.store(on)
  const missing = (path: string) => new Error(`ENOENT: ${path}`)
  const out = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
  on('process.run', (_, e) => {
    if (e.argv.includes('rev-parse')) return out(`${git.top}\n${git.common}\n`)
    const cwd = e.init?.cwd ?? ''
    if (e.argv.includes('log')) return out(`${git.commits?.[cwd] ?? ''}\n`)
    if (e.argv.includes('status')) return out(git.dirty?.includes(cwd) ? ' M docs/delix/STATE.json\n' : '')
    if (e.argv.includes('-z')) return out(git.trees.replace(/\n/g, '\0'))
    return out(git.trees)
  })
  on('fs.exists', (_, e) => ({ value: e.path in files }))
  on('fs.stat', (_, e) => {
    const text = files[e.path]
    if (text === undefined && Object.keys(files).some(p => p.startsWith(e.path + '/'))) return { value: { kind: 'dir', size: 0, mtimeMs: 1, isLink: false } }
    if (text === undefined) throw missing(e.path)
    return { value: { kind: 'file', size: text.length, mtimeMs: git.mtimes?.[e.path] ?? 1, isLink: false } }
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
  on('session.cwd', () => ({ value: ROOT }))
  return { toasts, now }
}

test('STATE waves in both shapes, cards, metrics and run output parse', async () => {
  expect(parseState(TEMPLATE_STATE)?.waves).toEqual([
    { wave: 1, cards: ['T001', 'T002'], note: '' },
    { wave: 2, cards: ['T003'], note: '' },
  ])
  const state = parseState(FILES[`${ROOT}/docs/delix/STATE.json`] ?? '')
  expect(state?.waves[1]?.cards).toEqual(['T002', 'T003'])
  expect(state?.cards.T003?.costUsd).toBe(0.97)
  const card = parseCard(FILES[`${ROOT}/docs/delix/tasks/T002-hardening.md`] ?? '')
  expect(card.table.tier).toBe(3)
  expect(parseState(FILES[`${ROOT}/docs/delix/arsiv/E1-STATE.json`] ?? '')?.cards.T000).toMatchObject({ status: 'accepted', tier: 3, rounds: 3 })
  expect(card.files.map(f => f.kind)).toEqual(['Modify', 'Test'])
  expect(card.reviewRounds).toHaveLength(2)
  expect(card.reviewRounds[0]?.findings.map(f => f.severity)).toEqual(['medium', 'low'])
  const metrics = parseMetrics(FILES[`${ROOT}/docs/delix/metrics.md`] ?? '')
  expect(metrics.T001).toEqual({ costUsd: 5.39, rounds: 2, durationMin: 18 })
  expect(metrics.T003?.durationMin).toBe(2.2)
  expect(minutes('2 dk 25 sn')).toBe(2.4)
  expect(cut('🔐 HUMAN_APPROVAL', 40)).toBe('◈ HUMAN_APPROVAL')
  expect(runProgress(RUN_ALL)).toMatchObject({ suites: 3, pass: 5, fail: 1 })
})

test('the board lists cards by wave with their pending gates, on every surface', async ($, on) => {
  world(on, FILES)
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    expect(await ui.find({ type: 'Button', key: 'card-T002' })).toBeDefined()
    expect(await ui.find({ type: 'Button', key: 'card-T004' })).toBeDefined()
    expect((await ui.find({ type: 'Text', text: /5 kart/ }))?.text).toMatch(/tur 6/)
    expect(await ui.find({ type: 'Text', text: /Önceki spec · docs\/delix\/arsiv/ })).toBeDefined()
    expect(await ui.find({ type: 'Button', key: 'card-T000' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /Tier 3 onayı/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^ ?merge$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /Wave 2/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /b01-csp/ })).toBeDefined()
    if (surface === 'terminal') {
      expect(await ui.find({ type: 'Text', text: '●' })).toBeDefined()
      expect(await ui.find({ type: 'Raster' })).toBeDefined()
    } else {
      expect(await ui.find({ type: 'Svg' })).toBeDefined()
    }
    await ui.unmount()
  }
})

test('a card opens its detail: files, report, test result, review rounds', async ($, on) => {
  world(on, FILES)
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'card-T002' })
    expect(await ui.find({ type: 'Text', text: /compose\.yaml/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /DONE_WITH_CONCERNS/ })).toBeDefined()
    expect((await ui.find({ type: 'Text', text: /GEÇTİ.*KALDI/ }))?.text).toMatch(/2 GEÇTİ \/ 0 KALDI/)
    expect(await ui.find({ type: 'Text', text: /^Round 1/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /capability is wider/ })).toBeDefined()
    await ui.press({ key: 'card-next' })
    expect(await ui.find({ type: 'Text', text: /Team page/ })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('metrics draw measured values and say which were not measured', async ($, on) => {
  world(on, FILES)
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-olcum' })
    expect(await ui.find({ type: 'Text', text: '$5.39' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: '18 dk' })).toBeDefined()
    expect((await ui.findAll({ type: 'Text', text: 'ölçülmedi' })).length).toBeGreaterThan(0)
    expect(await ui.find({ type: 'Text', text: /türetilmiş/ })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('a foreground run_all.sh is followed, counted and toasted', async ($, on) => {
  const { toasts } = world(on, FILES)
  on('tool.call', () => ({ result: { stdout: RUN_ALL, stderr: '', interrupted: false } }))
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  await $.tool.call({ tool: 'Bash', command: "ssh build-host 'cd ~/projects/x && bash tests/run_all.sh'" })
  expect(toasts.at(-1)).toMatch(/run_all\.sh başarısız: 5 GEÇTİ \/ 1 KALDI/)
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'Son koşular' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /Bekleyen koşu yok/ })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('a background run tails its output file and ends on its task notification', async ($, on) => {
  const files = { ...FILES, '/tmp/b7.output': RUN_ALL }
  const { toasts, now } = world(on, files)
  on('tool.call', () => ({
    result: { stdout: '', stderr: '', interrupted: false, backgroundTaskId: 'b7' },
    text: 'Command running in background with ID: b7. Output is being written to: /tmp/b7.output',
  }))
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  await $.tool.call({ tool: 'Bash', command: 'bash tests/run_all.sh', run_in_background: true })
  await now.advance(2100)
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-bekleme' })
    expect(await ui.find({ type: 'Text', text: 'run_all.sh' })).toBeDefined()
    expect((await ui.find({ type: 'Text', text: /takım/ }))?.text).toMatch(/takım 3 · kontrol 6/)
    expect(await ui.find({ type: 'Text', text: /teamguard_unit/ })).toBeDefined()
    await ui.unmount()
    const band = await $.ui.mount({ ...BAND, surface })
    expect(await band.find({ type: 'Button', key: 'band-open' })).toBeDefined()
    expect(await band.find({ type: 'Text', text: 'run_all.sh' })).toBeDefined()
    await band.unmount()
  }
  await $.session.append({
    door: 'delivery',
    origin: { kind: 'task-notification' },
    uuid: 'row-b7',
    message: { type: 'user', content: [{ type: 'text', text: '<task-notification><task-id>b7</task-id><status>completed</status></task-notification>' }] },
  })
  expect(toasts.at(-1)).toMatch(/run_all\.sh başarısız: 5 GEÇTİ \/ 1 KALDI/)
})

test('a folder without docs/delix shows the empty state', async ($, on) => {
  world(on, {})
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    expect(await ui.find({ type: 'Text', text: /delix projesi değil/ })).toBeDefined()
    await ui.unmount()
  }
})

test('a headless session starts nothing and follows no run', async ($, on) => {
  const { toasts } = world(on, FILES)
  on('tool.call', () => ({ result: { stdout: RUN_ALL, stderr: '', interrupted: false } }))
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)
    return <Text>engine</Text>
  })
  await $.session.start({ cwd: ROOT, surface: null, isInteractive: false })
  await $.tool.call({ tool: 'Bash', command: 'bash tests/run_all.sh' })
  expect(toasts).toEqual([])
  const band = await $.ui.mount({ ...BAND, surface: 'terminal' })
  expect((await band.find({ type: 'Text' }))?.text).toBe('engine')
  await band.unmount()
})

test('the band names pending gates when nothing runs', async ($, on) => {
  world(on, FILES)
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const band = await $.ui.mount({ ...BAND, surface })
    expect((await band.find({ type: 'Text', text: /kapı bekliyor/ }))?.text).toMatch(/1 kapı bekliyor/)
    await band.unmount()
  }
})

test('a desktop session (SDK, not interactive at start) starts when the desktop attaches', async ($, on) => {
  const { toasts } = world(on, FILES)
  on('tool.call', () => ({ result: { stdout: RUN_ALL, stderr: '', interrupted: false } }))
  await $.session.start({ cwd: ROOT, surface: null, isInteractive: false })
  await $.session.attach({ surface: 'desktop', clientId: 'desktop:default' })
  await $.tool.call({ tool: 'Bash', command: 'bash tests/run_all.sh' })
  expect(toasts).toHaveLength(1)
  const band = await $.ui.mount({ ...BAND, surface: 'desktop' })
  expect((await band.find({ type: 'Text', text: /kapı bekliyor/ }))?.text).toMatch(/1 kapı bekliyor/)
  await band.unmount()
})

test('a session in the lead worktree reads that worktree STATE, not the main checkout behind it', async ($, on) => {
  world(on, LAYOUT, { top: ORCH, common: `${MAIN}/.git`, trees: LAYOUT_TREES, commits: LAYOUT_COMMITS })
  await $.session.start({ cwd: ORCH, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'tab-pano' })
    expect(await ui.find({ type: 'Button', key: 'card-T010' })).toBeDefined()
    expect(await ui.find({ type: 'Button', key: 'card-T001' })).toBeUndefined()
    expect(await ui.find({ type: 'Text', text: /kaynak: orch/ })).toBeDefined()
    await ui.unmount()
  }
})

test('an implementer worktree session reads the lead STATE, not its own dispatch-time copy', async ($, on) => {
  world(on, LAYOUT, { top: IMPL, common: `${MAIN}/.git`, trees: LAYOUT_TREES, commits: LAYOUT_COMMITS })
  await $.session.start({ cwd: IMPL, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'tab-pano' })
  expect(await ui.find({ type: 'Button', key: 'card-T011' })).toBeDefined()
  await ui.unmount()
})

test('a main checkout session follows a lead worktree opened after it started', async ($, on) => {
  const git = { top: MAIN, common: `${MAIN}/.git`, trees: MAIN_TREE, commits: LAYOUT_COMMITS }
  const { now } = world(on, LAYOUT, git)
  await $.session.start({ cwd: MAIN, surface: 'desktop', isInteractive: true })
  let ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Button', key: 'card-T001' })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /kaynak:/ })).toBeUndefined()
  await ui.unmount()
  git.trees = LAYOUT_TREES
  await now.advance(20_100)
  ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Button', key: 'card-T010' })).toBeDefined()
  await ui.unmount()
})

test('equal `updated` stamps: the copy changed last wins, not the freshly pulled main checkout', async ($, on) => {
  world(on, TIE.files, { top: MAIN, common: `${MAIN}/.git`, trees: LAYOUT_TREES, ...TIE.repo })
  await $.session.start({ cwd: MAIN, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /kabul/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /kaynak: orch/ })).toBeDefined()
  await ui.unmount()
})

test('derive output equals the parity fixture (K252)', () => {
  expect(derive(PARITY.raw as unknown as Raw)).toEqual(PARITY.expected)
})

type RawTree = { status: string | null; state_diff_exit: number | null; state_log_ct: number | null; state_mtime: number | null; files: Record<string, string> }
type RawWorld = { now: number; self: string; common_dir: string; worktree_list: string; for_each_ref: string; fetch_head_mtimes: Record<string, number>; worktrees: Record<string, RawTree> }

/** Git and the files exactly as one raw input of derive describes them; counts the git calls. */
function gitWorld(on: On, raw: RawWorld) {
  const calls = { n: 0 }
  const now = mock.clock(on, { now: raw.now * 1000 })
  mock.store(on)
  const disk = new Map<string, { text: string; mtimeMs: number }>()
  for (const [path, tree] of Object.entries(raw.worktrees)) {
    for (const [rel, text] of Object.entries(tree.files)) {
      const mtimeMs = rel === 'docs/delix/STATE.json' && tree.state_mtime !== null ? tree.state_mtime * 1000 : 1
      disk.set(`${path}/${rel}`, { text, mtimeMs })
    }
  }
  for (const [path, seconds] of Object.entries(raw.fetch_head_mtimes)) disk.set(path, { text: '', mtimeMs: seconds * 1000 })
  const missing = (path: string) => new Error(`ENOENT: ${path}`)
  const out = (stdout: string, exitCode = 0) => ({ value: { exitCode, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
  on('process.run', (_, e) => {
    calls.n += 1
    const tree = raw.worktrees[e.init?.cwd ?? '']
    if (e.argv.includes('--show-toplevel')) return out(`${raw.self}\n`)
    if (e.argv.includes('--git-common-dir')) return out(`${raw.common_dir}\n`)
    if (e.argv.includes('-z')) return out(raw.worktree_list.replace(/\n/g, '\0'))
    if (e.argv.includes('worktree')) return out(raw.worktree_list)
    if (e.argv.includes('for-each-ref')) return out(raw.for_each_ref)
    if (e.argv.includes('status')) return tree === undefined || tree.status === null ? out('', 128) : out(tree.status)
    if (e.argv.includes('diff')) return out('', tree?.state_diff_exit ?? 0)
    if (e.argv.includes('log')) return out(`${tree?.state_log_ct ?? ''}\n`)
    if (e.argv.includes('cat-file')) return typeof raw.trusted_state === 'string' ? out(raw.trusted_state) : out('', 128)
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
  on('ui.toast', () => ({ value: undefined }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('session.attach', (_, e) => ({ clientId: e.clientId }))
  on('session.surfaces', () => ({ value: [] }))
  on('session.cwd', () => ({ value: raw.self }))
  return { calls, now }
}

test('one 20-second look asks git at most 3 + 3N times (K257)', async ($, on) => {
  const { calls, now } = gitWorld(on, PARITY.raw)
  await $.session.start({ cwd: PARITY.raw.self, surface: 'desktop', isInteractive: true })
  calls.n = 0
  await now.advance(20_100)
  expect(calls.n).toBeGreaterThan(0)
  expect(calls.n).toBeLessThanOrEqual(3 + 3 * 16)
})

test('the board shows the five sections and the card ledger', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  const lead = raw.worktrees['/r/.claude/worktrees/lead-c']
  if (lead) lead.state_log_ct = 1762299999
  gitWorld(on, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    for (const heading of ['Leads', 'Ajanlar', 'Seni bekliyor', "Merge'e hazır", 'Git işleri']) {
      expect(await ui.find({ type: 'Text', text: heading })).toBeDefined()
    }
    expect(await ui.find({ type: 'Text', text: 'gh pr merge 60 --squash --match-head-commit d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2' })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /unsafe name: run by hand/ })).toBeDefined()
    await ui.press({ key: 'card-T029' })
    expect(await ui.find({ type: 'Text', text: /qa r1 @d1d1d1d REJECT · by claude\/lead-c/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /qa r2 @d2d2d2d ACCEPT · by claude\/lead-c/ })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('derive follows the T029 edge rules: no branch and no detached line, a null remote tip or qa sha', () => {
  const sha = (c: string) => c.repeat(40)
  const tree = (path: string, head: string, ...rest: string[]) => [`worktree ${path}`, `HEAD ${head}`, ...rest, ''].join('\n')
  const state = {
    cards: {
      T001: { status: 'in_review', pr: 7, tier: 1, agents: [{ role: 'implementer', by: 'claude/x', branch: 't001' }, { role: 'qa', round: 1, verdict: 'ACCEPT' }] },
      T002: { status: 'in_review', pr: 8, tier: 1, agents: [{ role: 'implementer', branch: 't002' }, { role: 'qa', round: 1, verdict: 'ACCEPT', sha: sha('5') }] },
    },
  }
  const raw: Raw = {
    default_branch: 'main',
    now: 1800000000,
    self: '/r',
    source: '/r',
    worktree_list: [
      tree('/r', sha('1'), 'branch refs/heads/main'),
      tree('/r/bare', sha('2'), 'bare'),
      tree('/r/both', sha('3'), 'branch refs/heads/feat', 'detached'),
      tree('/r/impl', sha('4'), 'branch refs/heads/t001'),
    ].join('\n'),
    for_each_ref: [
      ['refs/heads/main', sha('1'), 'refs/remotes/origin/main', '', '1799999000'],
      ['refs/heads/feat', sha('3'), 'refs/remotes/origin/feat', 'ahead 2', '1799999000'],
      ['refs/heads/t001', sha('4'), '', '', '1799999000'],
      ['refs/remotes/origin/t002', sha('5'), '', '', '1799999000'],
      ['refs/remotes/origin/HEAD', sha('1'), '', '', '1799999000'],
    ]
      .map(f => f.join('\t'))
      .join('\n'),
    worktrees: {
      '/r': { status: '', files: { 'docs/delix/STATE.json': JSON.stringify(state) } },
      '/r/bare': { status: '' },
      '/r/both': { status: '' },
      '/r/impl': { status: '', files: { '.delix/card': 'docs/delix/tasks/T001-x.md' } },
    },
    trusted_state: JSON.stringify(state),
  }
  const d = derive(raw)
  expect(d.agents.map(a => [a.path, a.branch, a.upstream])).toEqual([
    ['/r/impl', 't001', 'no upstream'],
    ['/r', 'main', 'in sync'],
    ['/r/bare', null, '?'],
    ['/r/both', 'feat', '2 ahead'],
  ])
  expect(d.queue).toEqual({
    waiting: [
      { card: 'T001', verification: null, reason: 'changed after review', opened_by: 'claude/x', last_round: ['qa r1 @- ACCEPT · by -'] },
      { card: 'T002', verification: null, reason: 'ready to merge', opened_by: null, last_round: ['qa r1 @5555555 ACCEPT · by -'] },
    ],
    ready: [{ card: 'T002', pr: 8, sha: sha('5'), opened_by: null, last_round: ['qa r1 @5555555 ACCEPT · by -'] }],
    done: [],
  })
  expect(d.actions).toEqual([
    { kind: 'push', target: '/r/both', card: null, command: 'git -C /r/both push -u origin feat', note: '' },
    { kind: 'push', target: '/r/impl', card: 'T001', command: 'git -C /r/impl push -u origin t001', note: '' },
    { kind: 'merge', target: '#8', card: 'T002', command: `gh pr merge 8 --squash --match-head-commit ${sha('5')}`, note: '' },
  ])
})

test('a long space run in the spec heading or a run line costs linear time (T030 fix round 1, security Medium)', () => {
  const pad = ' '.repeat(100000)
  const raw: Raw = {
    default_branch: 'main',
    now: 1800000000,
    self: '/r',
    source: '/r',
    worktree_list: ['worktree /r', `HEAD ${'1'.repeat(40)}`, 'branch refs/heads/main', ''].join('\n'),
    for_each_ref: '',
    worktrees: { '/r': { status: '', files: { 'docs/delix/STATE.json': JSON.stringify({ spec: 'S.md', cards: {} }), 'S.md': `# T${pad}x \t\n` } } },
  }
  const t0 = Date.now()
  expect(derive(raw).leads.map(l => l.spec_title)).toEqual([`T${pad}x`])
  expect(Date.now() - t0).toBeLessThan(500)
  const t1 = Date.now()
  expect(runProgress(`ok 1${pad}x \n`).tail).toEqual([`ok 1${pad}x`])
  expect(Date.now() - t1).toBeLessThan(500)
})

// T035: the trusted ledger from origin/<default> (K262), hardened git calls and file reads, linear patterns (K263).
// Namespace imports, so a test whose export is still missing fails alone instead of the whole file.
import * as ciHooks from '../hooks/ci'
import * as dataHooks from '../hooks/data'
import * as parseHooks from '../hooks/parse'
import * as viewHooks from '../hooks/views'

const K263 = ['git', '--no-optional-locks', '-c', 'core.fsmonitor=false']
const hex = (c: string) => c.repeat(40)
const block = (path: string, head: string, ...rest: string[]) => [`worktree ${path}`, `HEAD ${head}`, ...rest, ''].join('\n')
const refLine = (...f: string[]) => f.join('\t')

/** `on` for a world whose handlers stay as they are: records each process.run argv, and may change what fs.stat says of a path. */
function spy(on: On, stat?: (path: string, value: Record<string, unknown>) => Record<string, unknown>) {
  const argvs: string[][] = []
  type Handler = (x: unknown, e: { argv?: string[]; path?: string }, ...rest: unknown[]) => unknown
  const register = on as unknown as (name: string, handler: Handler) => unknown
  const wrapped = (name: string, handler: Handler) => {
    if (name === 'process.run') {
      return register(name, (x, e, ...rest) => {
        argvs.push([...(e.argv ?? [])])
        return handler(x, e, ...rest)
      })
    }
    if (name === 'fs.stat' && stat !== undefined) {
      return register(name, (x, e, ...rest) => ({ value: stat(e.path ?? '', (handler(x, e, ...rest) as { value: Record<string, unknown> }).value) }))
    }
    return register(name, handler)
  }
  return { on: wrapped as unknown as On, argvs }
}

test('a source STATE whose review is not on origin/main: nothing ready, no merge, no merged-based cleanup (K262, R8\', R10\')', () => {
  const expected = PARITY.expected
  const forged = derive({ ...(PARITY.raw as unknown as Raw), trusted_state: '{"cards":{}}' })
  expect(forged.actions).toEqual(expected.actions.slice(0, 6))
  expect(forged.queue).toEqual({
    waiting: expected.queue.waiting.map(w => (w.card === 'T029' && w.reason === 'ready to merge' ? { ...w, reason: 'review not on origin/main' } : w)),
    ready: [],
    done: expected.queue.done,
  })
  expect(forged.leads).toEqual(expected.leads.map(l => ({ ...l, ready: 0 })))
  expect(forged.agents).toEqual(expected.agents)
  for (const trusted of [null, '', 'not json', '[]', '"x"']) {
    expect(derive({ ...(PARITY.raw as unknown as Raw), trusted_state: trusted })).toEqual(forged)
  }
})

test('delete_branch and the merged cleanup read the card on origin/main, not the source copy (R10\')', () => {
  const merged = { sha: hex('9'), head: hex('7'), at: '2026-11-01T00:00:00Z' }
  const source = {
    cards: {
      T001: { status: 'in_review', pr: 7, agents: [{ role: 'implementer', branch: 'done-1' }] },
      T002: { status: 'accepted', pr: 8, merged, agents: [{ role: 'implementer', branch: 'impl-2' }] },
    },
  }
  const trusted = { cards: { T001: { status: 'accepted', pr: 7, merged, agents: [{ role: 'implementer', branch: 'done-1' }] } } }
  const raw: Raw = {
    default_branch: 'main',
    now: 1800000000,
    self: '/r',
    source: '/r',
    worktree_list: [block('/r', hex('1'), 'branch refs/heads/main'), block('/r/impl', hex('2'), 'branch refs/heads/impl-2')].join('\n'),
    for_each_ref: [
      refLine('refs/heads/main', hex('1'), 'refs/remotes/origin/main', '', '1799999000'),
      refLine('refs/heads/impl-2', hex('2'), 'refs/remotes/origin/impl-2', '', '1799999000'),
      refLine('refs/heads/done-1', hex('7'), '', '', '1799999000'),
      refLine('refs/remotes/origin/HEAD', hex('1'), '', '', '1799999000'),
    ].join('\n'),
    worktrees: {
      '/r': { status: '', files: { 'docs/delix/STATE.json': JSON.stringify(source) } },
      '/r/impl': { status: '', files: { '.delix/card': 'docs/delix/tasks/T002-x.md' } },
    },
    trusted_state: JSON.stringify(trusted),
  }
  expect(derive(raw).actions).toEqual([{ kind: 'delete_branch', target: 'done-1', card: 'T001', command: 'git branch -D done-1', note: '' }])
})

test('trailing slashes cost linear time in basename and base (K263 Low)', () => {
  expect(dataHooks.basename('/a/b//')).toBe('b')
  expect(viewHooks.base('/a/b//')).toBe('b')
  expect(parseHooks.trimSlashes('/a/b//')).toBe('/a/b')
  expect(linearMs('basename', k => expect(dataHooks.basename('/'.repeat(k) + 'x')).toBe('x'))).toBeLessThan(500)
  expect(linearMs('base', k => expect(viewHooks.base('/'.repeat(k) + 'x')).toBe('x'))).toBeLessThan(500)
})

test('card Files and Review findings lines cost linear time (K263 Low)', () => {
  const pad = (k: number) => ' '.repeat(k)
  expect(linearMs('card line 212', k => parseCard(`## Files\n- ${pad(k)}\r`))).toBeLessThan(500)
  expect(linearMs('card line 212, kind given', k => parseCard(`## Files\n- Modify: ${pad(k)}\r`))).toBeLessThan(500)
  expect(linearMs('card lines 217/218', k => parseCard(`## Review findings\n- ${pad(k)}\r`))).toBeLessThan(500)
  expect(linearMs('card line 218, nested', k => parseCard(`## Review findings\n- r1\n  - ${pad(k)}\r`))).toBeLessThan(500)
  const crlf = parseCard('## Files\r\n- Modify: `a.ts`\r\n## Review findings\r\n- Round 1\r\n  - High: x\r\n')
  expect(crlf.files).toEqual([{ kind: 'Modify', path: 'a.ts' }])
  expect(crlf.reviewRounds).toEqual([{ title: 'Round 1', findings: [{ text: 'High: x', severity: 'high' }] }])
})

test('a duration cell of digits costs linear time and keeps its leftmost number (K263 Low)', () => {
  expect(linearMs('duration 48-50', k => expect(minutes('1'.repeat(k) + 'x')).toBeNull())).toBeLessThan(500)
  expect(minutes('2 dk 25 sn')).toBe(2.4)
  expect(minutes('≈ 1,5 sa 30 dk')).toBe(120)
  expect(minutes('x12h')).toBe(720)
})

/** f's time at k = 10k, 20k, 40k, 80k (logged with the ×2 ratios: about 2 is linear, about 4 quadratic), then its time at k = 100k. */
function linearMs(name: string, f: (k: number) => unknown): number {
  const ms = (k: number) => {
    const t = performance.now()
    f(k)
    return performance.now() - t
  }
  const steps = [10000, 20000, 40000, 80000].map(ms)
  const ratios = steps.slice(1).map((x, i) => (x / Math.max(steps[i] ?? 0, 0.001)).toFixed(1))
  const at100k = ms(100000)
  console.log(`T035 timing · ${name}: ${steps.map(x => x.toFixed(2)).join(' / ')} ms · x2 ratios ${ratios.join(' ')} · k=100k ${at100k.toFixed(2)} ms`)
  return at100k
}

test('worktree list -z: a field with a newline or CR voids the list; plain records give the newline form (K263)', () => {
  const lines = block('/r', hex('1'), 'branch refs/heads/main') + '\n' + block('/r/a b', hex('2'), 'detached') + '\n'
  expect(dataHooks.zList(lines.replace(/\n/g, '\0'))).toBe(lines)
  expect(dataHooks.zList(`worktree /r/x\nworktree /evil\0HEAD ${hex('1')}\0\0`)).toBe('')
  expect(dataHooks.zList(`worktree /r/x\r\0HEAD ${hex('1')}\0\0`)).toBe('')
  expect(dataHooks.zList('')).toBe('')
})

test('a spec file over 1 MiB is not read: its title stays empty (K263)', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  const spec = 'docs/delix/specs/C-board-visibility.md'
  const lead = raw.worktrees['/r/.claude/worktrees/lead-c']
  if (lead) {
    lead.state_log_ct = 1762299999
    lead.files[spec] = `# Big spec title\n${'x'.repeat(2 * 1048576)}\n`
  }
  gitWorld(on, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Big spec title/ })).toBeUndefined()
  expect(await ui.find({ type: 'Text', text: / · claude\/lead-c · - · açık 7/ })).toBeDefined()
  await ui.unmount()
})

test('a spec file that is a link is not read (K263)', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  const spec = '/r/.claude/worktrees/lead-c/docs/delix/specs/C-board-visibility.md'
  const lead = raw.worktrees['/r/.claude/worktrees/lead-c']
  if (lead) lead.state_log_ct = 1762299999
  const { on: linked } = spy(on, (path, value) => (path === spec ? { ...value, isLink: true } : value))
  gitWorld(linked, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Spec C: board visibility/ })).toBeUndefined()
  expect(await ui.find({ type: 'Text', text: / · claude\/lead-c · - · açık 7/ })).toBeDefined()
  await ui.unmount()
})

test('a branch named reset or clean gets no command; reset-x does (REQ-4, K248)', () => {
  const raw: Raw = {
    default_branch: 'main',
    now: 1800000000,
    self: '/r',
    source: '/r',
    worktree_list: [
      block('/r', hex('1'), 'branch refs/heads/main'),
      block('/r/a', hex('2'), 'branch refs/heads/reset'),
      block('/r/b', hex('3'), 'branch refs/heads/clean'),
      block('/r/c', hex('4'), 'branch refs/heads/reset-x'),
    ].join('\n'),
    for_each_ref: [
      refLine('refs/heads/main', hex('1'), 'refs/remotes/origin/main', '', '1799999000'),
      refLine('refs/heads/reset', hex('2'), '', '', '1799999000'),
      refLine('refs/heads/clean', hex('3'), '', '', '1799999000'),
      refLine('refs/heads/reset-x', hex('4'), '', '', '1799999000'),
    ].join('\n'),
    worktrees: { '/r': { status: '' }, '/r/a': { status: '' }, '/r/b': { status: '' }, '/r/c': { status: '' } },
    trusted_state: null,
  }
  expect(derive(raw).actions).toEqual([
    { kind: 'push', target: '/r/a', card: null, command: null, note: 'unsafe name: run by hand' },
    { kind: 'push', target: '/r/b', card: null, command: null, note: 'unsafe name: run by hand' },
    { kind: 'push', target: '/r/c', card: null, command: 'git -C /r/c push -u origin reset-x', note: '' },
  ])
})

test('a card whose pr is "#0" or "0" does not land as PR #0 (R7)', () => {
  for (const pr of ['#0', '0', 0]) {
    const state = { cards: { T001: { status: 'in_review', pr, tier: 1, agents: [{ role: 'implementer', branch: 't001' }] } } }
    const raw: Raw = {
      default_branch: 'main',
      now: 1800000000,
      self: '/r',
      source: '/r',
      worktree_list: [block('/r', hex('1'), 'branch refs/heads/main'), block('/r/impl', hex('2'), 'branch refs/heads/t001')].join('\n'),
      for_each_ref: [refLine('refs/heads/main', hex('1'), 'refs/remotes/origin/main', '', '1799999000'), refLine('refs/heads/t001', hex('2'), '', '', '1799999000')].join('\n'),
      worktrees: { '/r': { status: '', files: { 'docs/delix/STATE.json': JSON.stringify(state) } }, '/r/impl': { status: '', files: { '.delix/card': 'docs/delix/tasks/T001-x.md' } } },
      trusted_state: JSON.stringify(state),
    }
    expect(derive(raw).agents.find(a => a.card === 'T001')?.lands).toBe('local only')
  }
})

test('one look: at most 4 + 3N git calls, each with the K263 flags first; worktree list -z; one cat-file of the origin/main STATE (REQ-6)', async ($, on) => {
  const { on: recorded, argvs } = spy(on)
  const { now } = gitWorld(recorded, PARITY.raw)
  await $.session.start({ cwd: PARITY.raw.self, surface: 'desktop', isInteractive: true })
  const before = argvs.length
  await now.advance(20_100)
  const look = argvs.slice(before)
  const n = PARITY.raw.worktree_list.split('\n').filter(l => l.startsWith('worktree ')).length
  expect(look.length).toBeGreaterThan(0)
  expect(look.length).toBeLessThanOrEqual(4 + 3 * n)
  for (const argv of argvs) expect(argv.slice(0, 4)).toEqual(K263)
  expect(look.filter(a => a.includes('cat-file'))).toEqual([[...K263, '--no-lazy-fetch', '--no-replace-objects', 'cat-file', 'blob', 'refs/remotes/origin/HEAD:docs/delix/STATE.json']])
  expect(look.some(a => a.includes('diff'))).toBe(true)
  expect(look.filter(a => a.includes('diff')).every(a => a[4] === '--no-lazy-fetch' && a[5] === 'diff' && a[6] === '--no-ext-diff')).toBe(true)
  expect(argvs.filter(a => a.includes('--no-lazy-fetch')).every(a => a[4] === '--no-lazy-fetch' && ['status', 'diff', 'log', 'cat-file'].some(c => a.includes(c)))).toBe(true)
  expect(look.filter(a => a.includes('worktree'))).toEqual([[...K263, 'worktree', 'list', '--porcelain', '-z']])
})

test('a git action note is drawn whole, not cut to the pane width (P2)', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  gitWorld(on, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal', props: { ...PANE.props, bodyColumns: 24 } })
  await ui.press({ key: 'tab-pano' })
  expect(await ui.find({ type: 'Text', text: 'uncommitted 1 files: commit or discard in its session' })).toBeDefined()
  await ui.unmount()
})

// T038: the K277 rules of board.py (R-G6, R-G7, R8'') and one safe read that checks every path part (S1).

/** `on` for a world whose handlers stay as they are: records the path of each fs.stat and fs.read, and may change what fs.stat says of a path. */
function fsSpy(on: On, stat?: (path: string, value: Record<string, unknown>) => Record<string, unknown>) {
  const stats: string[] = []
  const reads: string[] = []
  type Handler = (x: unknown, e: { path?: string }, ...rest: unknown[]) => unknown
  const register = on as unknown as (name: string, handler: Handler) => unknown
  const wrapped = (name: string, handler: Handler) => {
    if (name === 'fs.stat') {
      return register(name, (x, e, ...rest) => {
        stats.push(e.path ?? '')
        const result = handler(x, e, ...rest) as { value: Record<string, unknown> }
        return stat === undefined ? result : { value: stat(e.path ?? '', result.value) }
      })
    }
    if (name === 'fs.read') {
      return register(name, (x, e, ...rest) => {
        reads.push(e.path ?? '')
        return handler(x, e, ...rest)
      })
    }
    return register(name, handler)
  }
  return { on: wrapped as unknown as On, stats, reads }
}

test("no refs/remotes/origin/HEAD in call 3: nothing trusted, whatever trusted_state holds (R8'', K277)", () => {
  const raw = PARITY.raw as unknown as Raw
  const forged = derive({ ...raw, trusted_state: '{"cards":{}}' })
  expect(derive(raw).queue.ready.length).toBeGreaterThan(0)
  const lines = PARITY.raw.for_each_ref.split('\n')
  const isHead = (line: string) => line.split('\t')[0] === 'refs/remotes/origin/HEAD'
  expect(lines.filter(isHead)).toHaveLength(1)
  const removed = lines.filter(line => !isHead(line)).join('\n')
  const renamed = lines.map(line => (isHead(line) ? `refs/heads/${line}` : line)).join('\n')
  expect(derive({ ...raw, for_each_ref: removed })).toEqual(forged)
  expect(derive({ ...raw, for_each_ref: renamed })).toEqual(forged)
})

test('one look: every log call is `log -1 --no-show-signature --format=%ct -- docs/delix/STATE.json` (R-G6, K277)', async ($, on) => {
  const { on: recorded, argvs } = spy(on)
  const { now } = gitWorld(recorded, PARITY.raw)
  await $.session.start({ cwd: PARITY.raw.self, surface: 'desktop', isInteractive: true })
  await now.advance(20_100)
  const logs = argvs.filter(a => a.includes('log'))
  expect(logs.length).toBeGreaterThan(0)
  expect(logs.every(a => a.includes('--no-show-signature'))).toBe(true)
  for (const argv of logs) expect(argv).toEqual([...K263, '--no-lazy-fetch', 'log', '-1', '--no-show-signature', '--format=%ct', '--', 'docs/delix/STATE.json'])
})

test('a spec under a directory that is a link is not read: every path part is checked (S1, K277)', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  const dir = '/r/.claude/worktrees/lead-c/docs/delix/specs'
  const lead = raw.worktrees['/r/.claude/worktrees/lead-c']
  if (lead) lead.state_log_ct = 1762299999
  const { on: linked } = spy(on, (path, value) => (path === dir ? { ...value, isLink: true } : value))
  gitWorld(linked, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Spec C: board visibility/ })).toBeUndefined()
  expect(await ui.find({ type: 'Text', text: / · claude\/lead-c · - · açık 7/ })).toBeDefined()
  await ui.unmount()
})

for (const previous of ['../outside/STATE.json', '/outside/STATE.json']) {
  test(`a STATE whose previous is ${previous} gets no stat and no read outside its checkout (S1, K277)`, async ($, on) => {
    const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
    const lead = raw.worktrees['/r/.claude/worktrees/lead-c']
    if (lead) {
      lead.state_log_ct = 1762299999
      const state = JSON.parse(lead.files['docs/delix/STATE.json'] ?? '{}') as Record<string, unknown>
      lead.files['docs/delix/STATE.json'] = JSON.stringify({ ...state, previous })
    }
    const { on: recorded, stats, reads } = fsSpy(on)
    gitWorld(recorded, raw)
    await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
    const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    expect(await ui.find({ type: 'Button', key: 'card-T029' })).toBeDefined()
    await ui.unmount()
    const paths = [...stats, ...reads]
    expect(reads.length).toBeGreaterThan(0)
    expect(paths.filter(p => p.includes('/../') || p === '/outside/STATE.json' || p.endsWith('/outside/STATE.json'))).toEqual([])
  })
}

test('a linked root STATE, a card over 1 MiB and a test result that is not a regular file are not read (S1, K277)', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  const lead = '/r/.claude/worktrees/lead-c'
  const leadTree = raw.worktrees[lead]
  if (leadTree) leadTree.state_log_ct = 1762299999
  const implTree = raw.worktrees['/r/.claude/worktrees/impl-29']
  if (implTree) implTree.files['.delix/test-result.txt'] = 'PASS\n'
  const state = `${lead}/docs/delix/STATE.json`
  const card = `${lead}/docs/delix/tasks/T038-ci.md`
  const result = '/r/.claude/worktrees/impl-29/.delix/test-result.txt'
  const { on: recorded, reads } = fsSpy(on, (path, value) => {
    if (path === state) return { ...value, isLink: true }
    if (path === card) return { ...value, size: 2097152 }
    if (path === result) return { ...value, kind: 'fifo' }
    return value
  })
  gitWorld(recorded, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'tab-pano' })
  expect(await ui.find({ type: 'Button', key: 'card-T028' })).toBeDefined()
  await ui.unmount()
  expect(reads.length).toBeGreaterThan(0)
  expect(reads.filter(p => p === state || p === card || p === result)).toEqual([])
})

// T043: queue entries name who opened a card and its last round (K291), dim captions (K290), raw-input rules (K293),
// `--no-lazy-fetch` on calls 4-6 (K294), and the T038 notes (R-T a, b, c).
const W = '/r/.claude/worktrees'

type Over = Record<string, { exists?: unknown; stat?: unknown; list?: unknown; read?: unknown }>

/** `on` for a world whose handlers stay as they are: records each process.run as `{ argv, cwd }`; fs.exists, fs.stat, fs.list and fs.read of a path in `over` answer from it first (`'throw'` throws). */
function rawSpy(on: On, over: Over = {}) {
  const runs: { argv: string[]; cwd: string }[] = []
  type Handler = (x: unknown, e: { argv?: string[]; path?: string; init?: { cwd?: string } }, ...rest: unknown[]) => unknown
  const register = on as unknown as (name: string, handler: Handler) => unknown
  const kinds: Record<string, 'exists' | 'stat' | 'list' | 'read'> = { 'fs.exists': 'exists', 'fs.stat': 'stat', 'fs.list': 'list', 'fs.read': 'read' }
  const wrapped = (name: string, handler: Handler) =>
    register(name, (x, e, ...rest) => {
      if (name === 'process.run') runs.push({ argv: [...(e.argv ?? [])], cwd: e.init?.cwd ?? '' })
      const kind = kinds[name]
      const answer = kind === undefined ? undefined : over[e.path ?? '']?.[kind]
      if (answer === 'throw') throw new Error(`ENOENT: ${e.path ?? ''}`)
      if (answer !== undefined) return { value: answer }
      return handler(x, e, ...rest)
    })
  return { on: wrapped as unknown as On, runs }
}

const treeFiles = (raw: RawWorld, name: string): Record<string, string> => {
  const tree = raw.worktrees[`${W}/${name}`]
  if (tree === undefined) throw new Error(`no worktree ${name}`)
  return tree.files
}

for (const [value, want] of [['-x', 'main'], ['a b', 'main'], ['a//b', 'main'], ['a/', 'main'], ['a/-b', 'main'], ['release/1.2', 'release/1.2']] as const) {
  test(`default_branch ${JSON.stringify(value)} compares with origin/${want}; call 5 skips every .delix/card form; calls 4-6 carry --no-lazy-fetch (K293, K294)`, async ($, on) => {
    const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
    treeFiles(raw, 'lead-c')['docs/delix/delix.json'] = JSON.stringify({ default_branch: value })
    treeFiles(raw, 'fresh')['.delix/card'] = 'no card id\n'
    treeFiles(raw, 'old')['.delix/card'] = 'docs/delix/tasks/T001-x.md\n'
    treeFiles(raw, 'flag-f')['.delix/card/x'] = ''
    treeFiles(raw, 'x_fix')['.delix/card'] = 'docs/delix/tasks/T001-x.md\n'
    const { on: recorded, runs } = rawSpy(on, {
      [`${W}/old/.delix/card`]: { stat: { kind: 'file', size: 27, mtimeMs: 1, isLink: true } },
      [`${W}/x_fix/.delix/card`]: { read: 'throw' },
      [`${W}/det/.delix`]: { list: [{ name: 'card', kind: 'file', size: 0, mtimeMs: 1, isLink: true }] },
      [`${W}/det/.delix/card`]: { exists: false, stat: 'throw', read: 'throw' },
    })
    const { now } = gitWorld(recorded, raw)
    await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
    const before = runs.length
    await now.advance(20_100)
    const look = runs.slice(before)
    const diffs = look.filter(r => r.argv.includes('diff'))
    expect(diffs.map(r => r.cwd).sort()).toEqual(['gone', 'lead-b', 'lead-c', 'mirror', 'semi'].map(n => `${W}/${n}`))
    for (const r of diffs) expect(r.argv).toEqual([...K263, '--no-lazy-fetch', 'diff', '--no-ext-diff', '--quiet', `origin/${want}...HEAD`, '--', 'docs/delix/STATE.json'])
    const status = look.filter(r => r.argv.includes('status'))
    expect(status).toHaveLength(16)
    for (const r of status) expect(r.argv).toEqual([...K263, '--no-lazy-fetch', 'status', '--porcelain'])
    const logs = look.filter(r => r.argv.includes('log'))
    expect(logs.length).toBeGreaterThan(0)
    for (const r of logs) expect(r.argv).toEqual([...K263, '--no-lazy-fetch', 'log', '-1', '--no-show-signature', '--format=%ct', '--', 'docs/delix/STATE.json'])
    expect(runs.filter(r => ['rev-parse', 'worktree', 'for-each-ref'].some(c => r.argv.includes(c)) && r.argv.includes('--no-lazy-fetch'))).toEqual([])
  })
}

test("a previous that names delix.json is parsed as a STATE, not handed defaultBranch's cached value (R-T a)", async ($, on) => {
  const state = JSON.parse(FILES[`${ROOT}/docs/delix/STATE.json`] ?? '{}') as Record<string, unknown>
  world(on, {
    ...FILES,
    [`${ROOT}/docs/delix/STATE.json`]: JSON.stringify({ ...state, previous: 'docs/delix/delix.json' }),
    [`${ROOT}/docs/delix/delix.json`]: '{"default_branch":"main"}',
  })
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Button', key: 'card-T002' })).toBeDefined()
  await ui.unmount()
})

test('a STATE that is a link is not a source candidate (R-T b)', async ($, on) => {
  const { on: linked } = spy(on, (path, value) => (path === `${ORCH}/docs/delix/STATE.json` ? { ...value, isLink: true } : value))
  world(linked, LAYOUT, { top: ORCH, common: `${MAIN}/.git`, trees: LAYOUT_TREES, commits: LAYOUT_COMMITS })
  await $.session.start({ cwd: ORCH, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'tab-pano' })
  expect(await ui.find({ type: 'Button', key: 'card-T001' })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /kaynak: orch/ })).toBeUndefined()
  await ui.unmount()
})

test('the 1 MiB limit counts UTF-8 bytes, not UTF-16 units (R-T c)', async ($, on) => {
  expect(dataHooks.utf8Bytes('a')).toBe(1)
  expect(dataHooks.utf8Bytes('é')).toBe(2)
  expect(dataHooks.utf8Bytes('€')).toBe(3)
  expect(dataHooks.utf8Bytes('\u{1F510}')).toBe(4)
  expect(dataHooks.utf8Bytes('\ud800')).toBe(3)
  expect(dataHooks.utf8Bytes('é'.repeat(524288))).toBe(1048576)
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  const lead = raw.worktrees[`${W}/lead-c`]
  if (lead) {
    lead.state_log_ct = 1762299999
    lead.files['docs/delix/specs/C-board-visibility.md'] = `# Wide spec title\n${'é'.repeat(600000)}\n`
  }
  gitWorld(on, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Wide spec title/ })).toBeUndefined()
  expect(await ui.find({ type: 'Text', text: / · claude\/lead-c · - · açık 7/ })).toBeDefined()
  await ui.unmount()
})

test('dim captions: when each lead STATE changed, and who opened a card with its last round under Ajanlar and the queue (K290, K291)', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw)) as RawWorld
  const lead = raw.worktrees[`${W}/lead-c`]
  if (lead) lead.state_log_ct = 1762299999
  gitWorld(on, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ledger = /açan claude\/lead-c · son tur qa r2 @d2d2d2d ACCEPT · by claude\/lead-c; security r2 @d2d2d2d CLEAN · by claude\/lead-c/
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    expect(await ui.find({ type: 'Text', text: /STATE değişti: 2025-11-04 23:46 UTC/ })).toBeDefined()
    expect(await ui.findAll({ type: 'Text', text: ledger })).toHaveLength(3)
    expect(await ui.find({ type: 'Text', text: /açan — · son tur —/ })).toBeDefined()
    await ui.unmount()
  }
})

test('a ready card with no worktree shows who opened it and both last-round records in the queue (REQ-2, K291)', async ($, on) => {
  const raw = JSON.parse(JSON.stringify(PARITY.raw).replace(/ACCEPT_WITH_NOTES/g, 'ACCEPT')) as RawWorld
  const leadB = raw.worktrees[`${W}/lead-b`]
  if (leadB) leadB.state_log_ct = 1762299999
  const lines = ['qa r1 @2828282 ACCEPT · by claude/lead-b', 'security r1 @2828282 \u{1F510} HUMAN_APPROVAL · by claude/lead-b']
  expect(derive({ ...(raw as unknown as Raw), source: `${W}/lead-b` }).queue.ready).toEqual([
    { card: 'T028', pr: 58, sha: '28'.repeat(20), opened_by: 'claude/lead-b', last_round: lines },
  ])
  gitWorld(on, raw)
  await $.session.start({ cwd: raw.self, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'tab-pano' })
  expect(await ui.find({ type: 'Text', text: /kaynak: lead-b/ })).toBeDefined()
  const ledger = /açan claude\/lead-b · son tur qa r1 @2828282 ACCEPT · by claude\/lead-b; security r1 @2828282 ◈ HUMAN_APPROVAL · by claude\/lead-b/
  expect(await ui.findAll({ type: 'Text', text: ledger })).toHaveLength(2)
  await ui.unmount()
})

const t051Raw = () => JSON.parse(JSON.stringify(PARITY.raw)) as Raw & { now: number; trusted_state: string; worktrees: Record<string, { files: Record<string, string> }> }

test('T051 K297: on the 7-day idle path an escalated card keeps its worktree and waits; an in_review one gets remove_worktree', () => {
  const raw = t051Raw()
  raw.now += 30 * 86400
  const W = '/r/.claude/worktrees/'
  const rm = (r: Raw) => derive(r).actions.filter(a => a.kind === 'remove_worktree').map(a => a.target)
  expect([rm(raw).includes(`${W}impl-30`), rm(raw).includes(`${W}impl-39`)]).toEqual([true, true])
  const st = JSON.parse(raw.trusted_state) as { cards: Record<string, { status: string }> }
  const t039 = st.cards.T039
  if (t039) t039.status = 'escalated'
  raw.trusted_state = JSON.stringify(st)
  expect([rm(raw).includes(`${W}impl-30`), rm(raw).includes(`${W}impl-39`)]).toEqual([true, false])
  const lead = raw.worktrees[`${W}lead-c`]?.files ?? {}
  const own = JSON.parse(lead['docs/delix/STATE.json'] ?? '{}') as { cards: Record<string, { status: string }> }
  const own039 = own.cards.T039
  if (own039) own039.status = 'escalated'
  lead['docs/delix/STATE.json'] = JSON.stringify(own)
  expect(rm(raw).includes(`${W}impl-39`)).toBe(false)
  expect(derive(raw).queue.waiting.some(e => e.card === 'T039' && e.reason === 'escalated')).toBe(true)
})

test("T051 K310: a tier 3 open card counts as approved only with write_gate's dated line in the header", () => {
  const raw = t051Raw()
  const files = raw.worktrees['/r/.claude/worktrees/lead-c']?.files ?? {}
  const L = '# T038 - ci\n\n**\u{1F510} Approved:** '
  const waits = (text: string) => {
    files['docs/delix/tasks/T038-ci.md'] = text
    return derive(raw).queue.waiting.some(e => e.card === 'T038' && e.reason === 'tier 3 approval')
  }
  expect(waits(`${L}2026-11-04 user\n`)).toBe(false)
  expect(waits(`${L}2026-11-04 \u00c7a\u011fr\u0131\n## Scope\n`)).toBe(false)
  for (const text of [`${L}user\n`, `${L}2026-11-04\n`, `${L}2026-11-04 \n`, `${L}2026-11-04 \u3000user\n`, `${L}2026-11-04 \ufeffuser\n`,
    `${L}2026-11-04 \x1cuser\n`, `${L}\u0662\u0660\u0662\u0666-11-04 user\n`,
    '# T038 - ci\n\n## Scope\n**\u{1F510} Approved:** 2026-11-04 user\n',
    '# T038 - ci\nx\r**\u{1F510} Approved:** 2026-11-04 user\n', '# T038 - ci\nx\u2028**\u{1F510} Approved:** 2026-11-04 user\n']) {
    expect([JSON.stringify(text), waits(text)]).toEqual([JSON.stringify(text), true])
  }
})

test("T043 P2: plain turns control, line and paragraph separator characters into spaces like board.py's one_line", () => {
  expect(plain('qa r1\n@abc\rACCEPT\u2028by\u2029x\ty\u0007z\u0085w\u200bv')).toBe('qa r1 @abc ACCEPT by x y z w v')
  expect(plain('security\u001b[2J \u{1F510} HUMAN_APPROVAL\u0000')).toBe('security [2J \u25c8 HUMAN_APPROVAL ')
  expect(cut('a\nb\u2028c', 10)).toBe('a b c')
})

// Code scan of 2026-12-24, findings 10, 11, 12 and 16.
const scanTree = (path: string, branch: string) => `worktree ${path}\nHEAD ${'a'.repeat(40)}\nbranch refs/heads/${branch}\n`
const scanRaw = (card: Record<string, unknown>, files: Record<string, string>): Raw => ({
  default_branch: 'main',
  now: 1,
  self: '/r',
  source: '/r',
  worktree_list: scanTree('/r', 'main'),
  for_each_ref: ['refs/remotes/origin/HEAD', 'refs/remotes/origin/card/t1'].map(r => [r, 'a'.repeat(40), '', '', '1'].join('\t')).join('\n'),
  trusted_state: JSON.stringify({ cards: { T001: card } }),
  worktrees: { '/r': { status: '', files: { 'docs/delix/STATE.json': JSON.stringify({ cards: { T001: card } }), ...files } } },
})
const SCAN_FILE = 'docs/delix/tasks/T001-x.md'

test('scan 10: a tier that is no integer follows the parity cases, and never lowers the review (board.py has the same rule)', () => {
  const wrong: string[] = []
  for (const c of PARITY.tier_cases) {
    const card = { status: 'open', ...(c.file ? { file: SCAN_FILE } : {}), ...(c.tier === null ? {} : { tier: c.tier }) }
    const d = derive(scanRaw(card, c.text === null ? {} : { [SCAN_FILE]: c.text }))
    if (d.queue.waiting.some(w => w.reason === 'tier 3 approval') !== c.waits) wrong.push(c.name)
  }
  expect(wrong).toEqual([])
  const review = {
    status: 'in_review', pr: 7, file: SCAN_FILE,
    agents: [{ role: 'implementer', branch: 'card/t1' }, { role: 'qa', round: 1, sha: 'a'.repeat(40), verdict: 'ACCEPT' }],
  }
  const row = { [SCAN_FILE]: PARITY.tier_cases.find(c => c.name === 'unreadable text, card file 1')?.text ?? '' }
  expect(derive(scanRaw(review, row)).queue.ready).toEqual([])
  expect(derive(scanRaw({ ...review, tier: 1 }, row)).queue.ready).toHaveLength(1)
})

test('scan 10: the pane reads the card file of an open card without a STATE tier and shows its approval', async ($, on) => {
  const row = (id: string, tier: string) => `# ${id} — x\n\n| id | size | tier | role | wave | status |\n|---|---|---|---|---|---|\n| ${id} | S | ${tier} | docs | 1 | open |\n`
  const agents = [{ role: 'implementer', by: 'claude/x' }]
  const card = (id: string) => ({ status: 'open', file: `docs/delix/tasks/${id}-x.md`, agents })
  world(on, {
    [`${ROOT}/docs/delix/STATE.json`]: JSON.stringify({ cards: { T001: card('T001'), T002: card('T002'), T003: { status: 'open', agents }, T004: { status: 'open', agents } } }),
    [`${ROOT}/docs/delix/tasks/T001-x.md`]: row('T001', '3'),
    [`${ROOT}/docs/delix/tasks/T002-x.md`]: row('T002', '2'),
    [`${ROOT}/docs/delix/tasks/T003-x.md`]: row('T003', '3'), // no file field in STATE
    [`${ROOT}/docs/delix/tasks/T004-x.md`]: row('T004', '2'),
  }, { top: ROOT, common: '.git', trees: scanTree(ROOT, 'main') })
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /T001.*tier 3 approval/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /T002.*tier 3 approval/ })).toBeUndefined()
  expect(await ui.find({ type: 'Text', text: /T003.*tier 3 approval/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /T004.*tier 3 approval/ })).toBeUndefined()
  await ui.unmount()
})

test('scan 10: a card without a ledger and without any tier waits like Tier 3', () => {
  const card = { status: 'open', pr: null, isMerged: false, reasons: null }
  expect(parseHooks.gatesOf({ ...card, tier: null }, null)).toEqual(['lock'])
  expect(parseHooks.gatesOf({ ...card, tier: 2 }, null)).toEqual([])
  // the lock reads the tier by derive's rule, in STATE and in the card file
  const tiers = [' 2 ', '4', '0', '2', 0].map(tier => parseState(JSON.stringify({ cards: { T001: { tier } } }))?.cards.T001?.tier)
  expect(tiers).toEqual([null, null, null, 2, 0])
  const fileTiers = ['2', '2 -> 3', '12', '3 \u{1F510}'].map(t => parseCard(`# T001 - x\n\n| T001 | S | ${t} | docs | 1 | open |\n`).table.tier)
  expect(fileTiers).toEqual([2, null, null, 3])
})

const PYTEST = '$ pytest -q\n..F.\n=== short test summary info ===\nFAILED tests/test_a.py::test_x - assert 1 == 2\n1 failed, 3 passed in 0.10s\n\n[exit 1]\n\n'

test('scan 11: pytest summaries and check marks are counted once', () => {
  const count = (text: string) => {
    const { pass, fail } = parseHooks.runProgress(text)
    return [pass, fail]
  }
  expect(count('$ pytest -q\n....\n4 passed in 0.10s\n\n[exit 0]\n\n')).toEqual([4, 0])
  expect(count(PYTEST)).toEqual([3, 1])
  expect(count('===== 1 failed, 2 passed, 1 skipped, 1 xfailed, 1 warning, 2 errors in 61.20s (0:01:01) =====\n')).toEqual([2, 3])
  expect(count('FAILED tests/test_a.py::test_x - assert 1 == 2\n')).toEqual([0, 1])
  expect(count(PYTEST + PYTEST)).toEqual([6, 2])
  expect(count('PASSED tests/test_a.py::test_x\n1 passed in 0.10s\n')).toEqual([1, 0])
  expect(count('PASSED tests/test_a.py::test_x\n')).toEqual([1, 0])
  expect(count('✔ 1 a\n✔ 2 b\nALL PASSED\n')).toEqual([2, 0])
  expect(count('✔ 1 a\n✘ 2 b\nFAILED\n')).toEqual([1, 1])
  expect(count('FAILED\n')).toEqual([0, 1])
  expect(count(' ✔ Container web  Started\n')).toEqual([0, 0])
  expect(count('no summary here: 4 passed the door\n')).toEqual([0, 0])
  const t0 = Date.now()
  count(`${'1 passed, '.repeat(20_000)}x\n${'='.repeat(200_000)}\n${'1'.repeat(200_000)}\n`)
  expect(Date.now() - t0).toBeLessThan(500)
})

test('scan 11: output without a recognised count shows no zero in the card and the wait view', async ($, on) => {
  world(on, { ...FILES, '/w/t002/.delix/test-result.txt': '$ make check\nall good\n\n[exit 0]\n\n' })
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  for (const surface of SURFACES) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'card-T002' })
    expect(await ui.find({ type: 'Text', text: /GEÇTİ|KALDI/ })).toBeUndefined()
    expect(await ui.find({ type: 'Text', text: /Test sayısı tanınmadı/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /\[exit 0\]/ })).toBeDefined()
    await ui.press({ key: 'tab-pano' })
    await ui.unmount()
  }
})

test('scan 11: a running command without a recognised count shows a dash, not zeros', async ($, on) => {
  const { now } = world(on, { ...FILES, '/tmp/b8.output': 'compiling\n' })
  on('tool.call', () => ({
    result: { stdout: '', stderr: '', interrupted: false, backgroundTaskId: 'b8' },
    text: 'Command running in background with ID: b8. Output is being written to: /tmp/b8.output',
  }))
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  await $.tool.call({ tool: 'Bash', command: 'bash tests/run_all.sh', run_in_background: true })
  await now.advance(2100)
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'tab-bekleme' })
  expect((await ui.find({ type: 'Text', text: /takım/ }))?.text).toBe('takım - · kontrol -')
  await ui.unmount()
})

test('scan 12: two notifications in one text give each task its own status', () => {
  const one = (id: string, status: string, more = '') => `<task-notification>\n<task-id>${id}</task-id>\n<status>${status}</status>\n<summary>${more}</summary>\n</task-notification>`
  const read = (text: string, id: string) => parseHooks.notificationStatus(JSON.stringify([{ type: 'text', text }]), id)
  const two = `${one('aaa', 'completed', 'before bbb')}\n${one('bbb', 'failed')}`
  expect(read(two, 'aaa')).toBe('completed')
  expect(read(two, 'bbb')).toBe('failed')
  expect(read(one('aaa', 'completed', 'mentions bbb'), 'bbb')).toBeNull()
  expect(read(one('a12', 'completed'), 'a1')).toBeNull()
  const t0 = Date.now()
  expect(parseHooks.notificationStatus(`<task-notification><task-id>${' '.repeat(40_000)}`, 'b7')).toBeNull()
  expect(Date.now() - t0).toBeLessThan(200)
  // no tags: as before, the first status word of the text
  expect(read('Background task b7 failed', 'b7')).toBe('failed')
  expect(read('<task-notification>task b7 was killed</task-notification>', 'b7')).toBe('killed')
})

test('scan 16: a card id is T and three or more digits everywhere in the pane', async ($, on) => {
  for (const c of PARITY.id_cases) {
    const d = derive(scanRaw({ status: 'accepted' }, { '.delix/card': c.marker }))
    expect(d.agents.map(a => a.card)).toEqual([c.card])
  }
  expect(parseHooks.parseCard('# T1000 — Long id\n\n| id | size | tier | role | wave | status |\n|---|---|---|---|---|---|\n| T1000 | S | 3 | docs | 4 | open |\n'))
    .toMatchObject({ title: 'Long id', table: { tier: 3, role: 'docs', wave: 4 } })
  expect(Object.keys(parseMetrics('| card | cost |\n|---|---|\n| T1000 x | 1,5 |\n'))).toEqual(['T1000'])
  world(on, {
    [`${ROOT}/docs/delix/STATE.json`]: JSON.stringify({ cards: { T100: { status: 'accepted', tier: 1 }, T1000: { status: 'in_progress', tier: 1 } } }),
    [`${ROOT}/docs/delix/tasks/T1000-long.md`]: '# T1000 — Long id\n',
    '/w/a/.delix/card': 'docs/delix/tasks/T1000-long.md\n',
  }, { top: ROOT, common: '.git', trees: `${scanTree(ROOT, 'main')}\n${scanTree('/w/a', 'x')}` })
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'card-T1000' })
  expect(await ui.find({ type: 'Text', text: /Long id/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /worktree \/w\/a/ })).toBeDefined()
  await ui.press({ key: 'tab-pano' })
  await ui.press({ key: 'card-T100' })
  expect(await ui.find({ type: 'Text', text: /Açık worktree yok/ })).toBeDefined()
  await ui.unmount()
  const targets = ['T12', 'T100', 'T1000'].map(id => ({ id, isArchived: false, isMerged: false, status: 'in_review', pr: '#5', statePr: '#5' }))
  expect(ciHooks.ciTargets(targets as never, null, { owner: 'o', name: 'n' }).map(t => t.id)).toEqual(['T100', 'T1000'])
})

test('scan 16: /delix-board kart T1000 opens that card', async ($, on) => {
  world(on, {
    [`${ROOT}/docs/delix/STATE.json`]: JSON.stringify({ cards: { T100: { status: 'open', tier: 1 }, T1000: { status: 'open', tier: 1 } } }),
    [`${ROOT}/docs/delix/tasks/T1000-long.md`]: '# T1000 — Long id\n',
  })
  await $.session.start({ cwd: ROOT, surface: 'desktop', isInteractive: true })
  await $.command.run({ command: 'delix-board', args: 'kart T1000' })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  expect(await ui.find({ type: 'Text', text: /Long id/ })).toBeDefined()
  await ui.unmount()
})
