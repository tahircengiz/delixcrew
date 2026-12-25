// The four views of the pane (Pano, Bekleme, Kart, Ölçüm), the band above the
// prompt and the empty state. Every view reads the same on every surface:
// numbers are written beside each graphic, which `gfx` draws per surface.

import { atom, update } from 'claude-code'
import type { EngineInterface, RenderElement } from 'claude-code'

import type { Card, CiRow, CiSummary, GateKind, GateTrack, Run, SharedEntry, Snapshot, View } from '../types'
import { ciKind, ciText, type CiKind } from './ci'
import { ACCENT, BAD, GOOD, MERGE, MUTED, STATUS_COLORS, WARN, severityTone, statusColor, verdictTone, type IconName, type Kit } from './gfx'
import { DEFAULT_PATTERNS, clock, cut, formatDuration, plain, trimSlashes, usd } from './parse'

// The board's values; the same atoms in each file that reads them, as the module scan requires.
const viewAtom = atom({ plugin: 'delix-board', key: 'view' } as const, 'pano')
const selectedAtom = atom({ plugin: 'delix-board', key: 'selected' } as const, null)

export const PANE = 'delix-board'

export const VIEWS: { id: View; label: string }[] = [
  { id: 'pano', label: 'Pano' },
  { id: 'bekleme', label: 'Bekleme' },
  { id: 'kart', label: 'Kart' },
  { id: 'olcum', label: 'Ölçüm' },
  { id: 'ozet', label: 'Özet' },
]

const STATUS_LABEL: Record<string, string> = {
  open: 'açık',
  in_progress: 'sürüyor',
  in_review: 'incelemede',
  fixing: 'düzeltiliyor',
  accepted: 'kabul',
  rejected: 'red',
  escalated: 'yükseltildi',
}

const GATE: Record<string, { icon: IconName; color: string; label: string }> = {
  lock: { icon: 'lock', color: WARN, label: 'Tier 3 onayı' },
  merge: { icon: 'merge', color: MERGE, label: 'merge' },
  escalated: { icon: 'alert', color: BAD, label: 'yükseltildi' },
  needs_context: { icon: 'alert', color: WARN, label: 'bağlam istiyor' },
  blocked: { icon: 'alert', color: BAD, label: 'tıkandı' },
}

const shortTime = (iso: string | null) => (iso ? iso.replace('T', ' ').replace(/:\d{2}(\.\d+)?([+-]\d{2}:\d{2}|Z)?$/, '') : '-')

/** Seconds since the epoch as `YYYY-MM-DD HH:MM UTC`. */
const utcMinute = (seconds: number) => `${new Date(seconds * 1000).toISOString().slice(0, 16).replace('T', ' ')} UTC`

export const base = (p: string) => trimSlashes(p).split('/').pop() ?? p

type ShownGate = Exclude<GateKind, 'none'>

/** Spec H: the words and colours of a local gate (D9). */
const WORD: Record<ShownGate, string> = { running: 'sürüyor', passed: 'geçti', failed: 'kaldı', stalled: 'yarım kaldı', notRun: 'onaysız' }
const TONE: Record<ShownGate, string> = { running: ACCENT, passed: GOOD, failed: BAD, stalled: WARN, notRun: WARN }
/** Spec H REQ-3: a CI line's colour by its kind. */
const CI_TONE: Record<CiKind, string> = { failed: BAD, running: ACCENT, passed: GOOD, unknown: WARN }

/** A local gate's line: the card id and fixed words only, never text from the file; a running gate with a known start shows its clock. */
export const gateText = (id: string, state: ShownGate, startedAt: number | null, now: number) =>
  state === 'running' && startedAt !== null ? `${id} · yerel kapı ${clock(now - startedAt)}` : `${id} · yerel kapı ${WORD[state]}`

export type Ctx = {
  k: Kit
  snap: Snapshot | null
  runs: Run[]
  view: View
  selected: string | null
  now: number
  gates: Record<string, GateTrack>
  others: SharedEntry[]
  ci: Record<string, CiRow>
}

function header($: EngineInterface, { k, snap, view }: Ctx): RenderElement {
  const { Box, Text, Button } = k
  return (
    <Box flexDirection="column" marginBottom={1}>
      <Box flexDirection="row" gap={1} alignItems="center">
        {k.icon('board', ACCENT)}
        <Text weight="semibold">delix</Text>
        <Text dimColor>{cut(snap?.project ?? '', Math.max(8, k.cols - 30))}</Text>
        {snap?.updated ? <Text dimColor size="caption">STATE {shortTime(snap.updated)}</Text> : null}
      </Box>
      {snap?.source ? <Text dimColor size="caption">{cut(`kaynak: ${snap.source} worktree'i`, k.cols)}</Text> : null}
      {snap?.isDelix ? <Text dimColor size="caption">{snap.fetchedAt === 'never fetched' ? 'fetch yok' : `son fetch: ${utcMinute(snap.fetchedAt)}`}</Text> : null}
      <Box flexDirection="row" gap={1} flexWrap="wrap">
        {VIEWS.map((v, i) => (
          <Button
            key={`tab-${v.id}`}
            label={v.label}
            hotkey={String(i + 1)}
            variant={v.id === view ? 'primary' : 'secondary'}
            onPress={() => update($, viewAtom, () => v.id)}
          />
        ))}
      </Box>
    </Box>
  )
}

