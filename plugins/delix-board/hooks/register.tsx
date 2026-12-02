// delix-board: a live board for delix beside the chat. Read-only: it reads the
// project's docs/delix files and follows the session's long runs; it never
// changes a tool call. Starts when someone can see it: the REPL, or a surface
// attaching (the desktop app runs over the SDK); a plain `claude -p` run starts nothing.

import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { Run, ShareCtx, SharedEntry, Snapshot, View } from '../types'
import { basename, findTop, newCache, readSnapshot } from './data'
import { makeKit } from './gfx'
import { backgroundOutputPath, matchCommand } from './parse'
import { MAX_DELETES, MAX_ENTRIES, MAX_READS, SHARE_PREFIX, STORE_LOG, isSweepable, readShared } from './share'
import { band, pane, PANE, VIEWS, type Ctx } from './views'
import { endShared, expected, finishRun, followGates, onAppended, patchRun, pollRuns, publishRuns, startRun } from './wait'

// The board's values; the same atoms in each file that reads them, as the module scan requires.
const snapshotAtom = atom({ plugin: 'delix-board', key: 'snapshot' } as const, null, { shape: 'snapshot-6' })
const runsAtom = atom({ plugin: 'delix-board', key: 'runs' } as const, [], { shape: 'runs-1' })
const viewAtom = atom({ plugin: 'delix-board', key: 'view' } as const, 'pano')
const selectedAtom = atom({ plugin: 'delix-board', key: 'selected' } as const, null)
const nowAtom = atom({ plugin: 'delix-board', key: 'now' } as const, 0)
const gatesAtom = atom({ plugin: 'delix-board', key: 'gates' } as const, {}, { shape: 'gates-1' })
const shareAtom = atom({ plugin: 'delix-board', key: 'share' } as const, null, { shape: 'share-1' })
const othersAtom = atom({ plugin: 'delix-board', key: 'others' } as const, [], { shape: 'others-1' })

const ARG_VIEWS: Record<string, View> = { pano: 'pano', bekleme: 'bekleme', kart: 'kart', olcum: 'olcum', 'ölçüm': 'olcum' }

type Runtime = { isActive: boolean; top: string | null; isRefreshing: boolean; cache: ReturnType<typeof newCache>; extra: string[] }

const rt: Runtime = { isActive: false, top: null, isRefreshing: false, cache: newCache(), extra: [] }

async function refresh($: EngineInterface) {
  if (rt.top === null || rt.isRefreshing) return
  rt.isRefreshing = true
  try {
    const now = await $.clock.now()
    const next = await readSnapshot($, rt.top, rt.cache, now)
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

function openPane($: EngineInterface) {
  return $.ui.open({ id: PANE, title: 'delix' })
}

/** Starts the board once: the session's checkout, refresh and run timers, the pane in a delix project. */
async function activate($: EngineInterface, cwd: string) {
  if (rt.isActive) return
  rt.isActive = true
  rt.top = await findTop($, cwd)
  await refresh($)
  $.clock.every(4000, () => refresh($))
  $.clock.every(2000, () => pollRuns($).catch(() => undefined).then(() => publishRuns($, false)))
  void sweepShared($)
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
  }
}

export const register: Register = (on, options) => {
  rt.isActive = false
  rt.extra = String(options.extraPatterns ?? '')
    .split(',')
    .map(s => s.trim())
    .filter(Boolean)

  on('session.start', async ($, e, next) => {
    const started = await next(e)
    await $.command.register({
      name: 'delix-board',
      description: 'Open the delix board pane (pano, bekleme, kart <Tnnn>, olcum)',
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
    if (card && /^t\d{3}$/.test(card)) await update($, selectedAtom, () => card.toUpperCase())
    await refresh($)
    const opened = await openPane($)
    return {
      text: opened.isPlaced
        ? `delix panosu açıldı (${VIEWS.find(v => v.id === (chosen ?? 'pano'))?.label ?? 'Pano'}).`
        : 'delix panosu bu yüzeyde açılamadı.',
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

  on('ui.render', { component: 'Pane', requestId: 'delix-board' }, async ($, e) => {
    const k = makeKit($, e, e.props.bodyColumns)
    return pane($, await context($, k))
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (!rt.isActive || e.props.hasSurvey) return next(e)
    const k = makeKit($, e, e.props.bodyColumns)
    const tree = band(await context($, k), () => openPane($))
    return tree ?? next(e)
  })
}
