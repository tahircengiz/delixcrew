# T107 — architect job E (contrarian look): agent, brief template, spec/review/close calls, docs

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T107 | M | 2 | docs | 66 | open |

**Goal (1 sentence):** Add architect job E (contrarian look) and its one brief template, add the job E calls with the record and metrics lines to spec, review and close, and update the EN/TR docs. `tests/contrarian_tests.sh` must be red before the change and green after. · **Spec:** `docs/delix/specs/L-contrarian-review.md#REQ-1` … `#REQ-8`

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
  - Architect job E. Input: the filled brief. Output: at most 3 items `[counter|check|missed] <item> · <path:line | command>`, then a last line that is exactly `PROCEED`, `CHECK FIRST: <one step>` or `STOP`.
  - Template `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md`.
  - Record line `Contrarian (job E): <PROCEED|CHECK FIRST|STOP> · decision changed: <yes (<label> <n>)|no> · <one clause>`.
  - Metrics line `contrarian: <n> calls, PROCEED <a> · CHECK FIRST <b> · STOP <c>, decision changed <d>`, or `contrarian: 0`.

## Global Constraints (verbatim from the spec, L-contrarian-review.md)
- :20 "Yeni rol ya da ajan dosyası; `scripts/common.py` `REVIEWERS` (`:12-13`) ve hook'lar değişmez (K768)."
- :25 "Job E'nin kapı olması: hükmü (`STOP` dahil) hiçbir adımı durdurmaz; kapı 1 ve kapı 2 kullanıcıdadır (K773)." (This line is in Out of scope: job E is never a gate.)
- :27-28 Personal general layer: "plugin ona dayanmaz, ona atıf yapmaz."
- :41 "`tools: Read, Grep, Glob` satırı değişmez."
- :50-52 "Şablonun alanları yalnız `Decision:` … ve `Evidence:` … olur … lead sohbetteki gerekçesini, tercih ettiği seçeneği, seçeneklerin değerlendirmesini ve sohbet özetini yazmaz (K771)."
- :62-63 "kapı 1 sorusunun metni değişmez. S boy (kart = kapı 1) ve `Mode: direct` job E çağırmaz."
- :73-74 "Ekleme yalnız `:93-94` maddesinin içine yapılır; `:113-114` satırları değişmez"
- :131-134 "EN ve TR aynı içeriği taşır … İngilizce belgeler ve `agents/architect.md` "contrarian look" der; README.tr.md ve `site/tr/usage.html` "mihenk" der, ilk geçişte "(contrarian look)" ekiyle."
- :157 "Şablona sır değeri yazılmaz, yalnız konumu."
- Repo CLAUDE.md: the site allows no script except the Umami tag, and `bash tests/site_tests.sh` stays green. Agent, skill and template text is in English.

## Steps
All line numbers are against base `1bee5d9`. Apply each edit as Find → Replace with the Edit tool. No Find or Replace text starts or ends with a space. An "insert" keeps the anchor line unchanged and adds new lines after it.

1. **Failing test.** Create `tests/contrarian_tests.sh` with the content below.
   - Lines marked `<<COPY>>` are lines 9-19 of `tests/lead_skill_tests.sh` (ok/bad, count, has, lacks), copied verbatim.
   - The file must be pure ASCII. Write every `\u00b7` as a backslash followed by `u00b7`. If the Write tool turns it into a raw `·`, regenerate those lines with a python3 script that uses `"\\" + "u00b7"`.

   Run `bash tests/contrarian_tests.sh; echo rc=$?`. Expect **red**: 5 `ok` lines, 48 `FAIL` lines, `FAILED`, `rc=1`. Save the output to `.delix/evidence/red.txt`.