export function emptyState(k: Kit, root: string): RenderElement {
  const { Box, Text } = k
  return (
    <Box flexDirection="column" gap={1} paddingY={1}>
      <Box flexDirection="row" gap={1} alignItems="center">
        {k.icon('board', MUTED)}
        <Text weight="semibold">Bu klasör bir delix projesi değil</Text>
      </Box>
      <Text dimColor>{cut(`docs/delix/STATE.json bulunamadı: ${root}`, k.cols)}</Text>
      <Text>Başlamak için sohbette /delixcrew:start ve isteğini yaz; kartlar /delixcrew:dispatch ile gelir.</Text>
      <Text dimColor>Bekleme sekmesi delix projesi dışında da uzun koşuları izler.</Text>
    </Box>
  )
}

function statusDot(k: Kit, status: string): RenderElement {
  return k.icon('dot', statusColor(status))
}

function gateChips(k: Kit, gates: string[]): RenderElement {
  const { Box, Text } = k
  return (
    <Box flexDirection="row" gap={1}>
      {gates.map(g => {
        const gate = GATE[g] ?? { icon: 'alert' as IconName, color: WARN, label: g }
        return (
          <Box flexDirection="row" gap={0}>
            {k.icon(gate.icon, gate.color)}
            <Text color={gate.color}> {gate.label}</Text>
          </Box>
        )
      })}
    </Box>
  )
}

function cardRow($: EngineInterface, { k }: Ctx, c: Card): RenderElement {
  const { Box, Text, Button } = k
  const isWide = k.cols >= 60
  const meta = isWide ? `${c.role} · T${c.tier ?? '?'} · tur ${c.rounds ?? '-'} · ${usd(c.costUsd)}` : `T${c.tier ?? '?'}`
  const titleRoom = Math.max(6, k.cols - meta.length - 14 - c.gates.length * 12)
  return (
    <Box flexDirection="row" gap={1} alignItems="center">
      {statusDot(k, c.status)}
      <Button
        key={`card-${c.id}`}
        plain
        onPress={async () => {
          await update($, selectedAtom, () => c.id)
          await update($, viewAtom, () => 'kart')
        }}
      >
        {c.id} <Text dimColor>{cut(c.title || STATUS_LABEL[c.status] || c.status, titleRoom)}</Text>
      </Button>
      <Text dimColor size="caption">{meta}</Text>
      {c.gates.length > 0 ? gateChips(k, c.gates) : null}
    </Box>
  )
}

function sectionHead(k: Kit, icon: IconName, color: string, title: string, count?: number): RenderElement {
  const { Box, Text } = k
  return (
    <Box flexDirection="row" gap={1} alignItems="center">
      {k.icon(icon, color)}
      <Text weight="semibold">{title}</Text>
      {count === undefined ? null : <Text dimColor>{count}</Text>}
    </Box>
  )
}

const ROLE_COLOR: Record<string, string> = { lead: ACCENT, implementer: MERGE, other: MUTED }

/** K290, K291: who opened a card and its last review round, one dim caption under the row; drawn whole (`plain`, no `cut`), so a narrow pane wraps it instead of cutting it. */
function ledgerCaption(k: Kit, by: string | null, rounds: string[]): RenderElement {
  const { Text } = k
  const text = plain(`açan ${by ?? '—'} · son tur ${rounds.length > 0 ? rounds.join('; ') : '—'}`)
  return <Text dimColor size="caption">{`  ${text}`}</Text>
}

