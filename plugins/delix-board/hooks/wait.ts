// Long runs the session waits on: a Bash command matching a wait pattern, or a
// delixcrew:* subagent. A foreground call is followed through its `next`; a
// background one through its output file and the task notification.

import { atom, read, update } from 'claude-code'
import type { EngineInterface } from 'claude-code'

import type { GateTrack, Run, RunStatus, Snapshot } from '../types'
import { formatDuration, notificationStatus, runProgress } from './parse'
import { stepGate } from './gate'
import { HEARTBEAT_MS, SHARE_PREFIX, STORE_LOG, sharedEntry } from './share'

// The board's values; the same atoms in each file that reads them, as the module scan requires.
const runsAtom = atom({ plugin: 'delix-board', key: 'runs' } as const, [], { shape: 'runs-1' })
const nowAtom = atom({ plugin: 'delix-board', key: 'now' } as const, 0)
const gatesAtom = atom({ plugin: 'delix-board', key: 'gates' } as const, {}, { shape: 'gates-1' })
const shareAtom = atom({ plugin: 'delix-board', key: 'share' } as const, null, { shape: 'share-1' })

type History = Record<string, { durationMs: number; suites: number; checks: number }>

const HISTORY_KEY = 'history-1'
const SILENT_MS = 15 * 60_000
const KEEP = 20

/** Spec H REQ-7: the key this module last wrote and when; publishRuns and endShared read it. */
let written: { key: string; at: number } | null = null

export async function expected($: EngineInterface, label: string) {
  const history = ((await $.store.get(HISTORY_KEY).catch(() => undefined)) ?? {}) as History
  const h = history[label]
  return { expectedMs: h?.durationMs ?? null, expectedSuites: h?.suites || null, expectedChecks: h?.checks || null }
}

export async function startRun($: EngineInterface, run: Run) {
  await update($, runsAtom, list => [run, ...list.filter(r => r.id !== run.id)].slice(0, KEEP))
  await update($, nowAtom, () => run.startedAt)
  await statusLine($)
  await publishRuns($, true)
}

export async function patchRun($: EngineInterface, id: string, patch: Partial<Run>) {
  await update($, runsAtom, list => list.map(r => (r.id === id ? { ...r, ...patch } : r)))
}

/** Closes a run: its final counts, a toast, the history a later run's estimate reads. */
export async function finishRun($: EngineInterface, id: string, status: RunStatus, output: string | null) {
  const list = await read($, runsAtom)
  const run = list.find(r => r.id === id)
  if (!run || run.status !== 'running') return
  const endedAt = await $.clock.now()
  const progress = output === null ? null : runProgress(output)
  const counts = progress ?? { suites: run.suites, pass: run.pass, fail: run.fail, tail: run.tail }
  const final: RunStatus = status === 'passed' && counts.fail > 0 ? 'failed' : status
  await patchRun($, id, { ...counts, endedAt, status: final })
  const took = formatDuration(endedAt - run.startedAt)
  const tally = counts.pass + counts.fail > 0 ? `${counts.pass} GEÇTİ / ${counts.fail} KALDI · ` : ''
  const head = final === 'passed' ? `${run.label} bitti` : final === 'silent' ? `${run.label} sessiz` : `${run.label} başarısız`
  $.ui.toast(`delix · ${head}: ${tally}${took}`)
  if (final === 'passed' && run.kind === 'bash') {
    const history = await $.store.get(HISTORY_KEY).then(v => (v ?? {}) as History, () => null)
    if (history !== null) {
      history[run.label] = { durationMs: endedAt - run.startedAt, suites: counts.suites, checks: counts.pass + counts.fail }
      await $.store.set(HISTORY_KEY, history).catch(() => undefined)
    }
  }
  await statusLine($)
  await publishRuns($, true)
}

/** The status line while something runs; cleared when nothing does. */
export async function statusLine($: EngineInterface) {
  const list = await read($, runsAtom)
  const running = list.filter(r => r.status === 'running')
  const first = running[0]
  if (!first) {
    $.ui.status(undefined)
    return
  }
  const t = await $.clock.now()
  const m = Math.floor((t - first.startedAt) / 60_000)
  const s = Math.floor(((t - first.startedAt) % 60_000) / 1000)
  const checks = first.pass + first.fail
  const count = checks > 0 ? ` · ${checks}${first.expectedChecks ? `/${first.expectedChecks}` : ''}` : ''
  const more = running.length > 1 ? ` · +${running.length - 1}` : ''
  $.ui.status(`delix · ${first.label} ${m}:${String(s).padStart(2, '0')}${count}${more}`)
}

