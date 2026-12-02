# T088 — Skill text: lead check, notification, archive at gate 2, next card (dispatch, review, close, implement)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T088 | M | 2 | docs | 51 | open |

**Goal (1 sentence):** dispatch, review and close run `lead.py check` first; the implementer's last message starts
with `DELIX ...`; dispatch records `session_id`, reads finish notes and opens the next card under `lead.auto_open`;
review sends fix rounds to `session_id`, names the session at gate 2, archives it after `accepted` and writes
`archived_at`; close ends with the stays-open line; dispatch asks job B's `add` findings in the approval package.
**Spec:** `docs/delix/specs/I-single-lead.md` REQ-1 (skill side), REQ-3, REQ-4, REQ-5, REQ-6, REQ-8 (scenario
"Kart yazımında ekleme"); K570-K575, K581, K582, K590, K591, K596.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `skills/dispatch/SKILL.md` (D1-D5)
- Modify: `skills/review/SKILL.md` (R1-R4)
- Modify: `skills/close/SKILL.md` (C1, C2)
- Modify: `skills/implement/SKILL.md` (I1)
- Create: `tests/lead_flow_tests.sh`

## Interfaces
- **Consumed:** the T085 CLI and exit codes; the STATE `lead`, `lead.auto_open`, `cards.<T>.session_id`,
  `cards.<T>.archived_at` (spec §4); the Desktop tools `get_session`, `set_pinned`, `start_session`, `list_sessions`,
  `archive_session`, `unarchive_session`; the approval package of `/delixcrew:spec` §3 (T087).
- **Produced:** the message line `DELIX T<nnn> <STATUS> PR #<n>` (or `... PR none`).

## Edit anchors (base main `d2fd5b5`, full SHA `d2fd5b5292389e3514aafd68ec1c54f801fac665`)
Line numbers are base line numbers: apply the edits of one file bottom-up, or find each anchor by its quoted text.
- dispatch:10 is the blank line before `## 1. Have the cards written` (D1 goes there).
- dispatch:19 ends `` (`docs/delix/tasks/T<nnn>-<slug>.md`); the hooks count a card as finished only through it (K353).``
  (D2 after it).
- dispatch:55 ends `` `worktree-delix-T<nnn>`: take the branch from the implementer's report and do not look it up by
  name.`` (D3 after it, inside the Desktop bullet).
- dispatch:83 is `re-dispatch appends a new record.` (D4 after it).
- dispatch:85 is `## 5. Wait and collect` (D5 after it).
- review:9 is the blank line before `## 1.` (R1 there); review:63 starts `- Send the fix to the **implementer session**`
  (R2 before it); review:91 is ``If a dependent wave exists, open the next wave with `/delixcrew:dispatch` step 4.``
  (replaced by R3 and R4).
- close:8 is the blank line before `## 1.` (C1 there); close:54 ends ``three events: do not call `add` and say nothing
  about feedback.`` (C2 after it).
- implement:71 starts `- Your last message: the report summary + the PR number.` (replaced by I1; line 72 unchanged).

## Text (insert as written; wrap at ≤ 120; LC is the same text in all three skills)
**LC:**
```
## 0. Lead check (Spec I REQ-1, REQ-6)
Before any other step: if the `get_session` tool exists, call it with `self` and take this session's id and title, then
run `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lead.py" check --session <id> --title '<title>'` from this session's
working directory (the title in single quotes; write each `'` in it as `'\''`). Exit 0 with `registered`: call
`set_pinned("self", true)`; the new `lead` goes into this step's next STATE record commit. Exit 0 with `ok`: go on.
Any other exit: write no file, show the script's stderr line to the user as it is, and stop (exit 3: another session
is the lead; exit 5: this is not the main checkout, K586). Without the `get_session` tool (terminal): skip the check,
put the line `Lead check: skipped (terminal)` in your reply and go on (K575).
```

**D1:** LC at dispatch:10.

**D2** (after dispatch:19):
```
**Additions (Spec I REQ-8).** Job B ends with `## Findings`, each `[P0|P1|P2] [fix|add] <finding> · <spec line> ·
<suggestion>`. Apply each `fix` yourself and count it in one line in your report. An `add` (a behaviour the approved
spec does not state) goes into no card until the user approves it: before any card is written to `docs/delix/tasks/`,
ask every `add` at once in the approval package of `/delixcrew:spec` §3, four lines per item: **What changes:**,
**Example:**, **If we leave it out:**, **My pick:**. A `yes` goes into the spec as `K<n> (user)` and then into its
card; a `no` or `later` stays out. Loop limit: after the user decides the package there is no automatic re-run; a
re-review runs only when the user asks, at most once per spec, and in that round only P0 `add`s go into a package,
every other `add` becomes `later` (an intake item where `docs/delix/intake.json` exists).
```

**D3** (after dispatch:55, inside the Desktop bullet):
```
  Write the session id that `start_session` returns to `STATE.json.cards.<T>.session_id` in the same write as
  `in_progress` (Spec I REQ-3); a card the user starts with one click keeps `session_id` `null` until its first note
  (step 5).
