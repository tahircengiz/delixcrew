// Spec H REQ-3, REQ-4: the GitHub CI line. Pure: no I/O; data.ts reads the repository id with repoSlug,
// register.tsx runs `gh` with checksArgv and reads its output with parseChecks; views.tsx draws ciText.

import type { Card, CiRow, CiSummary, Slug } from '../types'
import { OPEN_STATUSES, cut } from './parse'

export const CI_ROUND_MS = 60_000
export const CI_MAX_PER_ROUND = 10
export const CI_RECHECK_MS = 300_000
export const CI_TIMEOUT_MS = 10_000
export const CI_MAX_BYTES = 1_048_576
export const MAX_FAILED = 5
/** K499: set over the host environment: no prompt, no update check, no colour, no debug output. */
export const CI_ENV: Readonly<Record<string, string>> = { GH_PROMPT_DISABLED: '1', GH_NO_UPDATE_NOTIFIER: '1', NO_COLOR: '1', GH_DEBUG: '0' }
/** REQ-3: the debug line's fixed prefix; only a class (`timeout`, `enoent`, `exit <k>`, `parse`) follows it. */
export const CI_LOG = 'delix-board: CI failed: '

const PREFIXES = ['https://github.com/', 'git@github.com:', 'ssh://git@github.com/']
const PART_RE = /^[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}$/
const PR_RE = /^#?(\d{1,7})$/
const DIGITS_RE = /^\d{1,7}$/
const CARD_RE = /^T\d{3,}$/

export type CiTarget = { id: string; pr: string }
export type CiKind = 'failed' | 'running' | 'passed' | 'unknown'

/** K507: owner and name from origin's URL in one of the three github.com forms, a trailing `.git` dropped; null otherwise. */
export function repoSlug(url: string): Slug | null {
  const prefix = PREFIXES.find(p => url.startsWith(p))
  if (prefix === undefined) return null
  const parts = url.slice(prefix.length).split('/')
  if (parts.length !== 2) return null
  const owner = parts[0] ?? ''
  const name = (parts[1] ?? '').replace(/\.git$/, '')
  return PART_RE.test(owner) && PART_RE.test(name) ? { owner, name } : null
}

/** REQ-3: the PR number as digits from `#n`, `n` or this repository's pull URL; null for anything else. */
export function prNumber(pr: string | number | null, slug: Slug): string | null {
  if (pr === null) return null
  const text = typeof pr === 'number' ? String(pr) : pr
  const short = PR_RE.exec(text)?.[1]
  if (short !== undefined) return short
  const url = `https://github.com/${slug.owner}/${slug.name}/pull/`
  const tail = text.startsWith(url) ? text.slice(url.length) : ''
  return DIGITS_RE.test(tail) ? tail : null
}

/**
 * REQ-3 scope (K503): open, not archived, not merged cards with a valid PR; only `selfCard` when set. Outside a card
 * session the PR comes from STATE alone (`statePr`); a card session may fall back to its report (`pr`).
 */
export function ciTargets(cards: Card[], selfCard: string | null, slug: Slug): CiTarget[] {
  const targets: CiTarget[] = []
  for (const c of cards) {
    if (!CARD_RE.test(c.id) || c.isArchived || c.isMerged || !OPEN_STATUSES.includes(c.status)) continue
    if (selfCard !== null && c.id !== selfCard) continue
    const pr = prNumber(selfCard === null ? c.statePr : c.pr, slug)
    if (pr !== null) targets.push({ id: c.id, pr })
  }
  return targets
}

/** K504: this round's targets: never asked, PR changed, last result pending, or asked 5 min ago or more; oldest first, at most 10. */
export function ciDue(targets: CiTarget[], rows: Record<string, CiRow>, now: number): CiTarget[] {
  const due: { t: CiTarget; at: number; i: number }[] = []
  targets.forEach((t, i) => {
    const row = rows[t.id]
    const at = row === undefined || row.pr !== t.pr ? 0 : row.at
    if (at === 0 || (row?.checks?.pending ?? 0) > 0 || now - at >= CI_RECHECK_MS) due.push({ t, at, i })
  })
  return due.sort((a, b) => a.at - b.at || a.i - b.i).slice(0, CI_MAX_PER_ROUND).map(d => d.t)
}

