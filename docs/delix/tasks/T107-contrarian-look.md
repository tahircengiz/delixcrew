# T107 — architect job E (contrarian look, premortem): agent, brief template, spec/review/close calls, docs

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T107 | M | 2 | docs | 66 | open |

**Goal (1 sentence):** Add architect job E (contrarian look, a premortem) and its one brief template, add the job E calls with the record and metrics lines to spec, review and close, and update the EN/TR docs. `tests/contrarian_tests.sh` must be red before the change and green after. · **Spec:** `docs/delix/specs/L-contrarian-review.md#REQ-1` … `#REQ-8` (rev 4)

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `templates/contrarian-brief.md`
- Create (new test): `tests/contrarian_tests.sh`
- Modify: `agents/architect.md` (line 3, line 13, insert after line 80)
- Modify: `skills/spec/SKILL.md` (insert after line 69)
- Modify: `skills/review/SKILL.md` (insert after line 94)
- Modify: `skills/close/SKILL.md` (insert after line 44 and after line 46)
- Modify: `README.md` (lines 71, 74, 75)
- Modify: `README.tr.md` (lines 71, 74, 75)
- Modify: `site/usage.html` (lines 93, 97, 99, 104, 118, 121, 122, 132)
- Modify: `site/tr/usage.html` (lines 93, 97, 99, 104, 118, 121, 122, 132)
- Modify: `CHANGELOG.md` (insert after line 23)

## Interfaces
- Consumed: `delixcrew:architect` through the `Agent` tool (exists already; `REVIEWERS` and the hooks do not change).
- Produced:
  - Architect job E. Input: the filled brief (`Goal:`, `Decision:`, `Evidence:`, `Previous round:`). Output: `Scenario: <Goal> was not met because <one sentence>.`, at most 3 items `<n>. [risk|assumption|gap] <cause> · <path:line | command>`, each with one `Fill: <one step>` line, then a last line that is exactly `PROCEED`, `FILL GAPS: <item numbers>` or `STOP`; with no gap `No notable gap.` and `PROCEED`.
  - Template `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md`.
  - Record line `Contrarian (job E): <PROCEED|FILL GAPS|STOP> · round <1|2> · filled <k>/<n> · <one clause>`.
  - Metrics line `contrarian: <n> calls, PROCEED <a> · FILL GAPS <b> · STOP <c>, filled <k>/<m>`, or `contrarian: 0`.

## Global Constraints (verbatim from the spec, L-contrarian-review.md rev 4)
- :26 "Yeni rol ya da ajan dosyası; `scripts/common.py` `REVIEWERS` (`:12-13`) ve hook'lar değişmez (K768)."
- :31 "Job E'nin kapı olması: hükmü (`STOP` dahil) hiçbir adımı durdurmaz; kapı 1 ve kapı 2 kullanıcıdadır (K773)." (This line is in Out of scope: job E is never a gate.)
- :33-34 Personal general layer: "plugin ona dayanmaz, ona atıf yapmaz."
- :52 "`tools: Read, Grep, Glob` satırı değişmez."
- :62-66 "Şablonun alanları yalnız `Goal:` … `Decision:` … `Evidence:` … ve `Previous round:` … olur … lead sohbetteki gerekçesini, tercih ettiği seçeneği, seçeneklerin değerlendirmesini, bildiği riskleri ve sohbet özetini yazmaz (K771)."
- :81 "Kapı 1 sorusunun metni değişmez. S boy (kart = kapı 1) ve `Mode: direct` job E çağırmaz."
- :93-94 "Ekleme yalnız `:93-94` maddesinin içine yapılır; `:113-114` satırları değişmez"
- :156-159 "EN ve TR aynı içeriği taşır … İngilizce belgeler ve `agents/architect.md` "contrarian look" der; README.tr.md ve `site/tr/usage.html` "mihenk" der, ilk geçişte "(contrarian look)" ekiyle."
- :182 "Şablona sır değeri yazılmaz, yalnız konumu."
- Repo CLAUDE.md: the site allows no script except the Umami tag, and `bash tests/site_tests.sh` stays green. Agent, skill and template text is in English.

