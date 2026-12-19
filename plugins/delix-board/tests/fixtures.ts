// A small delix project shaped like the pilot's (object waves, merged and open
// cards, a Tier 3 card, a verification), with made-up names and numbers.

export const ROOT = '/p'

const STATE = {
  spec: 'docs/delix/SPEC.md',
  size: 'M',
  tier: 3,
  updated: '2026-11-02T21:50:00+03:00',
  previous: 'docs/delix/arsiv/E1-STATE.json',
  env_owner: null,
  waves: [
    { wave: 1, cards: ['T001'], note: 'test-first' },
    { wave: 2, cards: ['T002', 'T003'], note: 'no code dependency; T002 interactive' },
  ],
  cards: {
    T001: { file: 'docs/delix/tasks/T001-tests.md', role: 'backend', tier: 2, status: 'accepted', rounds: 2, pr: 'merge 10d71a9', cost_usd: 5.39, qa: 'ACCEPT', security: 'CLEAN' },
    T002: { file: 'docs/delix/tasks/T002-hardening.md', role: 'devops', tier: 3, status: 'in_review', rounds: 1, pr: null, cost_usd: null, qa: 'ACCEPT', security: '🔐 HUMAN_APPROVAL' },
    T003: { file: 'docs/delix/tasks/T003-page.md', role: 'frontend', tier: 2, status: 'accepted', rounds: 0, pr: '#12', cost_attempts_usd: [0.5, 0.47] },
  },
  verifications: [
    { name: 'b01-csp', date: '2026-11-02', tier: 2, verdict: 'ACCEPT', qa: 'ACCEPT_WITH_NOTES', security: 'CLEAN', cost_usd: 1.38 },
  ],
}

const T002 = `# T002 — Container hardening for the database

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T002 | S | 3 | devops | 2 | in_review |

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: \`compose.yaml\`, only lines 42–54
- Test: \`tests/db_hardening.sh\` (new)

## Steps
1. Red, then green.

## Review findings (filled by the lead)
- Round 1 (838c7f1; qa **ACCEPT**, security **HUMAN_APPROVAL**):
  - **[security, Medium] \`compose.yaml:51\` capability is wider than needed.**
  - P2 (no fix asked): the test result file misses one command.
- Round 2 (f6b9c67): qa ACCEPT, security no findings
`

const T004 = `# T004 — Docs for the new page

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T004 | S | 1 | docs | 3 | open |

## Files
- Modify: \`README.md\`
`

const METRICS = `# Metrics

| Kalem | Maliyet USD | Tur | Süre (duvar) | Not |
|---|---|---|---|---|
| T001 tests (headless) | 5,39 (1,53 + 1,77 + 2,09) | 2 düzeltme turu | 13:22–13:40 | resume |
| T003 page (headless) | 0,97 | 0 | 2,2 dk | green first time |
| **Toplam** | **≈ 6,4** | | | |
`

/** An archived STATE in the old Turkish spelling, naming the card T000. */
const OLD_STATE = { spec: 'docs/ekip/SPEC.md', boy: 'M', kartlar: { T000: { dosya: 'docs/ekip/tasks/T000-otp.md', rol: 'backend', kademe: 3, status: 'kabul', tur: 3, pr: null } } }

export const RUN_ALL = `=== gen_env_test
GEÇTİ  env file is generated
GEÇTİ  secrets are not printed
=== portal_smoke
GEÇTİ  login page answers 200
GEÇTİ  csp header is set
KALDI  admin page answers 200 — 502
=== teamguard_unit
GEÇTİ  team guard refuses a stranger
`

