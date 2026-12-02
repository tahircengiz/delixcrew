// The local Stop gate (Spec H REQ-1, REQ-2): its state from `.delix/test-result.txt`
// as the delixcrew Stop gate writes it, and its track across looks. Pure: no I/O.
//
// The file (scripts/stop_gate.py): one block per command, `$ <c>\n<output>\n[exit <rc>]\n\n`
// or `$ <c>\n[timeout]\n\n`; when the commands are not approved, the whole file is
// `[not run: commands not approved, hash <12 hex>]\n`. The line is informational (K490).

import type { GateKind, GateState, GateTrack } from '../types'

export const MAX_COMMANDS = 20

const DEFAULT_COMMAND = 'pytest -q'
const EXIT_RE = /^\[exit -?\d{1,9}\]$/

const isPlainObject = (v: unknown): v is Record<string, unknown> => typeof v === 'object' && v !== null && !Array.isArray(v)

/** The gate's commands from a parsed delix.json, like `stop_commands` (D2): `test_command` or `pytest -q`, then `extra_checks` when every one is a string; at most 20. */
export function commandList(json: unknown): string[] {
  if (!isPlainObject(json)) return [DEFAULT_COMMAND]
  const test = typeof json.test_command === 'string' && json.test_command !== '' ? json.test_command : DEFAULT_COMMAND
  const extra = json.extra_checks
  const checks = Array.isArray(extra) && extra.every(c => typeof c === 'string') ? (extra as string[]) : []
  return [test, ...checks].slice(0, MAX_COMMANDS)
}

/** L: how long an unfinished gate may stay unchanged before it counts as stalled; the command timeout (540 s each) capped by the hook timeout (600 s), plus 60 s. */
export function gateLimitMs(n: number): number {
  return (Math.min(540 * n, 600) + 60) * 1000
}

/** The last non-empty line of `text` in [start, end): trailing newlines stripped by a loop, then one `lastIndexOf` (linear, no regex over the text). */
function lastLine(text: string, start: number, end: number): string {
  let e = end
  while (e > start && text.charCodeAt(e - 1) === 10) e -= 1
  if (e <= start) return ''
  const nl = text.lastIndexOf('\n', e - 1)
  return text.slice(Math.max(nl + 1, start), e)
}

/** The gate's state (D3, K506): finished blocks counted from the first; a block ends only at the next command's header, the last one only at `[exit n]` or `[timeout]` and a blank line at EOF. */
export function gateState(text: string | null, size: number, mtimeMs: number, now: number, commands: string[]): GateState {
  if (text === null) return { state: 'none', blocks: 0, size, mtimeMs }
  const list = (commands.length === 0 ? [DEFAULT_COMMAND] : commands).slice(0, MAX_COMMANDS)
  // A command with a line break would make the header search quadratic (T074.R1): no state for it.
  if (list.some(c => c.includes('\n'))) return { state: 'none', blocks: 0, size, mtimeMs }
  const n = list.length
  const header = (k: number) => `$ ${list[k]}\n`
  const results: string[] = []
  if (text.startsWith(header(0))) {
    let pos = 0
    for (let k = 0; k < n; k++) {
      const body = pos + header(k).length
      if (k < n - 1) {
        const at = text.indexOf('\n' + header(k + 1), body - 1)
        if (at < 0) break
        results.push(lastLine(text, pos, at))
        pos = at + 1
      } else {
        const last = lastLine(text, body, text.length)
        const isEnd = last === '[timeout]' || (last.length <= 20 && EXIT_RE.test(last))
        if (isEnd && text.endsWith(last + '\n\n')) results.push(last)
      }
    }
  }
  const blocks = results.length
  // K520: an mtime more than 60 s in the future is not a running gate (the same 60 s as share.ts SKEW_MS).
  const age = now - mtimeMs
  const state: GateKind = text.startsWith('[not run:')
    ? 'notRun'
    : blocks === n
      ? results.every(r => r === '[exit 0]')
        ? 'passed'
        : 'failed'
      : age >= -60_000 && age < gateLimitMs(n)
        ? 'running'
        : 'stalled'
  return { state, blocks, size, mtimeMs }
}

/** One look's step (D4, K505): the start only from a 0-byte file's mtime, kept while it runs; `ended` when a gate seen running passes, fails or stalls, its duration up to the file's last write (D6). */
export function stepGate(
  prev: GateTrack | undefined,
  gate: GateState,
): { track: GateTrack; ended: { state: 'passed' | 'failed' | 'stalled'; ms: number | null } | null } {
  const wasRunning = prev?.state === 'running'
  if (gate.state === 'running') {
    const startedAt = gate.size === 0 ? gate.mtimeMs : wasRunning ? (prev?.startedAt ?? null) : null
    return { track: { state: 'running', startedAt, expectedMs: wasRunning ? (prev?.expectedMs ?? null) : null }, ended: null }
  }
  const track: GateTrack = { state: gate.state, startedAt: null, expectedMs: null }
  if (!wasRunning || (gate.state !== 'passed' && gate.state !== 'failed' && gate.state !== 'stalled')) return { track, ended: null }
  const start = prev?.startedAt ?? null
  return { track, ended: { state: gate.state, ms: start === null ? null : gate.mtimeMs - start } }
}