## Steps
All line numbers are against base `1bee5d9` (the code files are the same at `3421677` and later). Apply each edit as Find → Replace with the Edit tool. No Find or Replace text starts or ends with a space. An "insert" keeps the anchor line unchanged and adds new lines after it.

1. **Failing test.** Create `tests/contrarian_tests.sh` with the content below.
   - Lines marked `<<COPY>>` are lines 9-19 of `tests/lead_skill_tests.sh` (ok/bad, count, has, lacks), copied verbatim.
   - The file must be pure ASCII. Write every `\u00b7` as a backslash followed by `u00b7`. If the Write tool turns it into a raw `·`, regenerate those lines with a python3 script that uses `"\\" + "u00b7"`.

   Run `bash tests/contrarian_tests.sh; echo rc=$?`. Expect **red**: 17 `ok` lines, 65 `FAIL ` lines, `FAILED`, `rc=1`. Save the output to `.delix/evidence/red.txt`.
```bash
#!/usr/bin/env bash
# T107, Spec L: architect job E (contrarian look, a premortem), templates/contrarian-brief.md, the job E calls in the
# spec, review and close skills, the record and metrics lines, and the docs (both READMEs, both usage pages, CHANGELOG).
# Run: bash tests/contrarian_tests.sh
# has() matches whitespace-normalised (every run of spaces and newlines counts as one space), so wrapping does not
# matter. Needles are ASCII; a non-ASCII character is written \uXXXX and decoded by Python.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; FAIL=0
<<COPY>>
# first FILE WORD NEEDLE: the first occurrence of WORD in FILE is where NEEDLE starts (both normalised).
first(){ if python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    text = norm(f.read())
word, needle = (norm(a.encode("ascii").decode("unicode_escape")) for a in sys.argv[2:4])
sys.exit(0 if word in text and text.find(word) == text.find(needle) else 1)' "$ROOT/$1" "$2" "$3" 2>/dev/null
  then ok "$1 first $2 is: $3"; else bad "$1 first $2 is not: $3"; fi; }

A=agents/architect.md
has "$A" 'tools: Read, Grep, Glob'
has "$A" 'D: triage \u00b7 E: contrarian look)'
has "$A" 'runs a premortem (job E, contrarian look)'
has "$A" 'job E from `/delixcrew:spec`, `/delixcrew:review` and `/delixcrew:close`, and when the user asks for a contrarian look'
has "$A" '## E) Contrarian look'
has "$A" 'Assume the decision was carried out and the Goal was not met'
has "$A" '`<n>. [risk|assumption|gap] <cause> \u00b7 <path:line | command>`'
has "$A" '`Fill: <one step>`'
has "$A" '`PROCEED`, `FILL GAPS: <item numbers>` or `STOP`'
has "$A" '`No notable gap.`'
has "$A" 'an item may cite a command instead, and `No notable gap.` cites nothing'
has "$A" 'do not reopen its closed items'
lacks "$A" 'mihenk'

B=templates/contrarian-brief.md
has "$B" 'Job E: contrarian look (premortem).'
for F in 'Goal: <' 'Decision: <' 'Evidence: <' 'Previous round: <'; do has "$B" "$F"; done
lacks "$B" 'Rationale'
lacks "$B" 'Preferred'
has "$B" 'your reasons from the chat, the option you lean to, your weighing of the options, the risks you already see or a summary of the chat'
has "$B" '`apply`, `already there (<where>)` or `reject (<why>)`'
has "$B" 'At most 2 rounds per call point'
has "$B" 'there is no round 3'
has "$B" '`Contrarian (job E): <PROCEED|FILL GAPS|STOP> \u00b7 round <1|2> \u00b7 filled <k>/<n> \u00b7 <one clause>`'
for N in '`initiation: user_asked`' '`context: fresh`' '`use_worktree: false`' '`permission_mode: plan`' 'never `fork`' '`permissionMode: plan`'; do
  has "$B" "$N"
done

for K in "$A" "$B" skills/spec/SKILL.md skills/review/SKILL.md skills/close/SKILL.md; do
  for W in 'CHECK FIRST' 'decision changed' 'no objection'; do lacks "$K" "$W"; done
done
for K in skills/spec/SKILL.md skills/review/SKILL.md skills/close/SKILL.md; do
  has "$K" 'job E'
  has "$K" '`${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md`'
  has "$K" '`Contrarian (job E):`'
done
S=skills/spec/SKILL.md
has "$S" 'Size S and `Mode: direct` do not call job E'
has "$S" 'A `STOP` does not stop gate 1'
has "$S" 'is an `add`: ask it in the approval package (\u00a73) first'
has "$S" 'Ask for approval with AskUserQuestion: `Do you approve the spec?` \u00b7 1) approve 2) request changes.'
R=skills/review/SKILL.md
has "$R" 'not for the K297 escalation'
has "$R" 'after the summary, before the options'
has "$R" 'Run the fills that are read-only checks'
C=skills/close/SKILL.md
has "$C" 'after STATUS and CHANGELOG are written to the working tree'
has "$C" '`contrarian: <n> calls, PROCEED <a> \u00b7 FILL GAPS <b> \u00b7 STOP <c>, filled <k>/<m>`'
has "$C" '`contrarian: 0`'

for D in README.md README.tr.md; do has "$D" 'job E' 3; done
for U in site/usage.html site/tr/usage.html; do
  has "$U" 'job E' 6
  has "$U" '\u00b7 agents/architect.md</p>' 2
done
for T in README.tr.md site/tr/usage.html; do
  has "$T" 'mihenk'
  first "$T" 'mihenk' 'mihenk (contrarian look'
done
for E in README.md site/usage.html; do lacks "$E" 'mihenk'; done
has README.md 'a premortem of the spec'
has site/usage.html 'a premortem of the spec'
has CHANGELOG.md 'job E'
has CHANGELOG.md '`templates/contrarian-brief.md`'
has CHANGELOG.md '`FILL GAPS: <item numbers>`'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
```
2. **Implement.** Make only these edits.

   **A1** `agents/architect.md` line 3. Find `proposes one decision. Writes no code, changes no files.` → Replace `proposes one decision; for a decision or claim, runs a premortem (job E, contrarian look). Writes no code, changes no files.`

   **A2** Line 3. Find:
```text
`/delixcrew:dispatch` and `/delixcrew:triage`.
```
   Replace:
```text
`/delixcrew:dispatch` and `/delixcrew:triage`; job E from `/delixcrew:spec`, `/delixcrew:review` and `/delixcrew:close`, and when the user asks for a contrarian look.
```
   **A3** Line 13. Find `D: triage) and any constraints.` → Replace `D: triage · E: contrarian look) and any constraints.` Line 13 gets longer; do not re-wrap it.

   **A4** Insert after line 80 (`relative to the repo root.`): one blank line, then the block below. The existing blank line 81 and `## Always` follow it unchanged.
```text
## E) Contrarian look
Input: only the brief the lead filled from `templates/contrarian-brief.md`: `Goal:` (the success criterion),
`Decision:` (one sentence), `Evidence:` (repo-relative paths, command output, a diff path) and `Previous round:`.
There is no SPEC path, no chat history, no lead rationale and no preferred option; read the evidence and the files it
names, the reasons written in them included.
Task: a premortem. Assume the decision was carried out and the Goal was not met, and tell the most likely story in
one sentence. Look for causes from three angles: `risk` (execution: step order, environment or version, a step that
silently did not run, the way back), `assumption` (one that fails: one measurement, one sample, another cause for the
same data) and `gap` (a missing step, test or check, the channel the user sees, an option never weighed). Before you
write an item, look for its answer in the decision and the evidence; if it is there, leave the item out. Keep only
items that would change the decision if they happened, most likely and largest first.
Output: `Scenario: <Goal> was not met because <one sentence>.`, then at most 3 items, each
`<n>. [risk|assumption|gap] <cause> · <path:line | command>` with one line below it, `Fill: <one step>`: a step to
add, a check to run (with what each result shows) or a place to read, never an open-ended "think more". The last line
is exactly `PROCEED`, `FILL GAPS: <item numbers>` or `STOP` (`STOP`: the Goal cannot be reached with this decision and
fills are not enough). With no notable gap, write `No notable gap.` and `PROCEED`; never invent an item. When
`Previous round:` is filled (round 2), do not reopen its closed items; look only at the risk the change brings.
Exception to "every finding has a `path:line`" (Always): an item may cite a command instead, and `No notable gap.`
cites nothing. The verdict is advice: it opens or closes no gate.
```
   **B1** Create `templates/contrarian-brief.md`:
```markdown
# Contrarian brief (architect job E, premortem)

## For the lead (read on every call; never sent)
- Fill the brief below and call `delixcrew:architect` with the `Agent` tool: "job E: contrarian look" and the filled
  brief, nothing else. Show its output to the user as it is; below it write one line per item: `apply`,
  `already there (<where>)` or `reject (<why>)`. The verdict is advice: it opens or closes no gate.
- `FILL GAPS` and every item you accept: you do the fill (add the step, run the check and show its result, read the
  place). Ask the user first when a fill grows the scope, the cost or the outside effect. Do not send the result back
  to job E.
- At most 2 rounds per call point. No new round after `PROCEED` or `FILL GAPS`. A round 2 only when the decision
  itself was rewritten (after `STOP`, or a fill's result rewrote it): fill `Previous round:` with the closed items and
  the fills done. After round 2 the remaining items go to the user; there is no round 3.
- Write each round's result as one line in the document of the call (spec: the Decisions section; card:
  `## Review findings`; close: the closing section of STATUS):
  `Contrarian (job E): <PROCEED|FILL GAPS|STOP> · round <1|2> · filled <k>/<n> · <one clause>`.
  `<n>` is the number of items (0 for `No notable gap.`); `<k>` the items whose `Fill:` step was done (the spec, the
  card or the draft changed for that item, or the check ran and its result is in the clause or the document). The
  gate 1 approval header and the record and metrics lines themselves are no fill.
- Separate session, only when the user asks for one, in Claude Desktop: `start_session` with
  `initiation: user_asked`, `context: fresh`, `use_worktree: false` (it must see uncommitted work such as a spec
  draft) and `permission_mode: plan`; the prompt is the filled brief plus the job E method and output rule from
  `${CLAUDE_PLUGIN_ROOT}/agents/architect.md` (section E); never `fork`; the round limit applies there too. After it
  opens, call `get_session(<id>)` and check `permissionMode: plan`; otherwise call `stop_session` with its id (this
  ends its turn; the session stays open and idle) and tell the user. Without `start_session`, or when it refuses
  `permission_mode`, tell the user and call the subagent instead. A separate session gets no record line and is not
  counted: its result does not flow back.

## Brief (sent)
Job E: contrarian look (premortem).
Goal: <the success criterion: what the decision must achieve; "failed" means this did not hold>
Decision: <one sentence: the decision or the claim, as the user sees it>
Evidence: <repo-relative paths, command output, a diff path>
Previous round: <round 2 only: the closed items and the fills done; otherwise none>

Do not write here your reasons from the chat, the option you lean to, your weighing of the options, the risks you
already see or a summary of the chat. Never write a secret value; give its location.
```
   **S1** `skills/spec/SKILL.md`: insert after line 69 (`## 4. Gate 1`), before line 70. Line 70 itself stays byte-identical. Insert the block below followed by one blank line:
```text
**Contrarian look (job E), size M and L.** After the job A findings are handled and the approval package is decided,
and before the gate 1 question, fill `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` (`Goal:` the success
criterion in the spec's Goal; `Decision:` "this spec, as written, is ready for gate 1"; `Evidence:` the spec path) and
call `delixcrew:architect` with job E. Show its output and your line per item right before the gate 1 question, work
the fills into the spec, and write its `Contrarian (job E):` line into the spec's Decisions section. A fill that adds a
behaviour the spec does not state is an `add`: ask it in the approval package (§3) first. A `STOP` does not stop
gate 1: ask it as always; the decision is the user's. Size S and `Mode: direct` do not call job E.
```
   **R1** `skills/review/SKILL.md` line 94. Find `narrow the scope / accept).` → Replace it with the same text, a newline, and these continuation lines. Each line is indented two spaces, so the text stays inside the line 93-94 item.
```text
  Before the options call `delixcrew:architect` with job E: fill `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md`
  (`Goal:` the card's Goal; `Decision:` "the card's approach can reach its Goal"; `Evidence:` the card path, the last
  round's findings, the PR diff path `.delix/diff.patch` from step 1) and show its output as it is after the summary,
  before the options. Run the fills that are read-only checks and show their results; every other fill goes to the
  user as part of the options. Write its `Contrarian (job E):` line into the card's `## Review findings`. Only for
  this round-cap escalation, not for the K297 escalation after a merge (§4).
```
   **C1** `skills/close/SKILL.md` line 44. Find `the affected README section.` → Replace it with the same text, a newline, and:
```text
- **Contrarian look (job E)**, after STATUS and CHANGELOG are written to the working tree and before you propose
  lessons: fill `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` (`Goal:` the success criterion in the spec's
  Goal; `Decision:` the closing's claims in one sentence: the REQs called done, the metrics line, the lessons you will
  propose; `Evidence:` the output of `git diff -- STATUS.md CHANGELOG.md docs/delix/metrics.md` and the drift
  findings) and call `delixcrew:architect` with job E. Show its output and your line per item before the lessons
  question, work the fills into the draft, and write its `Contrarian (job E):` line into the closing section of STATUS.
```
   **C2** Line 46. Find `shared memory automatically).` → Replace it with the same text, a newline, and:
```text
- After the job E result and the user's answer on the lessons, add to the line that §2 appended to
  `docs/delix/metrics.md`, in a separate edit,
  `contrarian: <n> calls, PROCEED <a> · FILL GAPS <b> · STOP <c>, filled <k>/<m>`, or `contrarian: 0` when there was
  no call (`<m>`: the items of all calls, `<k>`: the items filled). Count the `Contrarian (job E):` lines in the spec's
  Decisions section, the spec's card files and STATUS, this closing's line included.