export const FILES: Record<string, string> = {
  [`${ROOT}/docs/delix/STATE.json`]: JSON.stringify(STATE),
  [`${ROOT}/docs/delix/metrics.md`]: METRICS,
  [`${ROOT}/docs/delix/arsiv/E1-STATE.json`]: JSON.stringify(OLD_STATE),
  [`${ROOT}/docs/delix/tasks/T000-otp.md`]: '# T000 — OTP tests\n\n| id | size | tier | role | wave | status |\n|---|---|---|---|---|---|\n| T000 | M | 3 | backend | 1 | open |\n',
  [`${ROOT}/docs/delix/tasks/T001-tests.md`]: '# T001 — Acceptance tests\n',
  [`${ROOT}/docs/delix/tasks/T002-hardening.md`]: T002,
  [`${ROOT}/docs/delix/tasks/T003-page.md`]: '# T003 — Team page\n',
  [`${ROOT}/docs/delix/tasks/T004-docs.md`]: T004,
  '/w/t002/.delix/report.md': '# Report — T002\n\n**Status:** DONE_WITH_CONCERNS\n**PR:** #14\n\n## Concerns\n- the probe ran on a copy\n',
  '/w/t002/.delix/test-result.txt': 'GEÇTİ  red 4/8\nGEÇTİ  green 8/8\n',
}

export const WORKTREES = `worktree ${ROOT}\nHEAD 1\nbranch refs/heads/main\n\nworktree /w/t002\nHEAD 2\nbranch refs/heads/delix-T002\n\n`

// The desktop app's layout: the lead writes STATE in its own session worktree, the main checkout is
// behind on a closed spec, an implementer worktree holds the dispatch-time copy (and may touch `updated`).
export const MAIN = '/m'
export const ORCH = '/m/.claude/worktrees/orch'
export const IMPL = '/m/.claude/worktrees/impl'

const layoutState = (updated: string, cards: Record<string, string>) =>
  JSON.stringify({
    spec: 'docs/delix/SPEC.md',
    updated,
    waves: [{ wave: 1, cards: Object.keys(cards) }],
    cards: Object.fromEntries(Object.entries(cards).map(([id, status]) => [id, { role: 'backend', tier: 2, status, rounds: 0 }])),
  })

export const LAYOUT: Record<string, string> = {
  [`${MAIN}/docs/delix/STATE.json`]: layoutState('2026-11-03T12:45:00Z', { T001: 'accepted' }),
  [`${MAIN}/docs/delix/tasks/T001-old.md`]: '# T001 — Closed spec card\n',
  [`${ORCH}/docs/delix/STATE.json`]: layoutState('2026-11-03T17:45:00Z', { T010: 'in_progress', T011: 'open' }),
  [`${ORCH}/docs/delix/tasks/T010-script.md`]: '# T010 — Triage script\n',
  [`${ORCH}/docs/delix/tasks/T011-hooks.md`]: '# T011 — Triage hooks\n',
  [`${IMPL}/.delix/card`]: 'docs/delix/tasks/T010-script.md\n',
  [`${IMPL}/docs/delix/STATE.json`]: layoutState('2026-11-03T18:00:00Z', { T010: 'in_review' }),
  [`${IMPL}/docs/delix/tasks/T010-script.md`]: '# T010 — Triage script\n',
}

const tree = (path: string, head: number, branch: string) => `worktree ${path}\nHEAD ${head}\nbranch refs/heads/${branch}\n\n`
export const MAIN_TREE = tree(MAIN, 1, 'main')
export const LAYOUT_TREES = MAIN_TREE + tree(ORCH, 2, 'claude/orch') + tree(IMPL, 3, 'claude/impl')

const at = (hhmm: string) => Date.parse(`2026-11-03T${hhmm}:00Z`)
/** The commit time (s) of STATE's last change in each worktree. */
export const LAYOUT_COMMITS = { [MAIN]: at('12:45') / 1000, [ORCH]: at('17:45') / 1000, [IMPL]: at('18:00') / 1000 }

/**
 * As seen live: both copies say `updated` 18:30, the lead did not move it. The main checkout was pulled at
 * 18:19 (fresh mtime) to a commit of 18:06; the lead committed at 18:00 and wrote again at 18:15, uncommitted.
 */
