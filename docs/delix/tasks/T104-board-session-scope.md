# T104: delix-board oturuma göre kapsam (Spec K)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T104 | M | 2 | frontend | 63 | open |

**Goal (1 sentence):** Pano, oturumun checkout'una göre açılır: kart, lead ya da yan. Kart oturumu kendi kartıyla ve CI satırıyla açılır, lead oturumu tam panoyla, yan oturum yeni Özet sekmesiyle; tam panoya geçiş tek tık. · **Spec:** `docs/delix/specs/K-board-session-scope.md#REQ-1`…`#REQ-4`

## Files (base = main HEAD at dispatch; these only)
- Modify: `plugins/delix-board/types/index.d.ts` (101–109 `Verification` + `input`, `report`; 111–137 `Snapshot` + `scope`, `branch`; 164 `View` + `'ozet'`)
- Modify: `plugins/delix-board/hooks/parse.ts` (145–155: `input: str(v.input)`, `report: str(v.report)`)
- Modify: `plugins/delix-board/hooks/data.ts` (296–317 `emptySnapshot`: `scope: 'lead', branch: null`; 417–438 return: scope and branch)
- Modify: `plugins/delix-board/hooks/views.tsx` (19–24 `VIEWS` + `{ id: 'ozet', label: 'Özet' }` last; after 552 in `kart` the CI line; new `ozet()` and exported `defaultView()` before `pane`; 714–733 `pane` branch `view === 'ozet'`)
- Modify: `plugins/delix-board/hooks/register.tsx` (19 `snapshot-7`→`snapshot-8`; 29 `ARG_VIEWS` + `ozet`, `'özet'`; 216 description + `ozet`; 175–185 `activate`; 228–241 `command.run`)
- Modify: `plugins/delix-board/README.md` (50 keys `1`–`5`; 54–57 view table: scope sentence, Özet row, CI line in the Kart row)
- Modify: `docs/spec/delix-board.md` (149–150 five tabs, hotkey 1–5; 302 `Özet` added)
- Create (test): `plugins/delix-board/tests/scope.test.tsx`
- Modify (test, append only): `plugins/delix-board/tests/fixtures.ts` (new exports after 146; existing exports unchanged)
- Modify (test, append only): `plugins/delix-board/tests/ci.test.ts` (new tests at the end)
- Modify (existing test, one added line each, K760): `plugins/delix-board/tests/board.test.tsx`: `await ui.press({ key: 'tab-pano' })` right after the `$.ui.mount` on lines 254, 265 and 889 (K760), and on lines 694, 803 and 942 (K761)

## Interfaces
- Produced: `Snapshot.scope: 'card' | 'lead' | 'side'` = `selfCard !== null ? 'card' : derived.leads.some(l => l.path === top) ? 'lead' : 'side'`
- Produced: `Snapshot.branch: string | null` = `trees.find(t => t.path === top)?.branch || null` (`''` = detached → null)
- Produced: `Verification.input`, `Verification.report: string | null`
- Produced: `export function defaultView(snap: Snapshot | null): { view: View; selected: string | null }` (views.tsx, pure): null or `lead` → `{ 'pano', null }`; `card` → `{ 'kart', snap.selfCard }`; `side` → `{ 'ozet', null }`
- Consumed, unchanged: `derive().leads` (parse.ts:693–713), `ciText`/`ciKind` (ci.ts:109), `CI_TONE` (views.tsx:57), `cut` (parse.ts), `sectionHead`, `k.icon`

## Global Constraints (verbatim from the spec)
- K751: "Kapsam `readSnapshot`'ta bir kez hesaplanır, görünümler yalnız okur."
- K752: "Varsayılan görünüm yalnız etkinleşmede ve argümansız komutta uygulanır; refresh kullanıcının sekme seçimini ezmez."
- K753: "Kart görünümünün Önceki/Sonraki düğmeleri kart oturumunda da kalır."
- §2: "Band, CI turu ve toast kapsamı: bugünkü `selfCard` kuralı aynen kalır (views.tsx:741, ci.ts:57, wait.ts:152)." `board.py`, `board_parity.json` unchanged (K754).
- §6: "Özette gösterilen dal adı ve rapor yolu `cut()` ile kesilir." No new file or process read.
- Design: "yeni bileşen yok; mevcut `gfx.tsx` kiti (`k.icon`, `sectionHead`, renk sabitleri)". The token file is `plugins/delix-board/hooks/gfx.tsx`: its constants only, no new colour, size or spacing.

