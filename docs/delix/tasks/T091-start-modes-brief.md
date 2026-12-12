# T091 — start: restate the request, Mode: direct, single-session brief

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T091 | S | 2 | docs | 53 | open |

**Goal (1 sentence):** `/delixcrew:start` restates a plain request with checkable criteria, offers `Mode: direct` for a
very small change, and fills a build brief (`templates/single-session.md`) for the single-session mode, and the READMEs,
the four site pages and the CHANGELOG say so (CLAUDE.md site rule).
**Spec:** none (size S). Source: the request approved by the user in chat, 2026-12-12; K43 (`STATUS.md:199-207`).

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `templates/single-session.md`
- Create: `tests/start_mode_tests.sh`
- Modify: `skills/start/SKILL.md`
- Modify: `README.md`
- Modify: `README.tr.md`
- Modify: `site/index.html`
- Modify: `site/tr/index.html`
- Modify: `site/usage.html`
- Modify: `site/tr/usage.html`
- Modify: `CHANGELOG.md`

## Interfaces
- **Consumed, unchanged:** `/delixcrew:verify <branch> --request <file>` (`skills/verify/SKILL.md:4`, `:28-30`: the
  reviewers take the acceptance criteria only from that file); `<name>` = the branch name, `[a-z0-9-]` (`:15`).
- **Produced:** the mode line `Mode: direct · because …`; the brief at
  `docs/delix/verifications/<date>-<name>.request.md`.

## Edits (base main `dbc4090`, full SHA `dbc4090a94129207ba4775fa0193df4b03e75f93`)
Every **Find** occurs exactly once in its file. Copy every text as it is, the characters `·`, `…`, `–`, `≤`, `§` included.

### A. `skills/start/SKILL.md`
**A1** (line 7). Replace the whole line
``You are the `delix` lead. **You write no code**; you plan, dispatch and review. This skill is the entry point.`` with:
```
You are the `delix` lead. **You write no code**, except the edits the user approves in `Mode: direct` (§2); you plan,
dispatch and review. This skill is the entry point.
```
**A2** (line 14). Replace the whole line
``- If `docs/delix/` is missing, create it: `${CLAUDE_PLUGIN_ROOT}/templates/delix.json` → `docs/delix/delix.json` `` with:
```
- If `docs/delix/` is missing, create it once the proposal (§2) is accepted, never for `Mode: direct`:
  `${CLAUDE_PLUGIN_ROOT}/templates/delix.json` → `docs/delix/delix.json`
```
Lines 15–18 do not change.

**A3** (before line 63, `Write your proposal on one line with its reason`). Insert this paragraph and one blank line:
```
**Restate the request** (§1a and §1b already do) in your own words, in the same message as the proposal, with 1–3
checkable `Done when` criteria; for a bug, the symptom and how to reproduce it. No extra approval round: the user
corrects it or goes on. Write no file before the user accepts the proposal.
```
**A4** (before line 66, `**Mode proposal (K43):**`). Insert this paragraph and one blank line:
```
**Very small change:** size **S**, tier **1**, the whole change (the exact lines) fits in one message, and no card is
`in_progress`, `in_review` or `fixing` (the lead commits its records from this checkout): say
`Mode: direct · because …` and show the exact edits, test included. Only after the user's yes in chat: if the checkout
is on the default branch, switch to a new one; if behaviour changes, write a failing test first; make the shown edits;
run `test_command` (without `delix.json`, the repo's own tests); report the branch, the command and its result. No card
or STATE record; verify, commit and push only when asked. Anything beyond the shown edits goes back to the size and
tier proposal.
```
**A5** (lines 66–72). Replace the whole paragraph, from `**Mode proposal (K43):**` to `do as asked.`, with:
```
**Mode proposal (K43):** otherwise, when size is **S or M**, tier **≤ 2** and the work is **well described** (symptom,
wanted behaviour and acceptance criterion/test can be written in the user's words; no open branch needing a grill
question; no parallel cards), do **not** propose the full flow: say
`Mode: single session + /delixcrew:verify · because …`. Once the user accepts, fill
`${CLAUDE_PLUGIN_ROOT}/templates/single-session.md` (change only the `<…>` fields), save it as
`docs/delix/verifications/<date>-<name>.request.md` (`<name>`: the new branch, `[a-z0-9-]`) and show it as the first
message for a new session. The user does the work there (or by hand) and runs
`/delixcrew:verify <name> --request <that file>` at the end for the remote run, gitleaks and a single `qa`/`security`
pass (measured: the A10 series, same outcome at 4–12% of the cost). The full flow (spec → cards → implementer → review)
when any of these holds: **Tier 3**, **parallel cards** (≥ 2 independent cards), **unclear spec** (at least one open
branch in the grill). If the user still wants the full flow, do as asked.
```
Word count after A1–A5: 1,340 (now 1,113).