export const TIE = {
  files: {
    ...LAYOUT,
    [`${MAIN}/docs/delix/STATE.json`]: layoutState('2026-11-03T18:30:00Z', { T010: 'in_progress', T011: 'fixing' }),
    [`${ORCH}/docs/delix/STATE.json`]: layoutState('2026-11-03T18:30:00Z', { T010: 'fixing', T011: 'accepted' }),
  },
  repo: {
    commits: { [MAIN]: at('18:06') / 1000, [ORCH]: at('18:00') / 1000 },
    dirty: [ORCH],
    mtimes: { [`${MAIN}/docs/delix/STATE.json`]: at('18:19'), [`${ORCH}/docs/delix/STATE.json`]: at('18:15') },
  },
}

/** The template's list-of-lists waves. */
export const TEMPLATE_STATE = JSON.stringify({ waves: [['T001', 'T002'], ['T003']], cards: { T001: { tier: 2, status: 'open' } } })

// Spec K (T104): one project seen from five checkouts: the main checkout, a card worktree, a side worktree with
// verify records, a side worktree without any, and a detached one.
export const SROOT = '/s'
export const SCARD = '/s/.claude/worktrees/t104'
export const SSIDE = '/s/.claude/worktrees/side'
export const SOTHER = '/s/.claude/worktrees/x'
export const SDET = '/s/.claude/worktrees/det'

const scopeTree = (path: string, head: number, branch: string | null) =>
  `worktree ${path}\nHEAD ${head}\n${branch === null ? 'detached' : `branch refs/heads/${branch}`}\n\n`
export const SCOPE_TREES =
  scopeTree(SROOT, 1, 'main') +
  scopeTree(SCARD, 2, 'delix-T104') +
  scopeTree(SSIDE, 3, 'claude/github-pages') +
  scopeTree(SOTHER, 4, 'claude/x') +
  scopeTree(SDET, 5, null)

const SCOPE_STATE = {
  spec: 'docs/delix/SPEC.md',
  waves: [{ wave: 63, cards: ['T104', 'T105', 'T106', 'T107', 'T108'] }],
  cards: {
    T104: { role: 'frontend', tier: 2, status: 'in_progress', rounds: 0, pr: '#70' },
    T105: { role: 'backend', tier: 2, status: 'in_review', rounds: 1, pr: '#71' },
    T106: { role: 'backend', tier: 1, status: 'fixing', rounds: 1 },
    T107: { role: 'devops', tier: 3, status: 'open', rounds: 0 },
    T108: { role: 'docs', tier: 2, status: 'accepted', rounds: 0, pr: 'merge abc1234' },
  },
  verifications: [
    { name: 'github-pages-1', input: 'claude/github-pages', date: '2026-12-01', tier: 1, verdict: 'FIX', report: 'docs/delix/verifications/2026-12-01-github-pages.md' },
    { name: 'github-pages-2', input: 'claude/github-pages', date: '2026-12-05', tier: 1, verdict: 'FIX', report: 'docs/delix/verifications/2026-12-05-github-pages.md' },
    { name: 'github-pages-3', input: 'claude/github-pages', date: '2026-12-10', tier: 3, verdict: 'ACCEPT 🔐', report: 'docs/delix/verifications/2026-12-10-github-pages.md' },
    { name: 'pr-9', input: 'PR #9', date: '2026-12-11', tier: 2, verdict: 'ACCEPT', report: 'docs/delix/verifications/2026-12-11-pr-9.md' },
  ],
}

export const SCOPE_FILES: Record<string, string> = {
  [`${SROOT}/docs/delix/STATE.json`]: JSON.stringify(SCOPE_STATE),
  [`${SCARD}/.delix/card`]: 'docs/delix/tasks/T104-x.md\n',
}

/** What the Özet view counts over the non-archived cards of SCOPE_STATE (T105 waits for merge, T107 for its Tier 3 lock). */
export const SCOPE_COUNTS = { in_progress: 1, in_review: 1, fixing: 1, gates: 2 }