/** Spec C: leads, agents, what waits on the user, what is ready to merge, and the git actions as text the user runs. */
function agentSections(k: Kit, snap: Snapshot): RenderElement {
  const { Box, Text } = k
  const w = Math.max(10, k.cols - 2)
  const { waiting, ready } = snap.queue
  return (
    <Box flexDirection="column" gap={1}>
      <Box flexDirection="column">
        {sectionHead(k, 'board', ACCENT, 'Leads', snap.leads.length)}
        {snap.leads.map(l => {
          const name = `${l.main ? 'ana checkout' : base(l.path)}${l.source ? ' (kaynak)' : ''}`
          const rest = ` · ${l.branch ?? '-'} · ${l.spec_title ?? '-'} · açık ${l.open} · bekleyen ${l.waiting} · hazır ${l.ready}`
          return (
            <Box flexDirection="column">
              <Text>
                <Text weight="semibold">{cut(name, 32)}</Text>
                <Text dimColor>{cut(rest, Math.max(8, w - Math.min(32, name.length) - (l.stale ? 8 : 0)))}</Text>
                {l.stale ? <Text color="warning"> · stale</Text> : null}
              </Text>
              <Text dimColor size="caption">{`  STATE değişti: ${l.changed_at === null ? '?' : utcMinute(l.changed_at)}`}</Text>
            </Box>
          )
        })}
      </Box>

      <Box flexDirection="column">
        {sectionHead(k, 'users', ACCENT, 'Ajanlar', snap.agents.length)}
        {snap.agents.map(a => {
          const rest = ` · ${base(a.path)} · ${a.branch ?? 'detached'} · ${a.upstream} · ${a.lands}`
          const dirty = a.uncommitted === 0 ? '' : ` · commit'lenmemiş ${a.uncommitted}`
          return (
            <Box flexDirection="column">
              <Text>
                <Text color={ROLE_COLOR[a.role.split(' ')[0] ?? ''] ?? MUTED}>{a.role}</Text>
                <Text dimColor>{cut(rest, Math.max(8, w - a.role.length - dirty.length))}</Text>
                {dirty ? <Text color="warning">{dirty}</Text> : null}
              </Text>
              {a.card === null ? null : ledgerCaption(k, a.opened_by, a.last_round)}
            </Box>
          )
        })}
      </Box>

      <Box flexDirection="column">
        {sectionHead(k, waiting.length ? 'alert' : 'check', waiting.length ? WARN : GOOD, 'Seni bekliyor', waiting.length)}
        {waiting.length === 0 ? <Text dimColor>Bekleyen yok.</Text> : null}
        {waiting.map(e => (
          <Box flexDirection="column">
            <Text>
              <Text weight="semibold">{cut(e.card ?? `${e.verification ?? '?'} (doğrulama)`, 32)}</Text>
              <Text color={e.reason === 'ready to merge' ? MERGE : WARN}> · {e.reason}</Text>
            </Text>
            {e.card === null ? null : ledgerCaption(k, e.opened_by, e.last_round)}
          </Box>
        ))}
      </Box>

      <Box flexDirection="column">
        {sectionHead(k, 'merge', MERGE, "Merge'e hazır", ready.length)}
        {ready.length === 0 ? <Text dimColor>Hazır kart yok.</Text> : null}
        {ready.map(r => (
          <Box flexDirection="column">
            <Text>
              <Text weight="semibold">{r.card}</Text>
              <Text dimColor> · PR #{r.pr} · @{r.sha?.slice(0, 7) ?? '-'}</Text>
            </Text>
            {ledgerCaption(k, r.opened_by, r.last_round)}
          </Box>
        ))}
      </Box>

      <Box flexDirection="column">
        {sectionHead(k, 'card', ACCENT, 'Git işleri', snap.actions.length)}
        {snap.actions.length === 0 ? <Text dimColor>Bekleyen git işi yok.</Text> : null}
        {snap.actions.map(a => (
          <Box flexDirection="column">
            <Text dimColor size="caption">{cut(`${a.kind} · ${a.target}`, w)}</Text>
            {a.command !== null ? <Text mono>{a.command}</Text> : <Text color="warning">{a.note}</Text>}
          </Box>
        ))}
        <Text dimColor size="caption">Komutları sen çalıştırırsın; panel çalıştırmaz.</Text>
      </Box>
    </Box>
  )
}

function pano($: EngineInterface, ctx: Ctx, snap: Snapshot): RenderElement {
  const { k } = ctx
  const { Box, Text } = k
  const counts: Record<string, number> = {}
  for (const c of snap.cards) counts[c.status] = (counts[c.status] ?? 0) + 1
  const cost = snap.cards.reduce((a, c) => a + (c.costUsd ?? 0), 0)
  const unmeasured = snap.cards.filter(c => c.costUsd === null).length
  const rounds = snap.cards.reduce((a, c) => a + (c.rounds ?? 0), 0)
  const order = Object.keys(STATUS_COLORS)
  const parts = Object.entries(counts)
    .sort(([a], [b]) => order.indexOf(a) - order.indexOf(b))
    .map(([status, value]) => ({ status, value, color: statusColor(status) }))
  const pending = snap.cards.filter(c => c.gates.length > 0)
  const byWave = new Map<string, Card[]>()
  const groupOf = (c: Card) => (c.isArchived ? 'archived' : String(c.wave))
  for (const c of snap.cards) byWave.set(groupOf(c), [...(byWave.get(groupOf(c)) ?? []), c])
  const titleOf = (g: string) => {
    if (g === 'archived') return `Önceki spec${snap.previous ? ` · ${snap.previous}` : ''}`
    const note = snap.waves.find(x => String(x.wave) === g)?.note ?? ''
    return `${g === 'null' ? 'Wave yok' : `Wave ${g}`}${note ? ` · ${note}` : ''}`
  }
  return (
    <Box flexDirection="column" gap={1}>
      <Box flexDirection="column">
        <Text>
          <Text weight="semibold">{snap.cards.length} kart</Text>
          <Text dimColor>
            {' '}· tur {rounds} · {usd(cost)}{unmeasured > 0 ? ` (+${unmeasured} ölçülmedi)` : ''} · worktree {snap.worktreeCount}
            {snap.size ? ` · boy ${snap.size}` : ''}
          </Text>
        </Text>
        {k.stack('mix', Math.min(48, Math.max(10, k.cols - 4)), parts)}
        <Box flexDirection="row" gap={2} flexWrap="wrap">
          {parts.map(p => (
            <Box flexDirection="row" gap={0}>
              {statusDot(k, p.status)}
              <Text dimColor size="caption"> {STATUS_LABEL[p.status] ?? p.status} {p.value}</Text>
            </Box>
          ))}
        </Box>
      </Box>

      <Box flexDirection="column" borderStyle="round" borderColor={pending.length ? 'warning' : 'subtle'} paddingX={1}>
        <Box flexDirection="row" gap={1} alignItems="center">
          {k.icon(pending.length ? 'lock' : 'check', pending.length ? WARN : GOOD)}
          <Text weight="semibold">Bekleyen kapılar</Text>
          <Text dimColor>{pending.length}</Text>
        </Box>
        {pending.length === 0 ? <Text dimColor>Bekleyen kapı yok; kapılar sohbette açılır.</Text> : null}
        {pending.map(c => (
          <Box flexDirection="row" gap={1}>
            <Text weight="semibold">{c.id}</Text>
            {gateChips(k, c.gates)}
          </Box>
        ))}
        {snap.envOwner ? <Text color="warning">Test ortamı kilitli: {snap.envOwner}</Text> : null}
      </Box>

      {agentSections(k, snap)}

      {[...byWave.entries()].map(([w, cards]) => (
        <Box flexDirection="column">
          <Text dimColor size="caption">{cut(titleOf(w), Math.max(10, k.cols - 2))}</Text>
          {cards.map(c => cardRow($, ctx, c))}
        </Box>
      ))}

      {snap.verifications.length > 0 ? (
        <Box flexDirection="column">
          <Box flexDirection="row" gap={1} alignItems="center">
            {k.icon('flask', ACCENT)}
            <Text weight="semibold">Doğrulamalar (kartsız)</Text>
          </Box>
          {snap.verifications.map(v => (
            <Text>
              <Text>{cut(v.name, 18)}</Text>
              <Text dimColor> {v.date} · </Text>
              <Text color={verdictTone(v.verdict)}>{plain(v.verdict)}</Text>
              <Text dimColor> · {usd(v.costUsd)}</Text>
            </Text>
          ))}
        </Box>
      ) : null}
    </Box>
  )
}