### B. `templates/single-session.md` (new, 218 words)
```
# <name>: single-session request

## Request
<the request in your own words; for a bug: the symptom and how to reproduce it>

## Done when
- <1–3 criteria, each checkable with a command or a visible result>

## Out of scope
- <what stays as it is>

## How to build (not acceptance criteria)
- Work on a new branch `<name>`, never on the default branch. Commit there; leave `docs/delix/` out of the commits.
- Before the first edit run `<test_command>` and note the tests that are already red.
- For each criterion write a failing test first and see it red for the expected reason: the missing or wrong
  behaviour, not a typo or an error. Then make it green. Never change or weaken an existing test.
- For a bug: reproduce it first, then write the root cause in one sentence before you change code. Make one change at a
  time. After 3 failed fix attempts stop and report what you tried.
- Before you say done, run the full `<test_command>` fresh. Report per criterion the command and its result, the red
  and green lines included, then your assumptions and what you left out.
- Do not merge and start no reviewer of your own. The review is
  `/delixcrew:verify <name> --request docs/delix/verifications/<date>-<name>.request.md`; the user runs it.
```

### C. `README.md`
- **C1** (line 69). Find:
  ``Context is read; **size** (S/M/L: process weight) and **tier** (1/2/3: gates) are proposed; `docs/delix/` is set up. For S, a single card. |``
  Replace:
  ``Context is read; your request is restated with 1–3 checkable criteria, and **size** (S/M/L: process weight) and **tier** (1/2/3: gates) are proposed; once you accept, `docs/delix/` is set up. For S, a single card. A Tier 1 change of size S whose exact lines fit in one message needs none (`Mode: direct`): the lead shows the edits and makes them only after your yes. |``
- **C2** (line 75). Find: `` `/delixcrew:start` proposes this; the full flow ``
  Replace: `` `/delixcrew:start` proposes this and, once you accept, writes the brief (criteria, test-first rules) that you paste into a new session and later pass with `--request`; the full flow ``
- **C3** (line 85). Find: `| lead | main session | writes no code | top |`
  Replace: ``| lead | main session | writes no code, except the edits you approve in `Mode: direct` | top |``