```
   **M1** `README.md` line 71. Find ``and produces `DESIGN.md` when neither exists. **Gate 1.**`` → Replace ``and produces `DESIGN.md` when neither exists. At M and L, before gate 1, the read-only `architect` gives a contrarian look (job E), a premortem of the spec: it assumes the spec shipped and failed, and names the likely causes with one concrete fill each, as advice; you can also ask for a contrarian look at any decision in chat (the same subagent, or a separate session when you ask for one). **Gate 1.**``

   **M2** Line 74. Find `the merged head is not the commit the reviewers saw (K297).` → Replace `the merged head is not the commit the reviewers saw (K297). When a card exceeds the round cap, a contrarian look (job E) at its approach comes before your options.`

   **M3** Line 75. Find `STATUS/CHANGELOG, metrics (cost, rounds), drift check, approved memory writes, worktree cleanup.` → Replace `STATUS/CHANGELOG, metrics (cost, rounds, job E calls and fills), drift check, a contrarian look (job E) at the closing draft before lessons are proposed, approved memory writes, worktree cleanup.`

   **N1** `README.tr.md` line 71. Find ``ikisi de yoksa `DESIGN.md` üretilir. **Kapı 1.**`` → Replace ``ikisi de yoksa `DESIGN.md` üretilir. M ve L'de kapı 1'den önce salt-okunur `architect` mihenk (contrarian look, job E) yapar, yani spec'in premortem'ini: spec uygulandı ve başarısız oldu varsayar, olası nedenleri her birine tek somut tamamlamayla tavsiye olarak yazar; mihengi sohbette her karar için sen de isteyebilirsin (aynı alt ajan ya da, istersen, ayrı oturum). **Kapı 1.**``

   **N2** Line 74. Find ``gördüğü commit değilse `escalated` (K297).`` → Replace ``gördüğü commit değilse `escalated` (K297). Kart tur sınırını aşınca seçeneklerden önce kartın yaklaşımı için mihenk (job E) çalışır.``

   **N3** Line 75. Find `STATUS/CHANGELOG, ölçüm (maliyet, tur), drift kontrolü, onaylı bellek yazımı, worktree temizliği.` → Replace `STATUS/CHANGELOG, ölçüm (maliyet, tur, job E çağrıları ve tamamlamaları), drift kontrolü, dersler önerilmeden önce kapanış taslağına mihenk (job E), onaylı bellek yazımı, worktree temizliği.`

   **U1–U8** `site/usage.html`:
   - **U1** Line 93. `and produces <code>DESIGN.md</code> when neither exists.</p></li>` → `and produces <code>DESIGN.md</code> when neither exists. At M and L, before gate 1, the architect gives a contrarian look (job E), a premortem of the spec: it assumes the spec shipped and failed and names one concrete fill per likely cause, shown to you as advice. You can also ask for a contrarian look at any decision in chat.</p></li>`
   - **U2** Line 97. `at most 3 rounds, then the decision is yours.</p></li>` → `at most 3 rounds, then the decision is yours, after a contrarian look (job E) at the card's approach.</p></li>`
   - **U3** Line 99. `a spec-to-code drift check and worktree cleanup.` → `a spec-to-code drift check, a contrarian look (job E) at the closing draft and worktree cleanup.`
   - **U4** Line 104. `templates/single-session.md · scripts/run_card.py</p>` → `templates/single-session.md · scripts/run_card.py · agents/architect.md</p>` (line 249 also ends in `run_card.py</p>`; leave it alone).
   - **U5** Line 118. `architect (+ security at Tier 3) review; Gate 1.</td>` → `architect (+ security at Tier 3) review; a contrarian look (job E); Gate 1.</td>`
   - **U6** Line 121. `at most 3 fix rounds; Gate 2.</td>` → `at most 3 fix rounds (past the cap, a contrarian look, job E); Gate 2.</td>`
   - **U7** Line 122. `metrics, drift check, worktree cleanup.</td>` → `metrics, drift check, a contrarian look (job E), worktree cleanup.</td>`
   - **U8** Line 132. `scripts/lead.py</p>` → `scripts/lead.py · agents/architect.md</p>`

   **V1–V8** `site/tr/usage.html`:
   - **V1** Line 93. `ikisi de yoksa <code>DESIGN.md</code> üretilir.</p></li>` → `ikisi de yoksa <code>DESIGN.md</code> üretilir. M ve L'de kapı 1'den önce architect mihenk (contrarian look, job E) yapar: spec uygulandı ve başarısız oldu varsayar, olası nedenleri her birine tek somut tamamlamayla sana tavsiye olarak gösterir. Mihengi sohbette her karar için sen de isteyebilirsin.</p></li>`
   - **V2** Line 97. `en çok 3 tur, sonra karar sende.</p></li>` → `en çok 3 tur, sonra karar sende; kararından önce kartın yaklaşımına mihenk (job E) uygulanır.</p></li>`
   - **V3** Line 99. `spec ile kod arasındaki sapma kontrolü, worktree temizliği.` → `spec ile kod arasındaki sapma kontrolü, kapanış taslağına mihenk (job E), worktree temizliği.`
   - **V4** Line 104. `templates/single-session.md · scripts/run_card.py</p>` → `templates/single-session.md · scripts/run_card.py · agents/architect.md</p>`
   - **V5** Line 118. `architect (+ Tier 3'te security) incelemesi; Kapı 1.</td>` → `architect (+ Tier 3'te security) incelemesi; mihenk (job E); Kapı 1.</td>`
   - **V6** Line 121. `en çok 3 düzeltme turu; Kapı 2.</td>` → `en çok 3 düzeltme turu (sınır aşılınca mihenk, job E); Kapı 2.</td>`
   - **V7** Line 122. `metrikler, sapma kontrolü, worktree temizliği.</td>` → `metrikler, sapma kontrolü, mihenk (job E), worktree temizliği.</td>`
   - **V8** Line 132. `scripts/lead.py</p>` → `scripts/lead.py · agents/architect.md</p>`

   **G1** `CHANGELOG.md` line 23. Find `a refresh never changes the view you picked.` → Replace it with the same text, a newline, and:
```text
- **Contrarian look: architect job E** (Spec L, T107): the read-only `architect` gets a job E, a premortem. From a
  brief holding only the goal, the decision and its evidence (`templates/contrarian-brief.md`), never the lead's
  reasons from the chat, it assumes the decision was carried out and failed, and names at most three likely causes,
  each with one concrete fill. The lead calls it before gate 1 at size M and L, when a card exceeds the review round
  cap, on the closing draft before lessons are proposed, and when you ask for it in chat; the lead does the fills,
  with at most two rounds per point. The verdict (`PROCEED`, `FILL GAPS: <item numbers>` or `STOP`) is advice and
  stops no gate. Each round leaves one `Contrarian (job E):` line in its document, and close counts the calls and
  fills in `docs/delix/metrics.md`. A separate session opens only when you ask for one, in plan mode.
```
3. **Green.** Run the Verification commands below and see each expected output.
4. **Commit and PR.** Commit `T107: architect job E (contrarian look, premortem), brief template, spec/review/close calls, docs`. Open a PR whose body has `## How I tested` with the red run (17 ok / 65 FAIL) and the green outputs.

## Verification command → expected output
Write all outputs to `.delix/evidence/verification.txt`.
1. `bash tests/contrarian_tests.sh | grep -c '^ok '; bash tests/contrarian_tests.sh | grep -c '^FAIL '; bash tests/contrarian_tests.sh | tail -n 1` → `82`, `0`, `ALL PASSED`
2. `for t in tests/*_tests.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done; echo suite-done` → only `suite-done`. This covers `ledger_tests.sh`, `site_tests.sh`, `approval_tests.sh`, `lead_flow_tests.sh` and `hook_tests.sh`.
3. `git diff --numstat 1bee5d9 HEAD -- CHANGELOG.md README.md README.tr.md agents/architect.md site/tr/usage.html site/usage.html skills/close/SKILL.md skills/review/SKILL.md skills/spec/SKILL.md | awk '{print $2, $3}'` → exactly these deleted-line counts:
   - `0 CHANGELOG.md`
   - `3 README.md`
   - `3 README.tr.md`
   - `2 agents/architect.md`
   - `8 site/tr/usage.html`
   - `8 site/usage.html`
   - `0 skills/close/SKILL.md`
   - `0 skills/review/SKILL.md`
   - `0 skills/spec/SKILL.md`