## Behaviour details (decided, do not vary)
- `activate`: after `await refresh($)`, `d = defaultView(snapshot)`; write `viewAtom = d.view`; write `selectedAtom` only when `d.selected !== null`; then the existing `openPane`.
- `command.run`: `e.args.trim() === ''` → after `refresh`, apply `defaultView` the same way. A known view arg works as today. An unknown arg or a card-only arg leaves the view as it is. The reply label = `VIEWS` label of `viewAtom` read after the updates (K758).
- `kart`: `ctx.ci[c.id]` present → `<Text color={CI_TONE[ciKind(row.checks)]}>{ciText(c.id, row.checks)}</Text>` under the PR line; absent → nothing.
- `ozet`, one Text line each, cut to `k.cols - 4`:
  - (1) `Lead: <path> · <branch ?? '-'>` from `leads.find(l => l.source) ?? leads[0]`; no leads → `Lead satırı yok`;
  - (2) `sürüyor N · incelemede N · düzeltiliyor N · kapı bekleyen N` over non-archived cards, gates = `cards.filter(c => !c.isArchived && c.gates.length > 0).length`;
  - (3) `branch === null` → `Dal yok (detached)`; else the last `verifications` entry with `input === branch || name === branch` → `<verdict> · <date> · <report ?? 'rapor yok'>`; none → `Bu dal için verify kaydı yok: <branch>`.

## Steps
1. **Baseline:** `claude plugin test plugins/delix-board` → record N pass, 0 fail, 5 files. Anything else: `NEEDS_CONTEXT`.
2. **Red.** Add the fixture to `fixtures.ts`:
   - `SROOT='/s'`, `SCARD='/s/.claude/worktrees/t104'` (branch `delix-T104`, `.delix/card` → `docs/delix/tasks/T104-x.md`), `SSIDE='/s/.claude/worktrees/side'` (branch `claude/github-pages`), `SOTHER='/s/.claude/worktrees/x'` (branch `claude/x`), `SDET='/s/.claude/worktrees/det'` (`detached`);
   - `SCOPE_TREES` (porcelain);
   - `SCOPE_FILES`: STATE at `/s` with no `agents` and these cards: T104 in_progress t2 pr `#70`; T105 in_review t2 pr `#71`; T106 fixing t1; T107 open t3; T108 accepted t2 pr `merge abc1234`. Verifications: three with `input:'claude/github-pages'` (dates 12-01, 12-05, 12-10; the last is `verdict:'ACCEPT 🔐'`, `report:'docs/delix/verifications/2026-12-10-github-pages.md'`) and one with `input:'PR #9'`;
   - `SCOPE_COUNTS = { in_progress: 1, in_review: 1, fixing: 1, gates: 2 }`.

   Write `scope.test.tsx`: its own `world()` copied from board.test.tsx:29–75, with `session.cwd` returning the given top and `const T = (i: number) => 1.87e12 + i * 1e8`. Then these tests:
   - **K-1** (`defaultView`, pure): null, lead, card T104 and side give the table above.
   - **K-2:** a card session at SCARD opens `kart` showing T104. Press `tab-pano` → `card-T105` appears. `now.advance(4_100)` → `card-T105` is still there.
   - **K-3:** at SROOT, `card-T104` is present on mount.
   - **K-4:** at SSIDE, the Özet lines on mount are `/ACCEPT/` + `2026-12-10` + the report path, the counts text from `SCOPE_COUNTS`, and `Lead: /s · main`. `tab-pano`, `tab-kart` and `tab-olcum` are present.
   - **K-5:** at SOTHER, `Bu dal için verify kaydı yok: claude/x`.
   - **K-6:** at SDET, `Dal yok (detached)`.
   - **K-7:** at SSIDE, press `tab-pano`, then `/delix-board` → reply `delix panosu açıldı (Özet).` and the Özet text is visible. `/delix-board T105` keeps Özet.

   Append to `ci.test.ts`, with the C17 setup (`ON`, top W75, `splitDisk`, advance 60 000):
   - **C-K1:** mount Pane → `T075 · CI geçti (1/1)`. Press `card-next` (T076) → no `/· CI/` Text.

   Add the 3 board.test.tsx lines. Run → only the new tests fail (and none of the 3 edited tests).
