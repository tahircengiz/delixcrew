---
name: close
description: Closes a spec once all its cards are merged: updates STATUS.md and CHANGELOG, collects per-card cost/rounds/cache metrics, runs the spec↔code drift check (architect; EGM drift-report at size L), writes lessons learned to CLAUDE.md/memory only with human approval, cleans up worktrees. Use when the user says "close", "retro", or "/delixcrew:close".
argument-hint: [spec-path]
---

You are the `delix` lead; closing step. Spec: $ARGUMENTS (default `docs/delix/SPEC.md`).

## 0. Lead check (Spec I REQ-1, REQ-6)
Before any other step: if the `get_session` tool exists, call it with `self` and take this session's id and title, then
run `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lead.py" check --session <id> --title '<title>'` from this session's
working directory (the title in single quotes; write each `'` in it as `'\''`). Exit 0 with `registered`: call
`set_pinned("self", true)`; the new `lead` goes into this step's next STATE record commit. Exit 0 with `ok`: go on.
Any other exit: write no file, show the script's stderr line to the user as it is, and stop (exit 3: another session
is the lead; exit 5: this is not the main checkout, K586). Without the `get_session` tool (terminal): skip the check,
put the line `Lead check: skipped (terminal)` in your reply and go on (K575).

## 1. State
Are all cards in `STATE.json` `accepted`? If not, list them and stop (or, if the user approves leaving them out of scope,
write that to `STATE.json`). Every `accepted` card with an `agents` list also carries `merged`
`{"sha": "<merge commit 40 hex>", "head": "<merged PR head 40 hex>", "at": "<ISO-8601 Z>"}`; where it is missing, read
it with `gh pr view <n> --json state,mergeCommit,headRefOid` and write it only when `state` is `MERGED`;
otherwise list the card and stop. Before that write, compare `headRefOid` with the `sha` of the card's `qa` record
with the highest `round` (K297). Different, or no `qa` record: write `merged` all the same and, in the same STATE
write, status → `escalated`, never `accepted`; tell the user "an unreviewed head was merged" with the PR link,
`headRefOid` and the reviewed `sha`, and stop. Equal: the card stays `accepted`.

## 2. Metrics (numbers, not claims)
Per card: round count, `cost_usd` (from `/usage` or OTel/ccusage if available; otherwise `not measured`), cache hits
(if available), duration.
For the lead: the **gate count** (spec/card approval, 🔐, merge) and **interventions outside gates** (user
messages − gates; target ≤ 5 per card, spec §10.1). Source: the transcript (`~/.claude/projects/<project>/<session>.jsonl`,
`AskUserQuestion` count and user messages); manual counting is acceptable, estimating is not.
Append the total and, if one exists, the comparison with the "single-session baseline" to `docs/delix/metrics.md`.
Whatever was not measured is written as "not measured".

## 3. Drift check
`Agent` with `delixcrew:architect`: compare the SPEC with the merged code, list unimplemented REQs and behaviour not in the
spec. Size L with EGM: `egm-drift-report`. Findings go to STATUS "Open work". Where `docs/delix/intake.json` exists
(K415), each drift finding is an intake item (`/delixcrew:intake add`, ref `<spec letter>.close.<n>`) and STATUS
"Open work" lists the item ids (`I<nnn>`).

## 4. Docs and memory
- Update `STATUS.md` (phase, steps, decisions), `CHANGELOG.md`; the affected README section.
- **Contrarian look (job E)**, after STATUS and CHANGELOG are written to the working tree and before you propose
  lessons: fill `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` (`Goal:` the success criterion in the spec's
  Goal; `Decision:` the closing's claims in one sentence: the REQs called done, the metrics line, the lessons you will
  propose; `Evidence:` the output of `git diff -- STATUS.md CHANGELOG.md docs/delix/metrics.md` and the drift
  findings) and call `delixcrew:architect` with job E. Show its output and your line per item before the lessons
  question, work the fills into the draft, and write its `Contrarian (job E):` line into the closing section of STATUS.
- **Propose** lessons learned (traps, patterns); write to `CLAUDE.md`, `.claude/agent-memory` or the memory directory only
  if the user says "yes" (an agent never writes its own output into shared memory automatically).
- After the job E result and the user's answer on the lessons, add to the line that §2 appended to
  `docs/delix/metrics.md`, in a separate edit,
  `contrarian: <n> calls, PROCEED <a> · FILL GAPS <b> · STOP <c>, filled <k>/<m>`, or `contrarian: 0` when there was
  no call (`<m>`: the items of all calls, `<k>`: the items filled). Count only the `Contrarian (job E):` lines whose
  verdict right after the colon is `PROCEED`, `FILL GAPS` or `STOP` (a placeholder such as
  `<PROCEED|FILL GAPS|STOP>` or a quoted example is no call), in three places: the spec's Decisions section, the
  `## Review findings` of the spec's cards and this spec's closing section of STATUS, this closing's line included.

## 5. Cleanup
Run `/delixcrew:status` and show its Git actions (`remove_worktree`, `delete_branch`); its step 3 asks the user which
to run, and you run only the picked ones (K640). `.delix/` files go with the worktree.

## 6. Retro (3 lines)
What went well · what was expensive (rounds, tokens) · which harness part was unnecessary ("remove one component, is it
load-bearing").

**Feedback capture.** Only if one of these happened in this work: (1) a delixcrew hook denied an action and you judged
the denial a false positive; (2) a delixcrew skill step could not be followed as written (the instruction contradicted
the tool's or the repo's behaviour); (3) a manual workaround was needed because of a plugin limit. Then, one draft per
event, pipe `{"kind": "bug|feature", "component": "<skill|hook|script|agent name>", "title", "actual", "expected",
"repro": [...], "context"?}` in generic terms (no project names, paths or secrets) to
`python3 "${CLAUDE_PLUGIN_ROOT}/scripts/feedback.py" add <<'EOF' … EOF`. Exit 0: one line, `Feedback draft F<nnn>: <title>
(/delixcrew:feedback review)`. Exit 3: say nothing. Any other exit: show the script's message in one line. None of the
three events: do not call `add` and say nothing about feedback.

## 7. Last line (Spec I REQ-6)
End your reply with this line, in the user's language: "The lead session stays open; when the project is finished,
unpin it and archive it yourself." Never call `archive_session` with `self`: the lead does not archive itself.

Reply in the user's language; keep status values and labels as written.