function runBlock(ctx: Ctx, run: Run): RenderElement {
  const { k, now } = ctx
  const { Box, Text } = k
  const elapsed = (run.endedAt ?? Math.max(now, run.startedAt)) - run.startedAt
  const ratio = run.expectedMs ? Math.min(1, elapsed / run.expectedMs) : null
  const left = run.expectedMs ? run.expectedMs - elapsed : null
  const checks = run.pass + run.fail
  return (
    <Box flexDirection="column" borderStyle="round" borderColor="suggestion" paddingX={1}>
      <Box flexDirection="row" gap={1} alignItems="center">
        {k.icon(run.kind === 'agent' ? 'users' : 'timer', ACCENT)}
        <Text weight="semibold">{run.label}</Text>
        <Text tabular>{clock(elapsed)}</Text>
        <Text dimColor size="caption">{run.isBackground ? 'arka plan' : 'ön plan'}</Text>
      </Box>
      <Text dimColor mono>{cut(run.command, Math.max(10, k.cols - 4))}</Text>
      {run.expectedMs ? (
        <Box flexDirection="row" gap={1} alignItems="center">
          {k.bar(`bar-${run.id}`, Math.min(40, Math.max(10, k.cols - 24)), ratio, ACCENT)}
          <Text dimColor size="caption">{left !== null && left > 0 ? `≈ ${formatDuration(left)} kaldı` : 'beklenen süre aşıldı'}</Text>
        </Box>
      ) : (
        <Text dimColor size="caption">İlk koşu: beklenen süre yok, yalnız sayaç.</Text>
      )}
      {run.kind === 'bash' ? (
        <Text>
          <Text dimColor>takım </Text>
          <Text tabular>{run.suites > 0 ? run.suites : '-'}{run.expectedSuites ? `/${run.expectedSuites}` : ''}</Text>
          <Text dimColor> · kontrol </Text>
          <Text tabular>{checks > 0 ? checks : '-'}{run.expectedChecks ? `/${run.expectedChecks}` : ''}</Text>
          {checks > 0 ? (
            <Text>
              <Text dimColor> · </Text>
              <Text color="success">{run.pass} GEÇTİ</Text>
              <Text dimColor> / </Text>
              <Text color={run.fail > 0 ? 'error' : 'subtle'}>{run.fail} KALDI</Text>
            </Text>
          ) : null}
        </Text>
      ) : null}
      {run.tail.length > 0 ? (
        <Box flexDirection="column" marginTop={1}>
          {run.tail.map(line => (
            <Text dimColor mono wrap="truncate-end">{cut(line, Math.max(10, k.cols - 4))}</Text>
          ))}
        </Box>
      ) : run.isBackground ? null : (
        <Text dimColor size="caption">Ön plan komutu ara çıktı vermez; son satırlar bitince gelir.</Text>
      )}
    </Box>
  )
}

/** Spec H Bekleme: every card worktree's local gate in card order (K495: the pane is not scoped); informational. */
function gateRows(ctx: Ctx): RenderElement | null {
  const { k, snap, gates, now } = ctx
  const { Box, Text } = k
  const shown: { id: string; state: ShownGate }[] = []
  for (const c of snap?.isDelix ? snap.cards : []) if (c.gate && c.gate.state !== 'none') shown.push({ id: c.id, state: c.gate.state })
  if (shown.length === 0) return null
  return (
    <Box flexDirection="column">
      {sectionHead(k, 'flask', ACCENT, 'Yerel kapılar', shown.length)}
      {shown.map(g => (
        <Text color={TONE[g.state]}>{gateText(g.id, g.state, gates[g.id]?.startedAt ?? null, now)}</Text>
      ))}
      <Text dimColor size="caption">Bilgi amaçlı; kartı Stop kapısı kapatır.</Text>
    </Box>
  )
}