```

**D4** (after dispatch:83):
```
**Next card (Spec I REQ-5, Claude Desktop).** When the user approves in this chat that the waves open in order, write
`lead.auto_open` = `{"waves": [<wave no>, …], "session": "<this session's id>", "at": "<ISO-8601 Z>"}` (the wave
number is the `wave` field of the `STATE.json.waves[]` item; for a list-shaped wave, its position counted from 1).
After every gate-2 STATE write (`/delixcrew:review` §4), whatever the archive result: a free slot means fewer
`in_progress`, `in_review` and `fixing` cards than `delix.json.max_parallel`; an eligible card is `open`, its wave is in
`auto_open.waves`, and every card of every earlier wave is `accepted`. With a free slot, open the first eligible card in
wave and card id order:
- Tier 1–2 and `auto_open.session` equal to this session's id: `start_session` with `initiation: user_asked`,
  `use_worktree: true`, `context: fresh`, then the records above (`in_progress`, the implementer record, `session_id`).
- Tier 3, or `start_session` refused, or `auto_open.session` not this session's id: the one-click card
  (`initiation: own_initiative`); its `session_id` comes with its first note (step 5).
- The next card waits only because a card of an earlier wave is not `accepted` (`rejected`, `escalated` or still
  open): open nothing and tell the user in one line which card holds it.
```

**D5** (after dispatch:85):
```
In Claude Desktop a card session's finish note only wakes you (Spec I REQ-3, K581): take the status and the PR from
`.delix/report.md` and `gh pr view`, never from the note's text. When the card's `session_id` is `null`, call
`list_sessions` with `{"linked": true}`: if exactly one row's title starts with `<project> | T<nnn> ` (with the
trailing space), write its id to `session_id` and, when the card is `open`, status `in_progress`; otherwise leave it
`null` (K590).
```

**R1:** LC at review:9.

**R2** (before review:63):
```
- **Card session known (Spec I REQ-3).** When the card's `session_id` is set, send the fix round message to that
  session. If it is archived (for example after 7 days idle), call `unarchive_session` first, then send; if that
  fails, tell the user in one line and propose the re-dispatch below. Without a `session_id`, use the route below.