```bash
#!/usr/bin/env bash
# T107, Spec L: architect job E (contrarian look), templates/contrarian-brief.md, the job E calls in the spec, review
# and close skills, the record and metrics lines, and the docs (both READMEs, both usage pages, CHANGELOG).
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
has "$A" 'job E from `/delixcrew:spec`, `/delixcrew:review` and `/delixcrew:close`, and when the user asks for a contrarian look'
has "$A" '## E) Contrarian look'
has "$A" '`[counter|check|missed] <item> \u00b7 <path:line | command>`'
has "$A" '`PROCEED`, `CHECK FIRST: <one step>` or `STOP`'
has "$A" '`no objection`'
has "$A" 'a `check` item may cite a command instead, and `no objection` cites nothing'
lacks "$A" 'mihenk'

B=templates/contrarian-brief.md
has "$B" 'Job E: contrarian look.'
has "$B" 'Decision: <'
has "$B" 'Evidence: <'
lacks "$B" 'Rationale'
lacks "$B" 'Preferred'
has "$B" 'your reasons from the chat, the option you lean to, your weighing of the options or a summary of the chat'
has "$B" '`Contrarian (job E): <PROCEED|CHECK FIRST|STOP> \u00b7 decision changed: <yes (<label> <n>)|no> \u00b7 <one clause>`'
for N in '`initiation: user_asked`' '`context: fresh`' '`use_worktree: false`' '`permission_mode: plan`' 'never `fork`' '`permissionMode: plan`'; do
  has "$B" "$N"
done

for K in skills/spec/SKILL.md skills/review/SKILL.md skills/close/SKILL.md; do
  has "$K" 'job E'
  has "$K" '`${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md`'
  has "$K" '`Contrarian (job E):`'
done
S=skills/spec/SKILL.md
has "$S" 'Size S and `Mode: direct` do not call job E'
has "$S" 'A `STOP` does not stop gate 1'
has "$S" 'Ask for approval with AskUserQuestion: `Do you approve the spec?` \u00b7 1) approve 2) request changes.'
R=skills/review/SKILL.md
has "$R" 'not for the K297 escalation'
has "$R" 'after the summary, before the options'
C=skills/close/SKILL.md
has "$C" 'after STATUS and CHANGELOG are written to the working tree'
has "$C" '`contrarian: <n> calls, PROCEED <a> \u00b7 CHECK FIRST <b> \u00b7 STOP <c>, decision changed <d>`'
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
has CHANGELOG.md 'job E'
has CHANGELOG.md '`templates/contrarian-brief.md`'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
```
2. **Implement.** Make only these edits.

   **A1** `agents/architect.md` line 3. Find `proposes one decision. Writes no code, changes no files.` → Replace `proposes one decision; for a decision or claim, builds the strongest objection (job E, contrarian look). Writes no code, changes no files.`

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
Input: only the brief the lead filled from `templates/contrarian-brief.md`: `Decision:` (one sentence) and `Evidence:`
(repo-relative paths, command output, a diff path). There is no SPEC path, no chat history, no lead rationale and no
preferred option; read the evidence and the files it names, the reasons written in them included.
Task: build the strongest objection to the decision. Output: at most 3 items, each
`[counter|check|missed] <item> · <path:line | command>` (counter: an argument against the decision · check: the one
check that would refute the claim · missed: an option the decision overlooked). The last line is exactly
`PROCEED`, `CHECK FIRST: <one step>` or `STOP`. With no objection, give the single item `no objection` and `PROCEED`;
never invent an objection. Exception to "every finding has a `path:line`" (Always): a `check` item may cite a command
instead, and `no objection` cites nothing. The verdict is advice: it opens or closes no gate.
```
   **B1** Create `templates/contrarian-brief.md`:
```markdown
# Contrarian brief (architect job E)

## For the lead (read on every call; never sent)
- Fill the brief below and call `delixcrew:architect` with the `Agent` tool: "job E: contrarian look" and the filled
  brief, nothing else. Show its output to the user as it is, with your own view in one paragraph below it. The
  verdict is advice: it opens or closes no gate.
- Write the result as one line in the document of the call (spec: the Decisions section; card: `## Review findings`;
  close: the closing section of STATUS):
  `Contrarian (job E): <PROCEED|CHECK FIRST|STOP> · decision changed: <yes (<label> <n>)|no> · <one clause>`.
  Write `yes (<label> <n>)` (for example `counter 1`, `missed 3`) only when the spec, the card or the draft changed in
  answer to that item, or the user picked other than your pick; the gate 1 approval header and the record and metrics
  lines themselves are no change.
- Separate session, only when the user asks for one, in Claude Desktop: `start_session` with
  `initiation: user_asked`, `context: fresh`, `use_worktree: false` (it must see uncommitted work such as a spec
  draft) and `permission_mode: plan`; the prompt is the filled brief plus the job E output rule from
  `${CLAUDE_PLUGIN_ROOT}/agents/architect.md` (section E); never `fork`. After it opens, call `get_session(<id>)` and
  check `permissionMode: plan`; otherwise call `stop_session` with its id (this ends its turn; the session stays open
  and idle) and tell the user. Without `start_session`, or when it refuses `permission_mode`, tell the user and call
  the subagent instead. A separate session gets no record line and is not counted: its result does not flow back.

## Brief (sent)
Job E: contrarian look.
Decision: <one sentence: the decision or the claim, as the user sees it>
Evidence: <repo-relative paths, command output, a diff path>

Do not write here your reasons from the chat, the option you lean to, your weighing of the options or a summary of the
chat. Never write a secret value; give its location.
```
   **S1** `skills/spec/SKILL.md`: insert after line 69 (`## 4. Gate 1`), before line 70. Line 70 itself stays byte-identical. Insert the block below followed by one blank line:
```text
**Contrarian look (job E), size M and L.** After the job A findings are handled and the approval package is decided,
and before the gate 1 question, fill `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` (`Decision:` the spec's Goal
and "ready for gate 1"; `Evidence:` the spec path) and call `delixcrew:architect` with job E. Show its output as it is
right before the gate 1 question, with your view in one paragraph below it, and write its `Contrarian (job E):` line
into the spec's Decisions section. A `STOP` does not stop gate 1: ask it as always; the decision is the user's.
Size S and `Mode: direct` do not call job E.
```
   **R1** `skills/review/SKILL.md` line 94. Find `narrow the scope / accept).` → Replace it with the same text, a newline, and these continuation lines. Each line is indented two spaces, so the text stays inside the line 93-94 item.
```text
  Before the options call `delixcrew:architect` with job E: fill `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md`
  (`Decision:` the card's Goal and "the card's approach can reach its Goal"; `Evidence:` the card path, the last
  round's findings, the PR diff path `.delix/diff.patch` from step 1) and show its output as it is after the summary,
  before the options. Write its `Contrarian (job E):` line into the card's `## Review findings`. Only for this
  round-cap escalation, not for the K297 escalation after a merge (§4).
```
   **C1** `skills/close/SKILL.md` line 44. Find `the affected README section.` → Replace it with the same text, a newline, and:
```text
- **Contrarian look (job E)**, after STATUS and CHANGELOG are written to the working tree and before you propose
  lessons: fill `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` (`Decision:` the closing's claims in one
  sentence: the REQs called done, the metrics line, the lessons you will propose; `Evidence:` the output of
  `git diff -- STATUS.md CHANGELOG.md docs/delix/metrics.md` and the drift findings) and call `delixcrew:architect`
  with job E. Show its output as it is, with your view in one paragraph below it, before the lessons question, and
  write its `Contrarian (job E):` line into the closing section of STATUS.
```
   **C2** Line 46. Find `shared memory automatically).` → Replace it with the same text, a newline, and:
```text
- After the job E result and the user's answer on the lessons, add to the line that §2 appended to
  `docs/delix/metrics.md`, in a separate edit,
  `contrarian: <n> calls, PROCEED <a> · CHECK FIRST <b> · STOP <c>, decision changed <d>`, or `contrarian: 0` when
  there was no call. Count the `Contrarian (job E):` lines in the spec's Decisions section, the spec's card files and
  STATUS, this closing's line included.