/** One poll: background output files grow, agents end, silence is marked. */
export async function pollRuns($: EngineInterface) {
  const list = await read($, runsAtom)
  const running = list.filter(r => r.status === 'running')
  if (running.length === 0) return
  const t = await $.clock.now()
  await update($, nowAtom, () => t)
  let agents: { id: string; status: string }[] | null = null
  for (const run of running) {
    if (run.kind === 'agent' && run.isBackground && run.agentId) {
      agents ??= await $.agent.list().catch(() => [])
      const agent = agents.find(a => a.id === run.agentId)
      if (!agent || ['completed', 'failed', 'killed'].includes(agent.status)) {
        await finishRun($, run.id, agent?.status === 'completed' || !agent ? 'passed' : 'failed', null)
      }
      continue
    }
    if (!run.isBackground || !run.outputPath) continue
    const stat = await $.fs.stat(run.outputPath).catch(() => undefined)
    if (stat && stat.size !== run.outputSize) {
      const text = await $.fs.read(run.outputPath).catch(() => undefined)
      if (typeof text === 'string') {
        await patchRun($, run.id, { ...runProgress(text), outputSize: stat.size, lastGrowthAt: t })
      }
    } else if (t - run.lastGrowthAt > SILENT_MS) {
      await finishRun($, run.id, 'silent', null)
    }
  }
  await statusLine($)
}

/** A row the session appends: the task notification of a background run ends it. */
export async function onAppended($: EngineInterface, originKind: string, content: unknown) {
  const list = await read($, runsAtom)
  const waiting = list.filter(r => r.status === 'running' && r.isBackground && r.taskId)
  if (waiting.length === 0) return
  const text = JSON.stringify(content)
  if (originKind !== 'task-notification' && !text.includes('task-notification')) return
  for (const run of waiting) {
    const status = notificationStatus(text, run.taskId ?? '')
    if (status === null) continue
    const output = run.outputPath ? await $.fs.read(run.outputPath).catch(() => undefined) : undefined
    await finishRun($, run.id, status === 'completed' ? 'passed' : 'failed', typeof output === 'string' ? output : null)
  }
}

const GATE_WORD = { passed: 'geçti', failed: 'kaldı', stalled: 'yarım kaldı' } as const

/**
 * One look at the local gates (Spec H REQ-2, D4, D5, D7): every card with a gate is tracked; a gate seen running
 * that ends sends one toast, failed and stalled before passed, and a passed one with a known start writes the
 * `stop-gate:<id>` history. Toasts and history follow `selfCard` when the session is a card worktree's (K495).
 */
export async function followGates($: EngineInterface, snap: Snapshot, now: number) {
  const prev = await read($, gatesAtom)
  const next: Record<string, GateTrack> = {}
  const ended: { id: string; state: 'passed' | 'failed' | 'stalled'; ms: number | null }[] = []
  for (const card of snap.cards) {
    if (card.gate === null) continue
    const was = prev[card.id]
    const step = stepGate(was, card.gate)
    next[card.id] = step.track.state === 'running' && was?.state !== 'running'
      ? { ...step.track, expectedMs: (await expected($, `stop-gate:${card.id}`)).expectedMs }
      : step.track
    if (step.ended && (snap.selfCard === null || card.id === snap.selfCard)) ended.push({ id: card.id, ...step.ended })
  }
  if (JSON.stringify(prev) !== JSON.stringify(next)) await update($, gatesAtom, () => next)
  if (Object.values(next).some(t => t.state === 'running')) await update($, nowAtom, () => now)
  ended.sort((a, b) => Number(a.state === 'passed') - Number(b.state === 'passed'))
  for (const e of ended) {
    $.ui.toast(`delix · ${e.id} yerel kapı ${GATE_WORD[e.state]}${e.ms === null ? '' : ` · ${formatDuration(e.ms)}`}`)
    if (e.state === 'passed' && e.ms !== null) {
      const history = await $.store.get(HISTORY_KEY).then(v => (v ?? {}) as History, () => null)
      if (history !== null) {
        history[`stop-gate:${e.id}`] = { durationMs: e.ms, suites: 0, checks: 0 }
        await $.store.set(HISTORY_KEY, history).catch(() => undefined)
      }
    }
  }
}

/**
 * Spec H REQ-7: the session's running Bash runs under its own `runs-1:<session id>` key: written at a run's start
 * and end (`force`) and every 20 s while one runs, deleted when none does; a store error is swallowed.
 */
export async function publishRuns($: EngineInterface, force: boolean) {
  try {
    const ctx = await read($, shareAtom)
    const now = await $.clock.now()
    const entry = ctx === null ? null : sharedEntry(await read($, runsAtom), ctx, now)
    if (written !== null && (entry === null || ctx === null || written.key !== ctx.key)) {
      await $.store.delete(written.key)
      written = null
    }
    if (entry === null || ctx === null) return
    if (!force && written !== null && now - written.at < HEARTBEAT_MS) return
    await $.store.set(ctx.key, entry)
    written = { key: ctx.key, at: now }
  } catch {
    $.ui.log(STORE_LOG, { to: 'debug' })
  }
}

/** Spec H REQ-7: `session.end` (`/clear` too): the ending session's key goes, and the next refresh keys the new id. */
export async function endShared($: EngineInterface, sessionId: string) {
  const key = `${SHARE_PREFIX}${sessionId}`
  if (written?.key === key) written = null
  await update($, shareAtom, () => null)
  await $.store.delete(key)
}