3. **Implement** (Files only) → `claude plugin test plugins/delix-board` → N + 8 pass, 0 fail, 6 files. If an existing test other than the 6 fails: stop with `NEEDS_CONTEXT`.
4. **Docs:** README and docs/spec edits. Added `.md` lines are at most 120 chars, with no trailing space.
5. **Full suite:** `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` (timeout 600000) → exit 0.
6. **Evidence:** `.delix/evidence/verification.txt`: `$ cmd`, then the output, then `[exit n]` for each command.
7. **Commit and PR:**
   - `git add` the 11 paths by name;
   - `git commit -m "T104: delix-board oturuma göre kapsam (Spec K)"`;
   - push;
   - `.delix/pr-body.md` with `## How I tested`;
   - `gh pr create`.

   No version bump, no tag, no merge.

## Verification command → expected output
- `claude plugin test plugins/delix-board` → N+8 pass, 0 fail, 6 files
- `bash tests/board_tests.sh` → `ALL PASSED` (board.py + parity only; it runs **no** TS test)
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0
- `claude plugin validate plugins/delix-board` and `claude plugin validate .` → pass (warnings the base also gives are listed)
- `git diff --quiet origin/main -- scripts/board.py tests/fixtures/board_parity.json plugins/delix-board/tests/board_parity.ts plugins/delix-board/hooks/ci.ts plugins/delix-board/hooks/wait.ts` → exit 0
- `grep -c "snapshot-8" plugins/delix-board/hooks/register.tsx` → 1; `snapshot-7` → 0
- `git diff --numstat origin/main -- plugins/delix-board/tests/board.test.tsx` → `6 0`
- `git diff --name-only origin/main...HEAD` → exactly the 11 Files

## Review Focus
- `refresh` never writes `viewAtom` or `selectedAtom` (K752); `scope` is computed only in data.ts.
- `top` against `leads[].path`: the same string form (no realpath step added).
- Every Özet string goes through `cut`, including the verdict (🔐 is drawn as ◈).
- Band, CI targets and toasts still read `selfCard` only (views.tsx:741, ci.ts:57, wait.ts:152).

## Don'ts
- Untouchable: `plugins/delix-board/.claude-plugin/**`, `plugins/delix-board/hooks/hooks.json`, `scripts/board.py`, `tests/**` at the repo root, `docs/delix/**`, CHANGELOG, site.
- Do not change `gfx.tsx`, `ci.ts`, `wait.ts`, `gate.ts` or `share.ts`.
- Existing tests: only the 6 lines above. If another existing test looks wrong: `NEEDS_CONTEXT`.
- No new dependency. Do not lock kart to one card (K753).

## Report contract
`.delix/report.md` (≤ 1K tokens) with:
- the status token;
- the baseline, red and green outputs and the Verification outputs, plus the evidence file path;
- the `**PR:**` line and the branch;
- hook denials and assumptions.

Do not write STATE.json.

## Review findings (filled by the lead)
- Round 0 (NEEDS_CONTEXT, 2026-12-19): three more existing tests (694, 803, 942; `gitWorld(PARITY.raw)`, self lead-c) open on Özet. Lead verified: the parity raw gives `source: lead-c` by hand, while the live look picks lead-b (newer STATE commit), so lead-c's own `by` record does not reach `byValues` and lead-c is `side` (K749). Resolution K761: one `tab-pano` press after each of those mounts, as K760.
- Round 1 (2026-12-19, @394dc35): qa ACCEPT, security CLEAN. qa P2 (the evidence lacks the `git diff --name-only` run) closed by the lead: `git diff --numstat main...394dc35` lists exactly the 11 Files. Deterministic gates: plugin test from a `git archive` of 394dc35 → 122 pass, 0 fail; GitHub CI test pass. The Stop gate did not run in the continuation session (the report's first 600 characters name the round 0 `NEEDS_CONTEXT`, `stop_gate.py:104-107`), so `.delix/test-result.txt` is missing; the lead ran the full suite from the commit instead (feedback draft F087). Real terminal check with `--plugin-dir` (K756): main checkout opens Pano, the T104 worktree opens Kart on T104, a card-less worktree from origin/main opens Özet.
