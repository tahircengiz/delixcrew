// Spec H REQ-7: the runs a session shares with the other sessions of its project through the plugin store.
// Pure: no I/O; wait.ts writes what sharedEntry builds, register.tsx reads with readShared and sweeps with isSweepable.

import type { Run, ShareCtx, SharedEntry, SharedRun } from '../types'
import { DEFAULT_PATTERNS } from './parse'

export const SHARE_PREFIX = 'runs-1:'
export const HEARTBEAT_MS = 20_000
export const STALE_MS = 60_000
export const SWEEP_MS = 3_600_000
export const SKEW_MS = 60_000
export const MAX_RUNS = 5
export const MAX_ENTRIES = 10
export const MAX_READS = 20
export const MAX_DELETES = 64
/** An extraPatterns label is the matched command text itself (parse.ts:795), so it is never shared. */
export const CUSTOM_LABEL = 'özel desen'
/** The one debug line a store error leaves: a fixed class, never a key, a value or an error text. */
export const STORE_LOG = 'delix-board: shared runs failed: store'

const LABELS = new Set(DEFAULT_PATTERNS.map(p => p.label))
const CARD_RE = /^T\d{3,}$/
const NAME_RE = /^[A-Za-z0-9._-]{1,40}$/

const isPlain = (v: unknown): v is Record<string, unknown> =>
  typeof v === 'object' && v !== null && !Array.isArray(v) && Object.getPrototypeOf(v) === Object.prototype
const isCount = (n: unknown): n is number => typeof n === 'number' && Number.isFinite(n) && n >= 0

/** The value this session publishes: its first 5 running Bash runs, listed fields only; null when none runs. */
export function sharedEntry(runs: Run[], ctx: ShareCtx, now: number): SharedEntry | null {
  const running = runs.filter(r => r.kind === 'bash' && r.status === 'running').slice(0, MAX_RUNS)
  if (running.length === 0) return null
  return {
    v: 1,
    project: ctx.project,
    where: ctx.where,
    at: now,
    runs: running.map(r => ({
      label: LABELS.has(r.label) ? r.label : CUSTOM_LABEL,
      startedAt: r.startedAt,
      pass: r.pass,
      fail: r.fail,
      expectedMs: r.expectedMs !== null && r.expectedMs > 0 ? r.expectedMs : null,
    })),
  }
}

/** Another session's entry, rebuilt field by field from untrusted JSON; null when anything is off. Never throws. */
export function readShared(key: string, value: unknown, ctx: ShareCtx, now: number): SharedEntry | null {
  try {
    if (!isPlain(value) || value.v !== 1 || value.project !== ctx.project || key === ctx.key) return null
    const { where, at, runs } = value
    if (typeof where !== 'string' || !Array.isArray(runs) || typeof at !== 'number' || !Number.isFinite(at)) return null
    if (now - at < 0 || now - at >= STALE_MS) return null
    const kept: SharedRun[] = []
    for (const run of runs.slice(0, MAX_RUNS)) {
      if (!isPlain(run)) continue
      const { label, startedAt, pass, fail, expectedMs } = run
      if (typeof label !== 'string' || !(LABELS.has(label) || label === CUSTOM_LABEL)) continue
      if (!isCount(startedAt) || !isCount(pass) || !isCount(fail)) continue
      const expected = expectedMs === null ? null : typeof expectedMs === 'number' && Number.isFinite(expectedMs) && expectedMs > 0 ? expectedMs : undefined
      if (expected === undefined) continue
      kept.push({ label, startedAt, pass, fail, expectedMs: expected })
    }
    if (kept.length === 0) return null
    return { v: 1, project: ctx.project, where: CARD_RE.test(where) || NAME_RE.test(where) ? where : '?', at, runs: kept }
  } catch {
    return null
  }
}

/** A leftover key the start-up sweep may delete: not a plain object, no finite `at`, an hour old, or a minute ahead. */
export function isSweepable(value: unknown, now: number): boolean {
  if (!isPlain(value)) return true
  const at = value.at
  if (typeof at !== 'number' || !Number.isFinite(at)) return true
  return now - at >= SWEEP_MS || at - now > SKEW_MS
}