```

**R3 + R4:** review:91 is replaced by R3, a blank line, then R4.

R3:
```
**Archive at gate 2 (Spec I REQ-4, Claude Desktop).** On the gate-2 screen, below the merge command, name the card's
session: "When you say you merged it, I will archive the session `<session title>`." (K570; the title from
`get_session` with the card's `session_id`; without a `session_id` leave the sentence out). After the STATE write
that sets `accepted` (never after `escalated`): with a `session_id`, call `archive_session` with that id and
`reason: "delix T<nnn> merged <sha7>"` (`<sha7>`: the first 7 characters of `merged.sha`); when it succeeds, write
the card's `archived_at` = `<ISO-8601 Z>`; when the tool refuses (the session is running, open on screen or has
unsaved changes), leave `archived_at` `null`, tell the user its reason in one line and do not retry. Without a
`session_id`, call nothing, leave `archived_at` `null` and tell the user in one line to archive the card's session
themselves. Never call `archive_session` with `self`. In a terminal nothing is archived (K575).
```

R4:
```
In Claude Desktop, after every gate-2 STATE write, whatever the archive result, apply the next-card rule of
`/delixcrew:dispatch` step 4 (Spec I REQ-5). In a terminal, as before: if a dependent wave exists, open the next wave
with `/delixcrew:dispatch` step 4.
```

**C1:** LC at close:8.

**C2** (after close:54, with a blank line before it):
```
## 7. Last line (Spec I REQ-6)
End your reply with this line, in the user's language: "The lead session stays open; when the project is finished,
unpin it and archive it yourself." Never call `archive_session` with `self`: the lead does not archive itself.
```

**I1** (implement:71 becomes these three lines; line 72 unchanged):
```
- Your last message starts with the line `DELIX T<nnn> <STATUS> PR #<n>` (Spec I REQ-3): `<STATUS>` is the report's
  status token (`DONE`, `DONE_WITH_CONCERNS`, `BLOCKED` or `NEEDS_CONTEXT`); without a PR it ends `PR none`. The
  report summary follows. If a fix round arrives (a lead message or the card's
```

## Global Constraints
- K571: no hook and no `scripts/` change. K583: dispatch lines 56-62 (the title rule) stay byte for byte.
- K575: the terminal flow stays as it is.
- The strings that `tests/ledger_tests.sh` and `tests/evidence_tests.sh` grep stay byte for byte.
- Tests write non-ASCII as `\uXXXX` (`…` = `…`, `•` = `•`, `·` = `·`, `–` = `–`).

## Steps
1. Baseline: the full suite.
2. Write `tests/lead_flow_tests.sh`: one python3 heredoc with `has(path, s)`, which compares
   `" ".join(text.split())` with `" ".join(s.split())` so a line wrap cannot break a match; it prints `✔`/`✘` per case,
   then `ALL PASSED`/`FAILED`. Cases:
   - dispatch, review and close each: `scripts/lead.py" check --session <id> --title '<title>'`,
     `set_pinned("self", true)`, `Lead check: skipped (terminal)`,
     `write no file, show the script's stderr line to the user as it is, and stop`, ``write each `'` in it as `'\''` ``.
   - implement: ``Your last message starts with the line `DELIX T<nnn> <STATUS> PR #<n>` ``,
     ``without a PR it ends `PR none` ``; absent: `Your last message: the report summary + the PR number`.
   - dispatch: the full `lead.auto_open` = ... string; `` `list_sessions` with `{"linked": true}` ``;
     `never from the note's text`; ``fewer `in_progress`, `in_review` and `fixing` cards than `delix.json.max_parallel` ``;
     `` `initiation: user_asked`, `use_worktree: true`, `context: fresh` ``; ``Tier 3, or `start_session` refused``;
     `` `STATE.json.cards.<T>.session_id` ``; the four bold labels; `at most once per spec`;
     ``only P0 `add`s go into a package``; ``<project> | Lead • <topic>`` (K583).
   - review: `` `unarchive_session` ``, `I will archive the session`, `reason: "delix T<nnn> merged <sha7>"`,
     `` `archived_at` ``, ``never after `escalated` ``, `do not retry`, `whatever the archive result`.
   - close: the full stays-open sentence; ``Never call `archive_session` with `self` ``.
   - **Red.**
3. Apply D1-D5, R1-R4, C1, C2 and I1 with the Edit tool.
4. **Green**, then the full suite on both Pythons.
5. Evidence file; commit
   `T088: dispatch/review/close/implement tek Lead akışı (Spec I REQ-1, REQ-3–REQ-6, REQ-8)`; push and open the PR.

## Verification command → expected output
- `bash tests/lead_flow_tests.sh` → no `✘`, `ALL PASSED`.
- `bash tests/ledger_tests.sh` and `bash tests/evidence_tests.sh` → `ALL PASSED`; the full suite on both Pythons → exit 0.
- `claude plugin validate .` → exit 0; `git diff --name-only origin/main...HEAD` → the 5 Files.

## Review Focus
- Tier 3 never goes through `user_asked`. No archive after `escalated`, and never with `self`. One card is opened per
  gate-2 write.
- The terminal paths are unchanged. Title quoting.
- The lines that existing tests grep are intact.

## Don'ts
- Untouchable: `skills/spec/**`, `skills/lead/**`, every other skill, `agents/**`, `scripts/**`, `templates/**`,
  `README*`, `site/**`, `docs/delix/**`, every protected path, every existing test file.
- No wording outside D1-I1.

## Report contract
As T085 (`docs/delix/tasks/T085-lead-script.md`), without the K592 line.

## Review findings (filled by the lead)
- Round 1 (`8aff67cb4a34eb4a03d8e1301c1c1e84c84f0f06`, 2026-12-02): PR #115. Deterministic gates: Stop gate
  `[exit 0]` (25 files, `claude plugin validate .`); the lead's run from the commit gives `lead_flow_tests`,
  `ledger_tests` and `evidence_tests` `ALL PASSED` on 3.9.6 and 3.13; the diff is the 5 Files; no added line over
  120 characters; CI `test` pass. qa ACCEPT (0 P0, 0 P1). security CLEAN with one Low (process integrity) that
  follows Spec I REQ-5's wording; the lead read the text and agrees. Not fixed in this card (review section 3);
  details in the lead's out-of-repo note for the maintainer (K418). The implementer raised the same point.