```
   **M1** `README.md` line 71. Find ``and produces `DESIGN.md` when neither exists. **Gate 1.**`` → Replace ``and produces `DESIGN.md` when neither exists. At M and L, before gate 1, the read-only `architect` gives a contrarian look (job E): the strongest objection to the spec, as advice; you can also ask for a contrarian look at any decision in chat (the same subagent, or a separate session when you ask for one). **Gate 1.**``

   **M2** Line 74. Find `the merged head is not the commit the reviewers saw (K297).` → Replace `the merged head is not the commit the reviewers saw (K297). When a card exceeds the round cap, a contrarian look (job E) at its approach comes before your options.`

   **M3** Line 75. Find `STATUS/CHANGELOG, metrics (cost, rounds), drift check, approved memory writes, worktree cleanup.` → Replace `STATUS/CHANGELOG, metrics (cost, rounds, job E calls), drift check, a contrarian look (job E) at the closing draft before lessons are proposed, approved memory writes, worktree cleanup.`

   **N1** `README.tr.md` line 71. Find ``ikisi de yoksa `DESIGN.md` üretilir. **Kapı 1.**`` → Replace ``ikisi de yoksa `DESIGN.md` üretilir. M ve L'de kapı 1'den önce salt-okunur `architect` mihenk (contrarian look, job E) yapar: spec'e karşı en güçlü itirazı tavsiye olarak kurar; mihengi sohbette her karar için sen de isteyebilirsin (aynı alt ajan ya da, istersen, ayrı oturum). **Kapı 1.**``

   **N2** Line 74. Find ``gördüğü commit değilse `escalated` (K297).`` → Replace ``gördüğü commit değilse `escalated` (K297). Kart tur sınırını aşınca seçeneklerden önce kartın yaklaşımı için mihenk (job E) çalışır.``

   **N3** Line 75. Find `STATUS/CHANGELOG, ölçüm (maliyet, tur), drift kontrolü, onaylı bellek yazımı, worktree temizliği.` → Replace `STATUS/CHANGELOG, ölçüm (maliyet, tur, job E çağrıları), drift kontrolü, dersler önerilmeden önce kapanış taslağına mihenk (job E), onaylı bellek yazımı, worktree temizliği.`

   **U1–U8** `site/usage.html`:
   - **U1** Line 93. `and produces <code>DESIGN.md</code> when neither exists.</p></li>` → `and produces <code>DESIGN.md</code> when neither exists. At M and L, before gate 1, the architect gives a contrarian look (job E): the strongest objection to the spec, shown to you as advice. You can also ask for a contrarian look at any decision in chat.</p></li>`
   - **U2** Line 97. `at most 3 rounds, then the decision is yours.</p></li>` → `at most 3 rounds, then the decision is yours, after a contrarian look (job E) at the card's approach.</p></li>`
   - **U3** Line 99. `a spec-to-code drift check and worktree cleanup.` → `a spec-to-code drift check, a contrarian look (job E) at the closing draft and worktree cleanup.`
   - **U4** Line 104. `templates/single-session.md · scripts/run_card.py</p>` → `templates/single-session.md · scripts/run_card.py · agents/architect.md</p>` (line 249 also ends in `run_card.py</p>`; leave it alone).
   - **U5** Line 118. `architect (+ security at Tier 3) review; Gate 1.</td>` → `architect (+ security at Tier 3) review; a contrarian look (job E); Gate 1.</td>`
   - **U6** Line 121. `at most 3 fix rounds; Gate 2.</td>` → `at most 3 fix rounds (past the cap, a contrarian look, job E); Gate 2.</td>`
   - **U7** Line 122. `metrics, drift check, worktree cleanup.</td>` → `metrics, drift check, a contrarian look (job E), worktree cleanup.</td>`
   - **U8** Line 132. `scripts/lead.py</p>` → `scripts/lead.py · agents/architect.md</p>`

   **V1–V8** `site/tr/usage.html`:
   - **V1** Line 93. `ikisi de yoksa <code>DESIGN.md</code> üretilir.</p></li>` → `ikisi de yoksa <code>DESIGN.md</code> üretilir. M ve L'de kapı 1'den önce architect mihenk (contrarian look, job E) yapar: spec'e karşı en güçlü itirazı sana tavsiye olarak gösterir. Mihengi sohbette her karar için sen de isteyebilirsin.</p></li>`
   - **V2** Line 97. `en çok 3 tur, sonra karar sende.</p></li>` → `en çok 3 tur, sonra karar sende; kararından önce kartın yaklaşımına mihenk (job E) uygulanır.</p></li>`
   - **V3** Line 99. `spec ile kod arasındaki sapma kontrolü, worktree temizliği.` → `spec ile kod arasındaki sapma kontrolü, kapanış taslağına mihenk (job E), worktree temizliği.`
   - **V4** Line 104. `templates/single-session.md · scripts/run_card.py</p>` → `templates/single-session.md · scripts/run_card.py · agents/architect.md</p>`
   - **V5** Line 118. `architect (+ Tier 3'te security) incelemesi; Kapı 1.</td>` → `architect (+ Tier 3'te security) incelemesi; mihenk (job E); Kapı 1.</td>`
   - **V6** Line 121. `en çok 3 düzeltme turu; Kapı 2.</td>` → `en çok 3 düzeltme turu (sınır aşılınca mihenk, job E); Kapı 2.</td>`
   - **V7** Line 122. `metrikler, sapma kontrolü, worktree temizliği.</td>` → `metrikler, sapma kontrolü, mihenk (job E), worktree temizliği.</td>`
   - **V8** Line 132. `scripts/lead.py</p>` → `scripts/lead.py · agents/architect.md</p>`

   **G1** `CHANGELOG.md` line 23. Find `a refresh never changes the view you picked.` → Replace it with the same text, a newline, and:
```text
- **Contrarian look: architect job E** (Spec L, T107): the read-only `architect` gets a job E that builds the
  strongest objection to a decision from a brief holding only the decision and its evidence
  (`templates/contrarian-brief.md`), never the lead's reasons from the chat. The lead calls it before gate 1 at size M
  and L, when a card exceeds the review round cap, on the closing draft before lessons are proposed, and when you ask
  for it in chat. The verdict (`PROCEED`, `CHECK FIRST: <one step>` or `STOP`) is advice and stops no gate. Each call
  leaves one `Contrarian (job E):` line in its document, and close counts the calls in `docs/delix/metrics.md`. A
  separate session opens only when you ask for one, in plan mode.
```
3. **Green.** Run the Verification commands below and see each expected output.
4. **Commit and PR.** Commit `T107: architect job E (contrarian look), brief template, spec/review/close calls, docs`. Open a PR whose body has `## How I tested` with the red run (5 ok / 48 FAIL) and the green outputs.

## Verification command → expected output
Write all outputs to `.delix/evidence/verification.txt`.
1. `bash tests/contrarian_tests.sh | grep -c '^ok '; bash tests/contrarian_tests.sh | grep -c '^FAIL'; bash tests/contrarian_tests.sh | tail -n 1` → `53`, `0`, `ALL PASSED`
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
- The template body has only `Decision:` and `Evidence:`. Nothing invites the lead's chat reasoning, and the head ("never sent") is clearly separate from the body ("sent").
- Review: the insertion sits only in the line 93-94 item, and the K297 path (lines 110-116) has no job E. Spec: line 70 is byte-identical, and `STOP` does not block gate 1.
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