/** Spec H REQ-7 Bekleme: the other sessions' running Bash runs of this project, newest entry first; informational. */
function otherRows(ctx: Ctx): RenderElement | null {
  const { k, others, now } = ctx
  const { Box, Text } = k
  const rows = others.flatMap(e => e.runs.map(r => ({ where: e.where, run: r })))
  if (rows.length === 0) return null
  return (
    <Box flexDirection="column">
      {sectionHead(k, 'timer', ACCENT, 'Diğer oturumlar', rows.length)}
      {rows.map(({ where, run }, i) => (
        <Box flexDirection="row" gap={1}>
          <Text weight="semibold">{`${where} · ${run.label}`}</Text>
          <Text tabular>{clock(now - run.startedAt)}</Text>
          {run.expectedMs ? k.bar('other-bar-' + i, 12, Math.min(1, Math.max(0, now - run.startedAt) / run.expectedMs), ACCENT) : null}
          {run.pass + run.fail > 0 ? (
            <Text>
              <Text color="success">{run.pass}</Text>
              <Text dimColor>/</Text>
              <Text color={run.fail > 0 ? 'error' : 'subtle'}>{run.fail}</Text>
            </Text>
          ) : null}
        </Box>
      ))}
      <Text dimColor size="caption">Bilgi amaçlı; aynı projedeki öteki oturumların süren koşuları.</Text>
    </Box>
  )
}

/** Spec H REQ-3: the CI rows of this session's scope in card order (the `ci` atom holds only cards in scope). */
function ciList(ctx: Ctx): { id: string; checks: CiSummary | null }[] {
  const rows: { id: string; checks: CiSummary | null }[] = []
  for (const c of ctx.snap?.isDelix ? ctx.snap.cards : []) {
    const row = ctx.ci[c.id]
    if (row) rows.push({ id: c.id, checks: row.checks })
  }
  return rows
}

/** Spec H REQ-3, REQ-4 Bekleme: each card's last CI result; informational, merge decisions stay on GitHub. */
function ciRows(ctx: Ctx): RenderElement | null {
  const { k } = ctx
  const { Box, Text } = k
  const rows = ciList(ctx)
  if (rows.length === 0) return null
  return (
    <Box flexDirection="column">
      {sectionHead(k, 'merge', MERGE, 'GitHub CI', rows.length)}
      {rows.map(r => (
        <Text color={CI_TONE[ciKind(r.checks)]}>{ciText(r.id, r.checks)}</Text>
      ))}
      <Text dimColor size="caption">Bilgi amaçlı; merge kararı GitHub'da.</Text>
    </Box>
  )
}

function bekleme(ctx: Ctx): RenderElement {
  const { k, runs } = ctx
  const { Box, Text } = k
  const running = runs.filter(r => r.status === 'running')
  const done = runs.filter(r => r.status !== 'running').slice(0, 5)
  return (
    <Box flexDirection="column" gap={1}>
      {running.length === 0 ? (
        <Box flexDirection="column">
          <Box flexDirection="row" gap={1} alignItems="center">
            {k.icon('check', GOOD)}
            <Text weight="semibold">Bekleyen koşu yok</Text>
          </Box>
          <Text dimColor>İzlenen komutlar: {DEFAULT_PATTERNS.map(p => p.label).join(', ')}; ve delixcrew:* inceleyici alt ajanları.</Text>
        </Box>
      ) : (
        running.map(r => runBlock(ctx, r))
      )}
      {gateRows(ctx)}
      {otherRows(ctx)}
      {ciRows(ctx)}
      {done.length > 0 ? (
        <Box flexDirection="column">
          <Text weight="semibold">Son koşular</Text>
          {done.map(r => {
            const ok = r.status === 'passed'
            const checks = r.pass + r.fail
            return (
              <Box flexDirection="row" gap={1} alignItems="center">
                {k.icon(ok ? 'check' : r.status === 'silent' ? 'alert' : 'x', ok ? GOOD : r.status === 'silent' ? WARN : BAD)}
                <Text>{r.label}</Text>
                <Text dimColor tabular>{formatDuration((r.endedAt ?? r.startedAt) - r.startedAt)}</Text>
                {checks > 0 ? (
                  <Text>
                    <Text color="success">{r.pass}</Text>
                    <Text dimColor>/</Text>
                    <Text color={r.fail > 0 ? 'error' : 'subtle'}>{r.fail}</Text>
                  </Text>
                ) : null}
                <Text dimColor size="caption">{r.status === 'silent' ? 'sessiz' : ok ? 'bitti' : 'başarısız'}</Text>
              </Box>
            )
          })}
        </Box>
      ) : null}
    </Box>
  )
}

