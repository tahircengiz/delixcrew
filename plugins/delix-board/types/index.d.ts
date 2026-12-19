export type Finding = { text: string; severity: string | null }

export type ReviewRound = { title: string; findings: Finding[] }

export type CardFile = { kind: string; path: string }

export type CardReport = { status: string | null; pr: number | null; summary: string }

export type TestResult = { pass: number; fail: number; tail: string[] }

/** One `cards.<T>.agents[]` record of STATE.json (Spec C §4); a field the record lacks reads as null. */
export type AgentRecord = {
  role: string
  by: string | null
  round: number | null
  sha: string | null
  verdict: string | null
  at: string | null
  branch: string | null
  session: string | null
}

/** A worktree as derive sees it (rules R5, R6). */
export type AgentRow = {
  path: string
  branch: string | null
  main: boolean
  role: string
  card: string | null
  upstream: string
  uncommitted: number | '?'
  lands: string
  opened_by: string | null
  last_round: string[]
}

/** The main checkout or a lead worktree, counted from its own STATE (R9). */
export type LeadRow = {
  path: string
  branch: string | null
  main: boolean
  source: boolean
  spec_title: string | null
  open: number
  waiting: number
  ready: number
  changed_at: number | null
  stale: boolean
}

export type WaitEntry = { card: string | null; verification: string | null; reason: string; opened_by: string | null; last_round: string[] }

export type ReadyEntry = { card: string; pr: number; sha: string | null; opened_by: string | null; last_round: string[] }

export type DoneEntry = { card: string; pr: number | null }

/** A pending git action (R10); `command` is null when the board will not write one, and `note` says why. */
export type Action = {
  kind: 'push' | 'merge' | 'remove_worktree' | 'delete_branch'
  target: string
  card: string | null
  command: string | null
  note: string
}

export type Card = {
  id: string
  title: string
  role: string
  tier: number | null
  wave: number | null
  status: string
  /** A card of an earlier spec: its file is here, current STATE does not list it; it holds no gate. */
  isArchived: boolean
  rounds: number | null
  pr: string | null
  /** Spec H REQ-3: STATE's PR field alone, without the report fallback of `pr`; scopes CI outside a card session. */
  statePr: string | null
  isMerged: boolean
  costUsd: number | null
  durationMin: number | null
  gateCount: number
  qa: string | null
  security: string | null
  approved: string | null
  gates: string[]
  files: CardFile[]
  reviewRounds: ReviewRound[]
  worktree: string | null
  branch: string | null
  report: CardReport | null
  test: TestResult | null
  /** The STATE ledger of who dispatched and who reviewed the card, in list order. */
  agents: AgentRecord[]
  /** Spec H REQ-1: the Stop gate of the card's worktree from its `.delix/test-result.txt`; null without `.delix/card` and that file, or when it is not read. */
  gate: GateState | null
}

export type Wave = { wave: number; cards: string[]; note: string }

export type Verification = {
  name: string
  date: string
  tier: number | null
  verdict: string
  qa: string | null
  security: string | null
  costUsd: number | null
  /** Spec K REQ-4: the record's `input` (a branch, a PR, a commit) and its report path; null when absent. */
  input: string | null
  report: string | null
}

export type Snapshot = {
  isDelix: boolean
  root: string
  project: string
  /** The worktree whose STATE.json is read, when it is not the main checkout. */
  source: string | null
  spec: string | null
  previous: string | null
  size: string | null
  updated: string | null
  envOwner: string | null
  waves: Wave[]
  cards: Card[]
  verifications: Verification[]
  worktreeCount: number
  agents: AgentRow[]
  leads: LeadRow[]
  /** The source STATE's queue. */
  queue: { waiting: WaitEntry[]; ready: ReadyEntry[]; done: DoneEntry[] }
  actions: Action[]
  /** The newest FETCH_HEAD mtime (s). */
  fetchedAt: number | 'never fetched'
  /** The session checkout's card when it holds `.delix/card` (Spec H REQ-2); the band and toasts then follow only it. */
  selfCard: string | null
  /** Spec H REQ-3 (K507): origin's github.com repository when `githubChecks` is on; null otherwise. */
  slug: Slug | null
  /** Spec K REQ-1 (K751): `card` with `selfCard`, `lead` when the checkout is in `leads`, else `side`; `lead` outside delix. */
  scope: 'card' | 'lead' | 'side'
  /** Spec K REQ-4: the session checkout's branch; null when detached or not in the worktree list. */
  branch: string | null
}

export type RunStatus = 'running' | 'passed' | 'failed' | 'silent'

export type Run = {
  id: string
  kind: 'bash' | 'agent'
  label: string
  command: string
  startedAt: number
  endedAt: number | null
  status: RunStatus
  isBackground: boolean
  taskId: string | null
  agentId: string | null
  outputPath: string | null
  outputSize: number
  lastGrowthAt: number
  suites: number
  pass: number
  fail: number
  tail: string[]
  expectedMs: number | null
  expectedSuites: number | null
  expectedChecks: number | null
}

export type View = 'pano' | 'bekleme' | 'kart' | 'olcum' | 'ozet'

/** The local Stop gate as read from `.delix/test-result.txt` (Spec H REQ-1). */
export type GateKind = 'none' | 'running' | 'passed' | 'failed' | 'notRun' | 'stalled'

/** `blocks` finished command blocks; the file's size and mtime as stat gave them. */
export type GateState = { state: GateKind; blocks: number; size: number; mtimeMs: number }

/** One card's gate across looks: the start seen at 0 bytes (K505) and the expected duration from history. */
export type GateTrack = { state: GateKind; startedAt: number | null; expectedMs: number | null }

/** Spec H REQ-7: what `refresh` hands wait.ts to publish this session's runs; null outside a delix project. */
export type ShareCtx = { key: string; project: string; where: string }

/** One shared run: an allowed label, numbers and times only (K523). */
export type SharedRun = { label: string; startedAt: number; pass: number; fail: number; expectedMs: number | null }

/** The `runs-1:<session id>` store value (K523). */
export type SharedEntry = { v: 1; project: string; where: string; at: number; runs: SharedRun[] }

/** Spec H REQ-3: the GitHub repository of origin (K507). */
export type Slug = { owner: string; name: string }

/** Spec H REQ-3: one PR's checks: counts by bucket (cancel counts as failed) and the first 5 failed names through `cut`. */
export type CiSummary = { pass: number; fail: number; pending: number; failed: string[] }

/** One card's last CI answer in this session: the PR asked, when, and its checks; null checks show `CI ?`. After a failed round, `last` keeps the newest answer read before it (I055). */
export type CiRow = { pr: string; at: number; checks: CiSummary | null; last?: CiSummary }

declare module 'claude-code' {
  interface PluginState {
    'delix-board': {
      snapshot: Shaped<Snapshot | null>
      runs: Shaped<Run[]>
      view: View
      selected: string | null
      now: number
      gates: Shaped<Record<string, GateTrack>>
      share: Shaped<ShareCtx | null>
      others: Shaped<SharedEntry[]>
      ci: Shaped<Record<string, CiRow>>
    }
  }
}