4. `python3 -c 'import sys; b=open(sys.argv[1],"rb").read(); print("ascii" if max(b)<128 else "non-ascii")' tests/contrarian_tests.sh` → `ascii`
5. `claude plugin validate .` → exit 0

## Review Focus
- The template body has only `Goal:`, `Decision:`, `Evidence:` and `Previous round:`. Nothing invites the lead's chat reasoning or known risks, and the head ("never sent") is clearly separate from the body ("sent").
- Premortem, not a debate: items carry one concrete `Fill:` each, the lead does the fills, at most 2 rounds per call point, no round 3; `PROCEED` and `FILL GAPS` open no new round.
- Review: the insertion sits only in the line 93-94 item, and the K297 path (lines 110-116) has no job E. Spec: line 70 is byte-identical, a gap fill that adds behaviour goes to the approval package, and `STOP` does not block gate 1.
- Close order: job E runs after STATUS/CHANGELOG are written and before the lessons; the metrics edit comes after the lessons answer and counts close's own line.
- Architect: the description is valid YAML (no `: `, no ` #`). Lines 1-80 keep their numbers. The `path:line` exception is explicit.
- TR/EN parity in 3 README rows, 6 usage spots and 2 Source lines. Python 3.9 (`first` helper).
- Not tested by text (REQ-7, the real channel): a lead step after merge, not part of this card.