function kart($: EngineInterface, ctx: Ctx, snap: Snapshot): RenderElement {
  const { k, selected } = ctx
  const { Box, Text, Button } = k
  const cards = snap.cards
  const fallback = cards.find(c => c.gates.length > 0) ?? cards[cards.length - 1]
  const c = cards.find(x => x.id === selected) ?? fallback
  if (!c) return <Text dimColor>Kart yok. Kartlar /delixcrew:dispatch ile gelir.</Text>
  const i = cards.indexOf(c)
  const go = (to: Card | undefined) => () => (to ? update($, selectedAtom, () => to.id) : undefined)
  const w = Math.max(10, k.cols - 4)
  /** Spec K REQ-3: the card's CI row as Pano and Bekleme draw it; the `ci` atom holds only cards in scope. */
  const ci = ctx.ci[c.id]
  return (
    <Box flexDirection="column" gap={1}>
      <Box flexDirection="row" gap={1}>
        <Button key="card-prev" label="‹ Önceki" onPress={go(cards[i - 1])} />
        <Button key="card-next" label="Sonraki ›" onPress={go(cards[i + 1])} />
        <Text dimColor size="caption">{i + 1}/{cards.length}</Text>
      </Box>
      <Box flexDirection="column">
        <Box flexDirection="row" gap={1} alignItems="center">
          {statusDot(k, c.status)}
          <Text weight="semibold">{c.id}</Text>
          <Text>{cut(c.title, Math.max(8, k.cols - 10))}</Text>
        </Box>
        <Text dimColor>
          {c.role} · Tier {c.tier ?? '?'} · wave {c.wave ?? '-'} · <Text color={statusColor(c.status)}>{STATUS_LABEL[c.status] ?? c.status}</Text> · tur {c.rounds ?? '-'} · {usd(c.costUsd)}
        </Text>
        {c.pr ? <Text dimColor>{cut(`PR: ${c.pr}`, w)}</Text> : null}
        {ci ? <Text color={CI_TONE[ciKind(ci.checks)]}>{ciText(c.id, ci.checks)}</Text> : null}
        {c.approved ? <Text dimColor>{cut(`onay: ${c.approved}`, w)}</Text> : null}
        {c.gates.length > 0 ? gateChips(k, c.gates) : null}
      </Box>

      <Box flexDirection="row" gap={2} flexWrap="wrap">
        <Text>
          <Text dimColor>qa </Text>
          <Text color={verdictTone(c.qa)}>{cut(c.qa ?? 'yok', 40)}</Text>
        </Text>
        <Text>
          <Text dimColor>security </Text>
          <Text color={verdictTone(c.security)}>{cut(c.security ?? 'yok', Math.max(20, k.cols - 20))}</Text>
        </Text>
      </Box>

      <Box flexDirection="column">
        {sectionHead(k, 'users', ACCENT, 'Kayıt', c.agents.length)}
        {c.agents.length === 0 ? <Text dimColor>Kayıt yok.</Text> : null}
        {c.agents.map(a => {
          if (a.role === 'implementer') return <Text dimColor>{cut(`implementer · by ${a.by ?? '-'} · ${a.branch ?? '-'} · ${a.session ?? '-'}`, w)}</Text>
          const round = cut(`${a.role} r${a.round ?? '-'} @${a.sha?.slice(0, 7) ?? '-'} `, 32)
          const verdict = cut(a.verdict ?? '-', 24)
          return (
            <Text>
              <Text dimColor>{round}</Text>
              <Text color={verdictTone(a.verdict)}>{verdict}</Text>
              <Text dimColor>{cut(` · by ${a.by ?? '-'}`, Math.max(8, w - round.length - verdict.length))}</Text>
            </Text>
          )
        })}
      </Box>

      <Box flexDirection="column">
        <Box flexDirection="row" gap={1} alignItems="center">
          {k.icon('file', ACCENT)}
          <Text weight="semibold">Files</Text>
          <Text dimColor>{c.files.length}</Text>
        </Box>
        {c.files.length === 0 ? <Text dimColor>Kartta Files listesi yok.</Text> : null}
        {c.files.map(f => (
          <Text>
            <Text color={/create|oluştur/i.test(f.kind) ? 'success' : /test/i.test(f.kind) ? 'suggestion' : 'warning'}>{f.kind.padEnd(7)}</Text>
            <Text mono>{cut(f.path, Math.max(8, k.cols - 12))}</Text>
          </Text>
        ))}
      </Box>

      <Box flexDirection="column">
        <Box flexDirection="row" gap={1} alignItems="center">
          {k.icon('flask', ACCENT)}
          <Text weight="semibold">Rapor ve test</Text>
        </Box>
        {c.worktree ? (
          <Text dimColor>{cut(`worktree ${c.worktree}${c.branch ? ` · ${c.branch}` : ''}`, w)}</Text>
        ) : (
          <Text dimColor>Açık worktree yok (kart merge edilmiş ya da başlamamış).</Text>
        )}
        {c.report ? (
          <Text>
            <Text color={verdictTone(c.report.status)}>{c.report.status ?? 'durum yok'}</Text>
            <Text dimColor> · {cut(c.report.summary, Math.max(8, k.cols - 24))}</Text>
          </Text>
        ) : null}
        {c.test ? (
          <Box flexDirection="column">
            {c.test.pass + c.test.fail > 0 ? (
              <Text>
                <Text color="success">{c.test.pass} GEÇTİ</Text>
                <Text dimColor> / </Text>
                <Text color={c.test.fail > 0 ? 'error' : 'subtle'}>{c.test.fail} KALDI</Text>
              </Text>
            ) : (
              <Text dimColor>Test sayısı tanınmadı{c.gate && c.gate.state !== 'none' ? ` · yerel kapı ${WORD[c.gate.state]}` : ''}</Text>
            )}
            {c.test.tail.slice(-6).map(line => (
              <Text dimColor mono>{cut(line, w)}</Text>
            ))}
          </Box>
        ) : c.worktree ? (
          <Text dimColor>.delix/test-result.txt yok.</Text>
        ) : null}
      </Box>

      <Box flexDirection="column">
        <Box flexDirection="row" gap={1} alignItems="center">
          {k.icon('users', ACCENT)}
          <Text weight="semibold">Tur geçmişi</Text>
          <Text dimColor>{c.reviewRounds.length}</Text>
        </Box>
        {c.reviewRounds.length === 0 ? <Text dimColor>Kartta inceleme bulgusu yazılmamış.</Text> : null}
        {c.reviewRounds.map(r => (
          <Box flexDirection="column">
            <Text>{cut(r.title, w)}</Text>
            {r.findings.map(f => (
              <Text>
                <Text color={severityTone(f.severity)}>  {f.severity === 'high' ? '▲' : f.severity === 'medium' ? '◆' : '·'} </Text>
                <Text dimColor>{cut(f.text, Math.max(8, k.cols - 8))}</Text>
              </Text>
            ))}
          </Box>
        ))}
      </Box>
    </Box>
  )
}

