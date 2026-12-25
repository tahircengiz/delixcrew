// delix-board: a live board for delix beside the chat. Read-only: it reads the
// project's docs/delix files and follows the session's long runs; it never
// changes a tool call. Starts when someone can see it: the REPL, or a surface
// attaching (the desktop app runs over the SDK); a plain `claude -p` run starts nothing.

import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register, UiOpenResult } from 'claude-code'

import type { CiRow, CiSummary, Run, ShareCtx, SharedEntry, Slug, Snapshot, View } from '../types'
import { CI_ENV, CI_LOG, CI_MAX_BYTES, CI_ROUND_MS, CI_TIMEOUT_MS, checksArgv, ciDue, ciNext, ciTargets, parseChecks, rejectClass } from './ci'
import { basename, findTop, newCache, readSnapshot, utf8Bytes } from './data'
import { makeKit } from './gfx'
import { backgroundOutputPath, cut, matchCommand } from './parse'
import { MAX_DELETES, MAX_ENTRIES, MAX_READS, SHARE_PREFIX, STORE_LOG, isSweepable, readShared } from './share'
import { band, defaultView, pane, PANE, VIEWS, type Ctx } from './views'
import { endShared, expected, finishRun, followGates, onAppended, patchRun, pollRuns, publishRuns, startRun } from './wait'

// The board's values; the same atoms in each file that reads them, as the module scan requires.
const snapshotAtom = atom({ plugin: 'delix-board', key: 'snapshot' } as const, null, { shape: 'snapshot-8' })
const runsAtom = atom({ plugin: 'delix-board', key: 'runs' } as const, [], { shape: 'runs-1' })
const viewAtom = atom({ plugin: 'delix-board', key: 'view' } as const, 'pano')
const selectedAtom = atom({ plugin: 'delix-board', key: 'selected' } as const, null)
const nowAtom = atom({ plugin: 'delix-board', key: 'now' } as const, 0)
const gatesAtom = atom({ plugin: 'delix-board', key: 'gates' } as const, {}, { shape: 'gates-1' })
const shareAtom = atom({ plugin: 'delix-board', key: 'share' } as const, null, { shape: 'share-1' })
const othersAtom = atom({ plugin: 'delix-board', key: 'others' } as const, [], { shape: 'others-1' })
const ciAtom = atom({ plugin: 'delix-board', key: 'ci' } as const, {}, { shape: 'ci-1' })

const ARG_VIEWS: Record<string, View> = { pano: 'pano', bekleme: 'bekleme', kart: 'kart', olcum: 'olcum', 'ölçüm': 'olcum', ozet: 'ozet', 'özet': 'ozet' }

type Runtime = { isActive: boolean; top: string | null; isRefreshing: boolean; cache: ReturnType<typeof newCache>; extra: string[]; isCiOn: boolean; isCiBusy: boolean; isRenderOwed: boolean }

const rt: Runtime = { isActive: false, top: null, isRefreshing: false, cache: newCache(), extra: [], isCiOn: false, isCiBusy: false, isRenderOwed: false }

async function refresh($: EngineInterface) {
  if (rt.top === null || rt.isRefreshing) return
  rt.isRefreshing = true
  try {
    const now = await $.clock.now()
    const next = await readSnapshot($, rt.top, rt.cache, now, rt.isCiOn)
    await followGates($, next, now)
    const prev = await read($, snapshotAtom)
    if (JSON.stringify(prev) !== JSON.stringify(next)) await update($, snapshotAtom, () => next)
    await lookShared($, rt.top, next, now)
  } catch (error) {
    $.ui.log(`delix-board: refresh failed: ${String(error)}`, { to: 'debug' })
  } finally {
    rt.isRefreshing = false
  }
}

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
      const step = ciNext(t, rows[t.id], checks, now)
      if (step.toast !== null) $.ui.toast(step.toast)
      rows[t.id] = step.row
      await update($, ciAtom, () => ({ ...rows }))
    }
  } catch {
    // A state error ends the round quietly (REQ-4: nothing but the fixed classes reaches the debug log).
  } finally {
    rt.isCiBusy = false
  }
}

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

/** Spec K REQ-2: the scope's view (and the card session's own card); only activation and the bare command call it, never refresh (K752). */
async function applyDefaultView($: EngineInterface) {
  const d = defaultView(await read($, snapshotAtom))
  await update($, viewAtom, () => d.view)
  if (d.selected !== null) await update($, selectedAtom, () => d.selected)
}

/** Starts the board once: the session's checkout, refresh and run timers, the pane in a delix project. */
async function activate($: EngineInterface, cwd: string) {
  if (rt.isActive) return
  rt.isActive = true
  rt.top = await findTop($, cwd)
  await refresh($)
  await applyDefaultView($)
  $.clock.every(4000, () => refresh($))
  $.clock.every(2000, () => pollRuns($).catch(() => undefined).then(() => publishRuns($, false)))
  void sweepShared($)
  if (rt.isCiOn) $.clock.every(CI_ROUND_MS, () => ciRound($))
  if ((await read($, snapshotAtom))?.isDelix) void openPane($)
}

async function context($: EngineInterface, k: Ctx['k']): Promise<Ctx> {
  return {
    k,
    snap: await read($, snapshotAtom),
    runs: await read($, runsAtom),
    view: await read($, viewAtom),
    selected: await read($, selectedAtom),
    now: await read($, nowAtom),
    gates: await read($, gatesAtom),
    others: await read($, othersAtom),
    ci: await read($, ciAtom),
  }
}