## Don'ts
- Byte-identical: `skills/review/SKILL.md:113-114` (`tests/ledger_tests.sh:32-33` greps them line by line); `skills/spec/SKILL.md:70` (`Do you approve the spec?`); `agents/architect.md:4` `tools: Read, Grep, Glob`. Delete or change no other existing line in the three skills; only insert.
- Re-wrap no existing line. `agents/architect.md` lines 1-80 keep their numbers (`skills/intake/SKILL.md:43` cites architect line numbers).
- Touch nothing under docs/delix, scripts, hooks, .claude-plugin or .github, and no existing test. Do not bump the version or the site `data-version`. Add no script, asset or new element to the site; change text only.
- No `mihenk` in the English files. No reference to the personal `~/.claude` mihenk agent or skill.
- No raw non-ASCII in the test (`\uXXXX` only). No new dependency.
- If a test looks wrong, **do not change it**: stop and explain with `NEEDS_CONTEXT`.

## Report contract
At the end write `.delix/report.md` (≤ 1–2K tokens):
- Status: `DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`.
- Evidence: the red run and the five verification outputs.
- PR number.
- Assumptions.
- Remaining work: "REQ-7 real-channel check: lead, after merge".

Read only this card and spec sections 3, 4 and 6.

## Lead check (prototype on `1bee5d9`, 2026-12-20, rev 4)
An independent applier read this card's fenced blocks and Find → Replace pairs and applied them to a copy of
`1bee5d9`. Every Find occurred exactly once (34 edits). Red: 17 `ok`, 65 `FAIL ` lines and the summary `FAILED`, rc 1
(count with `grep -c '^FAIL '`, with the space: `FAILED` also starts with `FAIL`). Green: 82 `ok`, `ALL PASSED`. The
same test run against the rev 3 text of this card gives 28 `FAIL ` lines, so a rev 3 build cannot pass it. After
sha256:
- `991ed222f7d8a476e8a7ba87b47ae8058835b8afce8dff23dd8cfd678ee0138a` `templates/contrarian-brief.md`
- `c3c4cc3cb0acc76b7e23f495390b48c8f0adf633e6ed645838e4e6364add8c16` `tests/contrarian_tests.sh`
- `4192c5579650386946c55428744f48876764843f41ff1931b14a8b550010b2d0` `agents/architect.md`
- `e8911a5c7909ef0b789dfa56091e848171f314b0e61dce1d3a2e29b40b085f4b` `skills/spec/SKILL.md`
- `7b47324b7212dbeed64eab92dfe800aa81af33e5953e3b9e03cb166f4e8b50be` `skills/review/SKILL.md`
- `a979ba9491be1bfa113dac3354dec3d068a913c7c8eff1a63084729ef1c28e68` `skills/close/SKILL.md`
- `a98d7bffe66eba116659686be9d7a1f5d91be35a0a4b45c7b94e661017835b84` `README.md`
- `71336839eb5b9c11a76a3da5f59804bdd0cd39fcd0c88842041c8f6159914859` `README.tr.md`
- `9e6c3b2c02f79ca949b5441c21d5c55b81e7954c8396bcfb4382150671dc5c27` `site/usage.html`
- `d7943be8e226f56aa9497848f134bf6d34d899a55c472f2ff93239a948647361` `site/tr/usage.html`
- `f53aa9d21d92b509625500242412ae1a9b80da3decbf2b916936e7b91b299be1` `CHANGELOG.md`

The test file's `<<COPY>>` lines are `tests/lead_skill_tests.sh` lines 9-19 joined with `\n`, and every file ends with
one newline. A different sha256 is not a failure by itself; the Verification outputs decide.

## Review findings (filled by the lead)
- Round 1 (2026-12-20, sha `3f9795b`): deterministic gates green (Stop gate exit 0, CI check and test
  SUCCESS, Verification outputs as the card, all 11 after sha256 equal the lead check); qa ACCEPT (P0 0 / P1 0 / P2 0);
  security CLEAN with one Low, out-of-repo note (K418), lead reproduced on the branch tree, not on main.