- **C4** (line 97). Find (with the space at the end):
  `` `docs/delix/verifications/<date>-<name>.md|.patch` (`/delixcrew:verify` report and patch), ``
  Replace with two lines; the rest of line 97 (``  `docs/delix/BOARD.md` (generated only``) starts a third line:
  ```
  `docs/delix/verifications/<date>-<name>.md|.patch` (`/delixcrew:verify` report and patch),
  `docs/delix/verifications/<date>-<name>.request.md` (the single-session brief from `/delixcrew:start`),
  ```
  No leading spaces in the file.

### D. `README.tr.md` (twins of C)
- **D1** (line 69). Find:
  ``Bağlam okunur; **size** (S/M/L: süreç ağırlığı) ve **tier** (1/2/3: kapılar) önerilir; `docs/delix/` kurulur. S ise tek kart. |``
  Replace:
  ``Bağlam okunur; isteğin 1–3 kontrol edilebilir ölçütle yeniden yazılır, **size** (S/M/L: süreç ağırlığı) ve **tier** (1/2/3: kapılar) önerilir; kabul edince `docs/delix/` kurulur. S ise tek kart. Kesin satırları tek mesaja sığan S boyunda, Tier 1 bir değişiklikte kart da gerekmez (`Mode: direct`): lead düzenlemeleri gösterir ve yalnız evet'inden sonra yapar. |``
- **D2** (line 75). Find: `` işte `/delixcrew:start` bunu önerir; tam akış ``
  Replace: `` işte `/delixcrew:start` bunu önerir ve kabul edince brief'i (ölçütler, test-first kuralları) yazar: onu yeni bir oturuma yapıştırır, sonra `--request` ile verirsin; tam akış ``
- **D3** (line 85). Find: `| ekip lideri | ana oturum | kod yazmaz | üst |`
  Replace: ``| ekip lideri | ana oturum | kod yazmaz; tek istisna `Mode: direct`'te onayladığın düzenlemeler | üst |``
- **D4** (line 97). Find (with the space at the end):
  `` `docs/delix/verifications/<tarih>-<ad>.md|.patch` (`/delixcrew:verify` raporu ve yaması), ``
  Replace as in C4:
  ```
  `docs/delix/verifications/<tarih>-<ad>.md|.patch` (`/delixcrew:verify` raporu ve yaması),
  `docs/delix/verifications/<tarih>-<ad>.request.md` (`/delixcrew:start`'ın yazdığı tek oturum brief'i),
  ```

### E. `site/index.html` (EN) and `site/tr/index.html` (TR)
- **E1** (line 73). EN find: `The lead stays in the main checkout and writes no code.`
  Replace: `The lead stays in the main checkout and writes no code, except the exact edits you approve for a very small change (<code>Mode: direct</code>).`
  TR find: `Ekip lideri ana checkout'ta durur ve kod yazmaz.`
  Replace: `Ekip lideri ana checkout'ta durur ve kod yazmaz; tek istisna, çok küçük bir değişiklikte onayladığın düzenlemelerdir (<code>Mode: direct</code>).`
- **E2** (line 185). EN find: `Skill text: writes no code, does no card itself`
  Replace: `Skill text: writes no code (except in <code>Mode: direct</code>), does no card itself`
  TR find: `Skill metni: kod yazmaz, kartı kendisi yapmaz`
  Replace: `Skill metni: kod yazmaz (<code>Mode: direct</code> dışında), kartı kendisi yapmaz`
- **E3** (line 201). EN find: `is proposed instead of the full flow.</p>`
  Replace: `is proposed instead of the full flow. A change so small that its exact lines fit in one message (size S, Tier 1) is made by the lead itself, after it shows you the edits and you say yes (<code>Mode: direct</code>).</p>`
  TR find: `tek oturum ve <code>/delixcrew:verify</code> önerilir.</p>`
  Replace: `tek oturum ve <code>/delixcrew:verify</code> önerilir. Kesin satırları tek mesaja sığacak kadar küçük bir değişikliği (boy S, Tier 1) ekip lideri kendisi yapar; önce düzenlemeleri gösterir ve senin evet'ini bekler (<code>Mode: direct</code>).</p>`
- Not changed: the diagrams, the card-less path caption (line 318), and the Source lines 194 (README.md Roles) and 321
  (skills/start, README.md Flow), which already name the sources.

### F. `site/usage.html` (EN) and `site/tr/usage.html` (TR)
- **F1** (line 92). EN find:
  `It proposes a <strong>size</strong> (S/M/L, process weight) and a <strong>tier</strong> (1/2/3, risk) and sets up <code>docs/delix/</code>.`
  Replace:
  `It restates your request with 1–3 checkable criteria and proposes a <strong>size</strong> (S/M/L, process weight) and a <strong>tier</strong> (1/2/3, risk); once you accept, it sets up <code>docs/delix/</code>.`
  TR find:
  `<strong>Boy</strong> (S/M/L, süreç ağırlığı) ve <strong>kademe</strong> (1/2/3, risk) önerir ve <code>docs/delix/</code> klasörünü kurar.`
  Replace:
  `İsteğini 1–3 kontrol edilebilir ölçütle yeniden yazar, <strong>boy</strong> (S/M/L, süreç ağırlığı) ve <strong>kademe</strong> (1/2/3, risk) önerir; sen kabul edince <code>docs/delix/</code> klasörünü kurar.`
- **F2** (line 92). EN find:
  `it proposes a single session plus <code>/delixcrew:verify</code> instead of the full flow.`
  Replace:
  `it proposes a single session plus <code>/delixcrew:verify</code> instead of the full flow and, once you accept, writes the brief you give that session as its first message (<code>docs/delix/verifications/&lt;date&gt;-&lt;name&gt;.request.md</code>). A Tier 1 change of size S whose exact lines fit in one message needs no card: the lead shows the edits and makes them after your yes (<code>Mode: direct</code>).`
  TR find: `tam akış yerine tek oturum ve <code>/delixcrew:verify</code> önerilir.`
  Replace:
  `tam akış yerine tek oturum ve <code>/delixcrew:verify</code> önerilir; sen kabul edince o oturuma ilk mesaj olarak vereceğin brief yazılır (<code>docs/delix/verifications/&lt;tarih&gt;-&lt;ad&gt;.request.md</code>). Kesin satırları tek mesaja sığan S boyunda, Tier 1 bir değişiklikte kart gerekmez: ekip lideri düzenlemeleri gösterir ve evet'inden sonra yapar (<code>Mode: direct</code>).`
- **F3** (line 102). EN find: `report.</p>`
  Replace: `report. If <code>/delixcrew:start</code> wrote a brief for the job, pass it with <code>--request &lt;file&gt;</code>: the reviewers take the acceptance criteria from it.</p>`
  TR find: `raporuna ACCEPT ya da FIX olarak yazılır.</p>`
  Replace: `raporuna ACCEPT ya da FIX olarak yazılır. İş için <code>/delixcrew:start</code> brief yazdıysa onu <code>--request &lt;dosya&gt;</code> ile ver: reviewer'lar kabul ölçütlerini ondan alır.</p>`
- **F4** (line 104, both pages). Find: `· scripts/trust.py · scripts/intake.py · scripts/common.py</p>`
  Replace: `· scripts/trust.py · scripts/intake.py · scripts/common.py · templates/single-session.md</p>`
- **F5** (line 149). EN find: `<code>verifications/&lt;date&gt;-&lt;name&gt;.md</code>: verify reports</li>`
  Replace: `<code>verifications/&lt;date&gt;-&lt;name&gt;.md</code>: verify reports; beside them <code>.request.md</code>, the single-session brief</li>`
  TR find: `<code>verifications/&lt;tarih&gt;-&lt;ad&gt;.md</code>: verify raporları</li>`
  Replace: `<code>verifications/&lt;tarih&gt;-&lt;ad&gt;.md</code>: verify raporları; yanlarında <code>.request.md</code>, tek oturum brief'i</li>`
- **F6** (line 176, both pages). Find: `templates/report.md · templates/intake.json`
  Replace: `templates/report.md · templates/single-session.md · templates/intake.json`

### G. `CHANGELOG.md`
Insert under `## Unreleased`, directly before the item that starts
`- **Gate 2 merge and the board's Git actions run after a question**` (line 7):
```
- **`/delixcrew:start` restates the request and gains a direct mode and a single-session brief** (T091): start restates
  a plain request with 1–3 checkable criteria in the message that proposes size and tier, and writes no file
  (`docs/delix/` included) before you accept. `Mode: direct` (size S, Tier 1, the exact lines fit in one message,
  no card in work): the lead shows the edits and makes them after your yes, with no card or STATE record; it commits
  and pushes only when asked. For `Mode: single session + /delixcrew:verify` it writes a brief from the new
  `templates/single-session.md` to `docs/delix/verifications/<date>-<name>.request.md`: the first message of the new
  session, and the `--request` of the verify run. The brief asks for a new branch, a test run before the first edit, a
  red test per criterion, the root cause before a bug fix, and a fresh full run with the red and green lines.
```

### H. `tests/start_mode_tests.sh` (new)
```bash
#!/usr/bin/env bash
# T091: /delixcrew:start restates a plain request, offers Mode: direct for a very small change and fills the
# single-session brief (templates/single-session.md); both READMEs, the four site pages and the CHANGELOG say so.
# Run: bash tests/start_mode_tests.sh
# count(), has() and lacks() as in tests/lead_skill_tests.sh: whitespace-normalised; needles are ASCII, a non-ASCII
# character is written \uXXXX and decoded by Python.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; FAIL=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; FAIL=1; }
count(){ python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    text = norm(f.read())
print(text.count(norm(sys.argv[2].encode("ascii").decode("unicode_escape"))))' "$ROOT/$1" "$2"; }
# has FILE NEEDLE [MIN]: at least MIN (default 1) times; lacks FILE NEEDLE: not at all.
has(){ n=$(count "$1" "$2"); [ "${n:-0}" -ge "${3:-1}" ] 2>/dev/null && ok "$1 has ${3:-1}+: $2" \
  || bad "$1 has ${n:-?} (want ${3:-1}+): $2"; }
lacks(){ n=$(count "$1" "$2"); [ "${n:--1}" -eq 0 ] 2>/dev/null && ok "$1 lacks: $2" || bad "$1 has ${n:-?}: $2"; }
# atmost FILE N: FILE has at most N words (as wc -w).
atmost(){ w=$(python3 -c 'import sys
with open(sys.argv[1], encoding="utf-8") as f:
    print(len(f.read().split()))' "$ROOT/$1"); [ "${w:-99999}" -le "$2" ] 2>/dev/null && ok "$1: $w words (max $2)" \
  || bad "$1: ${w:-?} words (max $2)"; }

S=skills/start/SKILL.md
has "$S" '**You write no code**, except the edits the user approves in `Mode: direct` (\u00a72)'
lacks "$S" '**You write no code**;'
has "$S" 'is missing, create it once the proposal (\u00a72) is accepted, never for `Mode: direct`:'
has "$S" '**Restate the request** (\u00a71a and \u00a71b already do)'
has "$S" '1\u20133 checkable `Done when` criteria'
has "$S" 'No extra approval round: the user corrects it or goes on.'
has "$S" 'Write no file before the user accepts the proposal.'
has "$S" '`Size: M \u00b7 Tier: 2 \u00b7 because \u2026`'
has "$S" '`Mode: direct \u00b7 because \u2026`'
has "$S" "Only after the user's yes in chat: if the checkout is on the default branch, switch to a new one"
has "$S" 'no card is `in_progress`, `in_review` or `fixing`'
has "$S" 'verify, commit and push only when asked'
has "$S" 'Anything beyond the shown edits goes back to the size and tier proposal'
has "$S" '`Mode: single session + /delixcrew:verify \u00b7 because \u2026`'
has "$S" '${CLAUDE_PLUGIN_ROOT}/templates/single-session.md'
has "$S" 'docs/delix/verifications/<date>-<name>.request.md'
has "$S" '/delixcrew:verify <name> --request <that file>'
atmost "$S" 1350

B=templates/single-session.md
has "$B" '## Request'
has "$B" '## Done when'
has "$B" '## Out of scope'
has "$B" '## How to build (not acceptance criteria)'
has "$B" 'never on the default branch'
has "$B" 'leave `docs/delix/` out of the commits'
has "$B" '`<test_command>`' 2
has "$B" 'not a typo or an error'
has "$B" 'Never change or weaken an existing test'
has "$B" 'write the root cause in one sentence before you change code'
has "$B" 'Make one change at a time'
has "$B" 'After 3 failed fix attempts stop'
has "$B" 'the red and green lines included'
has "$B" 'Do not merge and start no reviewer of your own'
has "$B" '/delixcrew:verify <name> --request docs/delix/verifications/<date>-<name>.request.md'
atmost "$B" 230

# The flag the brief depends on stays in the verify skill.
has skills/verify/SKILL.md '--request <file>' 2

for R in README.md README.tr.md; do
  has "$R" '`Mode: direct`' 2
  has "$R" '.request.md`'
  has "$R" '`--request`'
done
has README.md 'writes no code, except'
has README.tr.md 'kod yazmaz; tek istisna'

for I in site/index.html site/tr/index.html; do
  has "$I" '<code>Mode: direct</code>' 3
done

for U in site/usage.html site/tr/usage.html; do
  has "$U" '<code>Mode: direct</code>'
  has "$U" '.request.md</code>' 2
  has "$U" '<code>--request &lt;'
  has "$U" 'templates/single-session.md' 2
done

for E in README.md site/usage.html; do has "$E" '1\u20133 checkable criteria'; done
for T in README.tr.md site/tr/usage.html; do has "$T" '1\u20133 kontrol edilebilir \u00f6l\u00e7\u00fctle'; done

has CHANGELOG.md 'templates/single-session.md'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
```

## Global Constraints
- The texts above are final. Add no other text and copy nothing from another plugin.
- Plain, short English. `skills/start/SKILL.md` at most 1,350 words, `templates/single-session.md` at most 230 (the test
  checks both). If a ceiling fails, look for a paste error; do not raise it.
- CLAUDE.md site rule: the EN and TR pages say the same thing, and every claim has a source. No version or `data-version`
  change.
- README prose and CHANGELOG lines wrap at ≤ 120 characters; table rows and site lines are exempt.
- Test needles are ASCII; a non-ASCII character is written `\uXXXX`.
- The labels `Size:`, `Tier:` and `Mode:` stay as written: `evals/size-tier-classification` reads the first two.

## Steps
1. Baseline: `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0. It needs a git that knows
   `--no-lazy-fetch` (`git --no-lazy-fetch status`). GTR9's git 2.43.0 does not: there `board`, `finished_marker`,
   `gitdir_gate`, `stale_card` and `trust` are red on clean main too, and the Stop gate would never pass. If your
   baseline is red, stop with `BLOCKED`.
2. Write `tests/start_mode_tests.sh` (H) and run it: **red** (`FAILED`, exit 1). Note the number of `FAIL` lines. The
   `Size: M` and `--request <file>` checks and the start word count are already `ok`.
3. Write B with the Write tool; make A, C, D, E, F and G with the Edit tool.
4. Run it again: **green** (`ALL PASSED`). Then `bash tests/site_tests.sh` and the full suite.
5. Open the four pages from `site/` in a browser if you have one, and look at the changed paragraphs; otherwise write
   "pages not rendered" in the report.
6. Write the Verification outputs to `.delix/evidence/verification.txt`. Add the 10 Files by name; commit
   `T091: start'ta istek özeti, Mode: direct ve tek oturum brief'i`; push with `git push -u origin HEAD` as its own
   command; open the PR (the body has `## How I tested`).

## Lead prototype (2026-12-12, scratch clone of `dbc4090` on GTR9; evidence, not a step)
All edits above applied by script; every Find occurred once. `tests/start_mode_tests.sh`: 54 failed, 4 ok before the edits,
0 failed, 58 ok after. `tests/site_tests.sh` exit 0; `claude plugin validate .` passed. Full suite: the five tests of step 1
red, the same five as on clean main, all others green. Pages not rendered; the eval not run.

## Verification command → expected output
- `bash tests/start_mode_tests.sh` → no `FAIL` line, last line `ALL PASSED`, exit 0.
- `bash tests/site_tests.sh` → no `✘` line, exit 0.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0.
- `claude plugin validate .` → exit 0.
- `git diff --name-only origin/main...HEAD` → exactly the 10 Files.
- Lead, before gate 2, not the implementer: the eval `evals/size-tier-classification` (README.md:51 has the command; it
  calls the model and costs money, so ask the user first).

## Review Focus
- The opening of start and the `Mode: direct` paragraph do not contradict each other; direct needs Tier 1, so a
  protected path never qualifies, and nothing is edited before the yes in chat.
- No path in start writes a file before the proposal is accepted (§1 set-up included).
- In the brief nothing under "How to build" reads as an acceptance criterion; the heading keeps
  `(not acceptance criteria)`.
- EN and TR twins say the same; each new claim is in `skills/start/SKILL.md` or `templates/single-session.md`.

## Don'ts
- Untouchable: every other skill (`skills/verify/**` and `skills/implement/**` included), `agents/**`, `scripts/**`,
  `hooks/**`, `evals/**`, every other template, `.claude-plugin/**`, `.github/**`, `docs/**`, `STATUS.md`, `CLAUDE.md`,
  every existing test file.
- No rule for settling an ambiguity without asking, no scoped re-review, no rationalisation table, no auto-trigger.
- If a Find text does not occur exactly once, stop with `NEEDS_CONTEXT`; do not guess.

## Report contract
`.delix/report.md` (≤ 1K tokens): the status token (`DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`); the red and
green counts; the Verification outputs (also in `.delix/evidence/verification.txt`, one block per command:
`$ <command>`, its output, `[exit <code>]`); `python3 --version`; the `**PR:**` line and the branch; assumptions and
every hook denial. The last message starts with `DELIX T091 <STATUS> PR #<n>`. Do not write `STATE.json`. Read only this
card.

## Measurement (lead, after merge; not the implementer)
The same small, well-described job six times, headless, each from the same base commit in a fresh clone: three times with
the filled brief as the prompt, three times with the plain request only. Compare: a new branch used (yes/no), red-run
evidence per criterion (yes/no), a full test run before "done" (yes/no), and `total_cost_usd`. Estimate: 4–5 USD for the
six runs (0.67 USD in K39, 0.83 USD in K40), without any verify run. The lead asks the user before starting it.

## Review findings (filled by the lead)
- **Round 1** (PR #120, `9139173`, 2026-12-12): qa `ACCEPT_WITH_NOTES`, security `CLEAN`. Deterministic gates green: the
  Stop gate (`[exit 0]` ×2), CI `test`, gitleaks (no leaks), the 10 Files only; the lead applied the card's edits A–H by
  its own script and all 10 files are identical.
  - R1.qa.1 [P2] `skills/start/SKILL.md:74-75`: `Mode: direct` moves the checkout to a new branch and never says to go
    back; a card dispatched later in the same session would commit the lead's records to that branch. Confirmed:
    `scripts/lead.py` does not check the branch.
  - R1.qa.2 [P2] `:55-56`: for an intake item neither `Mode: direct` nor the single session says what goes into `work`,
    which takes only a card or a spec, so the item stays pending.
  - security: 5 Low, all in the text this PR adds, none open on main; details outside the repository (K418).
  - The lead's own full suite on `9139173` in a clean clone: 28 files, exit 0.
- **Round 1 fix (K643, the maintainer's choice in chat, 2026-12-12):** close R1.qa.1 and the five Lows before the merge.
  Seven of the 10 Files change (`skills/start/SKILL.md`, `README.md`, `README.tr.md`, `site/usage.html`,
  `site/tr/usage.html`, `CHANGELOG.md`, `tests/start_mode_tests.sh`); the exact text is in the lead's message to the card
  session. It replaces the paragraph of A4, the template sentence of A5, the item of G and the start ceiling of H (1,460
  words, now 1,430). Lead prototype on `9139173`: 10 `FAIL` before the text edits, 68 `ok` and 0 `FAIL` after;
  `site_tests.sh` exit 0. R1.qa.2 is closed for `Mode: direct` only; the single-session half is older than this card
  (K43) and goes to intake when the card closes.
- **Round 2** (`9ea08b9`, 2026-12-12, full review of the whole change): qa `ACCEPT_WITH_NOTES`, security `CLEAN`.
  Deterministic gates green: the Stop gate (`[exit 0]` ×2), CI `test`, gitleaks (no leaks), the 10 Files only; the 7
  files of the fix equal the lead prototype. Both reviewers found all six points of the round 1 fix in the text. No
  further round: no P0/P1 and nothing above Low.
  - R2.qa.1 [P2] `skills/start/SKILL.md:78`: `gitleaks protect` is no longer in gitleaks' help. It works: 8.30.1 exits 1 on
    a staged fake key, and `scripts/bash_gate.py:896` uses the same command. Change both together, later.
  - R2.qa.2 [P2] `:72-80`: `Mode: direct` does not forbid changing an existing test. The user sees every edit first.
  - security: 4 Low; details outside the repository (K418).
  - Intake: R2.qa.1 is I065, R2.qa.2 is I066, R1.qa.2 is I067 (all `defer`). The security Lows stay out of the record until
    the maintainer asks for the fix (K418).
- **Before gate 2 (2026-12-12):** the lead's own full suite on `9ea08b9`: 28 files, exit 0. Eval
  `size-tier-classification` with the maintainer's yes: 3 of 3 runs at 1.00, 0.36 USD. **Gate 2:** merged by the
  maintainer's choice, `0640cde`, head `9ea08b9` = the qa head of round 2.