type Series = { key: string; title: string; unit: (n: number) => string; color: string; values: (number | null)[]; note?: string }

function olcum(ctx: Ctx, snap: Snapshot): RenderElement {
  const { k } = ctx
  const { Box, Text } = k
  const cards = snap.cards
  const series: Series[] = [
    { key: 'cost', title: 'Maliyet', unit: n => `$${n.toFixed(2)}`, color: ACCENT, values: cards.map(c => c.costUsd) },
    { key: 'rounds', title: 'Tur', unit: n => String(n), color: WARN, values: cards.map(c => c.rounds) },
    { key: 'time', title: 'Süre', unit: n => `${n} dk`, color: MERGE, values: cards.map(c => c.durationMin), note: 'metrics.md tablolarından' },
    { key: 'gates', title: 'Kapı', unit: n => String(n), color: GOOD, values: cards.map(c => c.gateCount), note: 'türetilmiş: kart onayı + Tier 3 onayı + merge' },
  ]
  const barCells = Math.max(6, Math.min(30, k.cols - 26))
  return (
    <Box flexDirection="column" gap={1}>
      {series.map(s => {
        const known = s.values.filter((v): v is number => v !== null)
        const max = Math.max(0, ...known)
        const total = known.reduce((a, b) => a + b, 0)
        return (
          <Box flexDirection="column">
            <Box flexDirection="row" gap={1} alignItems="center">
              {k.icon('chart', s.color)}
              <Text weight="semibold">{s.title}</Text>
              {k.spark(`spark-${s.key}`, s.values, s.color)}
            </Box>
            <Text dimColor size="caption">
              toplam {s.unit(Math.round(total * 100) / 100)} · ort. {known.length ? s.unit(Math.round((total / known.length) * 10) / 10) : '-'} · ölçülen {known.length}/{s.values.length}
            </Text>
            {s.note ? <Text dimColor size="caption">{s.note}</Text> : null}
            {cards.map((c, i) => {
              const v = s.values[i] ?? null
              return (
                <Box flexDirection="row" gap={1} alignItems="center">
                  <Text tabular>{c.id}</Text>
                  {k.bar(`${s.key}-${c.id}`, barCells, v === null ? null : max > 0 ? v / max : 0, s.color)}
                  <Text dimColor={v === null} tabular>{v === null ? 'ölçülmedi' : s.unit(v)}</Text>
                </Box>
              )
            })}
          </Box>
        )
      })}
      {snap.verifications.length > 0 ? (
        <Box flexDirection="column">
          <Text weight="semibold">Doğrulama maliyeti</Text>
          {snap.verifications.map(v => (
            <Box flexDirection="row" gap={1} alignItems="center">
              <Text>{cut(v.name, 16).padEnd(16)}</Text>
              {k.bar(`ver-${v.name}`, barCells, v.costUsd === null ? null : v.costUsd / Math.max(...snap.verifications.map(x => x.costUsd ?? 0), 0.01), ACCENT)}
              <Text dimColor={v.costUsd === null}>{usd(v.costUsd)}</Text>
            </Box>
          ))}
        </Box>
      ) : null}
    </Box>
  )
}

/** Spec K REQ-4: the live STATE's lead, the open work counts and this branch's last verify record; one cut line each. */
function ozet(ctx: Ctx, snap: Snapshot): RenderElement {
  const { k } = ctx
  const { Box, Text } = k
  const w = Math.max(10, k.cols - 4)
  const lead = snap.leads.find(l => l.source) ?? snap.leads[0]
  const live = snap.cards.filter(c => !c.isArchived)
  const count = (status: string) => live.filter(c => c.status === status).length
  const gates = snap.cards.filter(c => !c.isArchived && c.gates.length > 0).length
  const branch = snap.branch
  const record = branch === null ? undefined : snap.verifications.filter(v => v.input === branch || v.name === branch).pop()
  return (
    <Box flexDirection="column" gap={1}>
      <Box flexDirection="column">
        {sectionHead(k, 'users', ACCENT, 'Lead')}
        {lead ? <Text>{cut(`Lead: ${lead.path} · ${lead.branch ?? '-'}`, w)}</Text> : <Text dimColor>{cut('Lead satırı yok', w)}</Text>}
      </Box>
      <Box flexDirection="column">
        {sectionHead(k, 'board', ACCENT, 'Kartlar')}
        <Text>{cut(`sürüyor ${count('in_progress')} · incelemede ${count('in_review')} · düzeltiliyor ${count('fixing')} · kapı bekleyen ${gates}`, w)}</Text>
      </Box>
      <Box flexDirection="column">
        {sectionHead(k, 'check', ACCENT, 'Bu dal')}
        {branch === null ? (
          <Text dimColor>{cut('Dal yok (detached)', w)}</Text>
        ) : record ? (
          <Text color={verdictTone(record.verdict)}>{cut(`${record.verdict} · ${record.date} · ${record.report ?? 'rapor yok'}`, w)}</Text>
        ) : (
          <Text dimColor>{cut(`Bu dal için verify kaydı yok: ${branch}`, w)}</Text>
        )}
      </Box>
    </Box>
  )
}

/** Spec K REQ-2: the view a scope opens on; applied only at activation and by the bare command (K752). */
export function defaultView(snap: Snapshot | null): { view: View; selected: string | null } {
  if (snap === null || snap.scope === 'lead') return { view: 'pano', selected: null }
  if (snap.scope === 'card') return { view: 'kart', selected: snap.selfCard }
  return { view: 'ozet', selected: null }
}