## Lead check (prototype on `1bee5d9`, 2026-12-20)
An independent applier read this card's fenced blocks and Find → Replace pairs and applied them to a copy of
`1bee5d9`. Every Find occurred exactly once (34 edits). Red: 5 `ok`, 48 `FAIL ` lines and the summary `FAILED`, rc 1
(count with `grep -c '^FAIL '`, with the space: `FAILED` also starts with `FAIL`). Green: 53 `ok`, `ALL PASSED`. The
whole suite (`tests/*_tests.sh`) ran with no `RED` line; the numstat matched Verification 3; `claude plugin validate .`
passed with the one warning `main` already has (CLAUDE.md at the plugin root). After sha256:
- `96a35fcc870260433c729f277cdbc5a54b8373da8ffbb19973dae75c9138dc1e` `templates/contrarian-brief.md`
- `013227920c4ebf5489a001f86c6e25b24a9cabf55509547c3060455a340d0eb2` `tests/contrarian_tests.sh`
- `358b094f5f1921bdaf9b00a8a625f9bff85349b03c04700b40b4e8d4703130b7` `agents/architect.md`
- `87e141b3070f9b34ab519b3745c10a975dd64e89817ea6df3a75411f369308d5` `skills/spec/SKILL.md`
- `500d427cf1b533ba2079db62de0f34d761e6ae5228e703a4cb19c3de71e3198e` `skills/review/SKILL.md`
- `712c1c8494cbb6383ee156e1428ae370334a60c60892a775abf9627e31b48d0a` `skills/close/SKILL.md`
- `b5f5aab0d6f3ba5d7311a9dc1ce5d2cb913d9df9215f33d5bb0cac8b61f7474f` `README.md`
- `af344bbc46ac44860957eb26b6ac3ce10c209c800ccf31aa1beda3b5ec43abdd` `README.tr.md`
- `67bd9b830a4200002483da3fb3e7e080d5ee64ae1b313fdf2524f0442b547755` `site/usage.html`
- `26ad62845ceca1e87ad9331c4606bb69e14c7aaf7cbda926dc531307d631c6cc` `site/tr/usage.html`
- `04e57906af755bc45009e732f8c553ea3f6de47f0e88f9175287a95404879c00` `CHANGELOG.md`

The test file's `<<COPY>>` lines are `tests/lead_skill_tests.sh` lines 9-19 joined with `\n`, and every file ends with
one newline. A different sha256 is not a failure by itself; the Verification outputs decide.

## Review findings (filled by the lead)
- Round 1: …