/** REQ-3: the one call, exactly; the host is explicit (K502, K507). */
export function checksArgv(n: string, slug: Slug): string[] {
  return ['gh', 'pr', 'checks', n, '-R', `github.com/${slug.owner}/${slug.name}`, '--json', 'name,bucket,workflow']
}

/** REQ-3: exits 0, 1 and 8 carry a JSON list; pass, pending, fail and cancel (as failed) are counted, other buckets left out; names through `cut` (REQ-4). */
export function parseChecks(stdout: string, exitCode: number): CiSummary | null {
  if (exitCode !== 0 && exitCode !== 1 && exitCode !== 8) return null
  let list: unknown
  try {
    list = JSON.parse(stdout)
  } catch {
    return null
  }
  if (!Array.isArray(list)) return null
  const sum: CiSummary = { pass: 0, fail: 0, pending: 0, failed: [] }
  for (const item of list) {
    if (typeof item !== 'object' || item === null) continue
    const { bucket, name } = item as { bucket?: unknown; name?: unknown }
    if (bucket === 'pass') sum.pass += 1
    else if (bucket === 'pending') sum.pending += 1
    else if (bucket === 'fail' || bucket === 'cancel') {
      sum.fail += 1
      if (sum.failed.length < MAX_FAILED) sum.failed.push(typeof name === 'string' ? cut(name, 40) : '?')
    }
  }
  return sum
}

export function ciKind(checks: CiSummary | null): CiKind {
  return checks === null ? 'unknown' : checks.fail > 0 ? 'failed' : checks.pending > 0 ? 'running' : 'passed'
}

/** REQ-3, REQ-4: a card's CI line: fixed words, numbers, and names already through `cut`. */
export function ciText(id: string, checks: CiSummary | null): string {
  if (checks === null) return `${id} · CI ?`
  const total = checks.pass + checks.fail + checks.pending
  if (checks.fail > 0) return `${id} · CI kaldı: ${checks.failed[0] ?? '?'}`
  if (checks.pending > 0) return `${id} · CI ${checks.pass}/${total} · ${checks.pending} sürüyor`
  return `${id} · CI geçti (${checks.pass}/${total})`
}

/** REQ-4: one toast when a PR's result goes from holding pending to not; null otherwise. */
export function ciToast(id: string, before: CiSummary | null | undefined, after: CiSummary | null): string | null {
  if (!before || before.pending === 0 || after === null || after.pending > 0) return null
  return after.fail > 0 ? `delix · ${id} CI kaldı: ${after.failed[0] ?? '?'}` : `delix · ${id} CI geçti (${after.pass}/${after.pass})`
}

/**
 * I055 (REQ-4): the row a round's answer leaves, and its toast. A failed round (null) still shows `CI ?` but keeps the
 * newest answer read before it in `last`, so pending, failed rounds, then a result give the one toast; a new PR starts empty.
 */
export function ciNext(t: CiTarget, row: CiRow | undefined, checks: CiSummary | null, now: number): { row: CiRow; toast: string | null } {
  const before = row !== undefined && row.pr === t.pr ? (row.checks ?? row.last ?? null) : null
  const next: CiRow = checks === null && before !== null ? { pr: t.pr, at: now, checks, last: before } : { pr: t.pr, at: now, checks }
  return { row: next, toast: ciToast(t.id, before, checks) }
}

/** The class of a rejected gh call: `enoent` when gh is not found, else `timeout`; never throws. */
export function rejectClass(error: unknown): 'enoent' | 'timeout' {
  try {
    if (typeof error !== 'object' || error === null) return 'timeout'
    const { code, message } = error as { code?: unknown; message?: unknown }
    return code === 'ENOENT' || (typeof message === 'string' && message.includes('ENOENT')) ? 'enoent' : 'timeout'
  } catch {
    return 'timeout'
  }
}