export function pane($: EngineInterface, ctx: Ctx): RenderElement {
  const { k, snap, view } = ctx
  const { Box } = k
  const body =
    view === 'bekleme'
      ? bekleme(ctx)
      : snap === null || !snap.isDelix
        ? emptyState(k, snap?.root ?? '')
        : view === 'kart'
          ? kart($, ctx, snap)
          : view === 'olcum'
            ? olcum(ctx, snap)
            : view === 'ozet'
              ? ozet(ctx, snap)
              : pano($, ctx, snap)
  return (
    <Box flexDirection="column">
      {header($, ctx)}
      {body}
    </Box>
  )
}

/** The band (REQ-5): the session's own running wait, else the first running local gate in scope (`selfCard`), else another session's newest run (only when `selfCard` is null, REQ-7), else the first failed CI, else the first running CI (REQ-3; `+k` within a class), else the pending gates, else nothing (null). */
export function band(ctx: Ctx, openPane: () => unknown): RenderElement | null {
  const { k, snap, runs, now } = ctx
  const { Box, Text, Button } = k
  const run = runs.find(r => r.status === 'running')
  const pending = snap?.isDelix ? snap.cards.filter(c => c.gates.length > 0) : []
  const gates = snap?.isDelix ? snap.cards.filter(c => c.gate?.state === 'running' && (snap.selfCard === null || c.id === snap.selfCard)) : []
  const others = snap?.isDelix && snap.selfCard === null ? ctx.others : []
  const ci = ciList(ctx)
  const failedCi = ci.filter(r => ciKind(r.checks) === 'failed')
  const runningCi = ci.filter(r => ciKind(r.checks) === 'running')
  if (!run && gates.length === 0 && others.length === 0 && failedCi.length === 0 && runningCi.length === 0 && pending.length === 0) return null
  const open = <Button key="band-open" label="Pano" onPress={openPane} />
  if (run) {
    const elapsed = Math.max(now, run.startedAt) - run.startedAt
    const checks = run.pass + run.fail
    return (
      <Box flexDirection="row" gap={1} alignItems="center">
        {k.icon(run.kind === 'agent' ? 'users' : 'timer', ACCENT)}
        <Text weight="semibold">{run.label}</Text>
        <Text tabular>{clock(elapsed)}</Text>
        {run.expectedMs ? k.bar('band-bar', 12, Math.min(1, elapsed / run.expectedMs), ACCENT) : null}
        {checks > 0 ? (
          <Text>
            <Text color="success">{run.pass}</Text>
            <Text dimColor>/</Text>
            <Text color={run.fail > 0 ? 'error' : 'subtle'}>{run.fail}</Text>
            {run.expectedChecks ? <Text dimColor> ({checks}/{run.expectedChecks})</Text> : null}
          </Text>
        ) : null}
        {open}
      </Box>
    )
  }
  const first = gates[0]
  if (first) {
    const track = ctx.gates[first.id]
    const startedAt = track?.startedAt ?? null
    const expectedMs = track?.expectedMs ?? null
    return (
      <Box flexDirection="row" gap={1} alignItems="center">
        {k.icon('flask', ACCENT)}
        <Text weight="semibold">{gateText(first.id, 'running', startedAt, now)}</Text>
        {startedAt !== null && expectedMs ? k.bar('band-gate-bar', 12, Math.min(1, Math.max(0, now - startedAt) / expectedMs), ACCENT) : null}
        {gates.length > 1 ? <Text dimColor>{'+' + (gates.length - 1)}</Text> : null}
        {open}
      </Box>
    )
  }
  const newest = others[0]
  const shared = newest?.runs[0]
  if (newest && shared) {
    const rest = others.reduce((n, e) => n + e.runs.length, 0) - 1
    return (
      <Box flexDirection="row" gap={1} alignItems="center">
        {k.icon('timer', ACCENT)}
        <Text weight="semibold">{`${newest.where} · ${shared.label} ${clock(now - shared.startedAt)}`}</Text>
        {shared.expectedMs ? k.bar('band-other-bar', 12, Math.min(1, Math.max(0, now - shared.startedAt) / shared.expectedMs), ACCENT) : null}
        {rest > 0 ? <Text dimColor>{'+' + rest}</Text> : null}
        {open}
      </Box>
    )
  }
  const shownCi = failedCi.length > 0 ? failedCi : runningCi
  const firstCi = shownCi[0]
  if (firstCi) {
    return (
      <Box flexDirection="row" gap={1} alignItems="center">
        {failedCi.length > 0 ? k.icon('x', BAD) : k.icon('merge', MERGE)}
        <Text weight="semibold">{ciText(firstCi.id, firstCi.checks)}</Text>
        {shownCi.length > 1 ? <Text dimColor>{'+' + (shownCi.length - 1)}</Text> : null}
        {open}
      </Box>
    )
  }
  return (
    <Box flexDirection="row" gap={1} alignItems="center">
      {k.icon('lock', WARN)}
      <Text>
        <Text weight="semibold">{pending.length} kapı bekliyor: </Text>
        <Text dimColor>{cut(pending.map(c => `${c.id} ${c.gates.map(g => GATE[g]?.label ?? g).join('+')}`).join(' · '), Math.max(10, k.cols - 30))}</Text>
      </Text>
      {open}
    </Box>
  )
}