export const register: Register = (on, options) => {
  rt.isActive = false
  rt.extra = String(options.extraPatterns ?? '')
    .split(',')
    .map(s => s.trim())
    .filter(Boolean)
  // Spec H REQ-3 (K508): read once; only `true` turns the CI line on, and a change applies after a restart.
  rt.isCiOn = options.githubChecks === true
  rt.isCiBusy = false
  rt.isRenderOwed = false

  on('session.start', async ($, e, next) => {
    const started = await next(e)
    await $.command.register({
      name: 'delix-board',
      description: 'Open the delix board pane (pano, bekleme, kart <Tnnn>, olcum, ozet)',
    })
    if (e.isInteractive || (await $.session.surfaces()).length > 0) await activate($, e.cwd)
    return started
  })

  on('session.attach', async ($, e, next) => {
    const attached = await next(e)
    await activate($, await $.session.cwd())
    return attached
  }).catch(($, e, next) => next(e))

  on('command.run', { command: 'delix-board' }, async ($, e) => {
    const [arg, card] = e.args.trim().toLowerCase().split(/\s+/)
    const chosen = arg ? ARG_VIEWS[arg] : undefined
    if (chosen) await update($, viewAtom, () => chosen)
    if (card && /^t\d{3,}$/.test(card)) await update($, selectedAtom, () => card.toUpperCase())
    await refresh($)
    if (e.args.trim() === '') await applyDefaultView($)
    const view = await read($, viewAtom)
    const opened = await openPane($)
    if (opened === null) return { text: `delix panosu açılamadı; nedeni debug log'da.` }
    return {
      text: opened.isPlaced
        ? `delix panosu açıldı (${VIEWS.find(v => v.id === view)?.label ?? 'Pano'}).`
        : `delix panosu açık ama bu yüzeyde çizilmedi: ${cut(opened.reason, 200)}`,
    }
  })

  on('tool.call', { tool: 'Bash' }, async ($, e, next) => {
    if (!rt.isActive) return next(e)
    const label = matchCommand(e.command, rt.extra)
    if (label === null) return next(e)
    let id: string | null = null
    try {
      const startedAt = await $.clock.now()
      id = e.tool_use_id ?? `run-${startedAt}`
      const run: Run = {
        id,
        kind: 'bash',
        label,
        command: e.command,
        startedAt,
        endedAt: null,
        status: 'running',
        isBackground: e.run_in_background === true,
        taskId: null,
        agentId: null,
        outputPath: null,
        outputSize: 0,
        lastGrowthAt: startedAt,
        suites: 0,
        pass: 0,
        fail: 0,
        tail: [],
        ...(await expected($, label)),
      }
      await startRun($, run)
    } catch {
      id = null
    }
    const ran = await next(e)
    if (id === null) return ran
    try {
      if (ran.deny !== undefined) {
        await update($, runsAtom, list => list.filter(r => r.id !== id))
        await publishRuns($, true)
      } else if (ran.isError !== true && ran.result.backgroundTaskId) {
        await patchRun($, id, {
          isBackground: true,
          taskId: ran.result.backgroundTaskId,
          outputPath: backgroundOutputPath(ran.text ?? '') ?? ran.result.backgroundOutputPath ?? null,
        })
      } else {
        const output = ran.isError === true ? (ran.text ?? '') : `${ran.result.stdout}\n${ran.result.stderr}`
        await finishRun($, id, ran.isError === true ? 'failed' : 'passed', output)
      }
    } catch (error) {
      $.ui.log(`delix-board: run bookkeeping failed: ${String(error)}`, { to: 'debug' })
    }
    return ran
  }).catch(($, e, next) => next(e))

  on('tool.call', { tool: 'Agent' }, async ($, e, next) => {
    const type = e.subagent_type ?? ''
    if (!rt.isActive || !type.startsWith('delixcrew:')) return next(e)
    let id: string | null = null
    try {
      const startedAt = await $.clock.now()
      id = e.tool_use_id ?? `agent-${startedAt}`
      await startRun($, {
        id,
        kind: 'agent',
        label: type,
        command: e.description,
        startedAt,
        endedAt: null,
        status: 'running',
        isBackground: false,
        taskId: null,
        agentId: null,
        outputPath: null,
        outputSize: 0,
        lastGrowthAt: startedAt,
        suites: 0,
        pass: 0,
        fail: 0,
        tail: [],
        expectedMs: null,
        expectedSuites: null,
        expectedChecks: null,
      })
    } catch {
      id = null
    }
    const ran = await next(e)
    if (id === null) return ran
    try {
      if (ran.deny !== undefined) {
        await update($, runsAtom, list => list.filter(r => r.id !== id))
      } else if (ran.isError !== true && 'status' in ran.result && ran.result.status === 'async_launched') {
        await patchRun($, id, { isBackground: true, agentId: ran.result.agentId })
      } else {
        await finishRun($, id, ran.isError === true ? 'failed' : 'passed', null)
      }
    } catch (error) {
      $.ui.log(`delix-board: agent bookkeeping failed: ${String(error)}`, { to: 'debug' })
    }
    return ran
  }).catch(($, e, next) => next(e))

  on('session.append', async ($, e, next) => {
    if (rt.isActive) await onAppended($, e.origin.kind, e.message.content).catch(() => undefined)
    return next(e)
  }).catch(($, e, next) => next(e))

  on('session.end', async ($, e, next) => {
    if (rt.isActive) await endShared($, e.sessionId).catch(() => undefined)
    return next(e)
  }).catch(($, e, next) => next(e))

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

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (!rt.isActive || e.props.hasSurvey) return next(e)
    const k = makeKit($, e, e.props.bodyColumns)
    const tree = band(await context($, k), () => openPane($))
    return tree ?? next(e)
  })
}
