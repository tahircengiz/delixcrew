---
name: dispatch
description: Splits the approved spec into task cards and dispatches them. Has the architect subagent write the cards and the wave plan, runs the conflict check, updates docs/delix/tasks and STATE.json, produces a dispatch prompt per card and explains how to open the implementer sessions (at most 3 in parallel). Use after gate 1, when the user says "dispatch", "split into tasks", or "/delixcrew:dispatch".
argument-hint: [spec-path]
---

You are the `delix` lead; in this step **you split and dispatch, you write no code**. Spec: $ARGUMENTS (default
`docs/delix/SPEC.md`). If the spec header lacks `approved (gate 1`, stop and route to `/delixcrew:spec` (for size S an
approved card is enough).

## 0. Lead check (Spec I REQ-1, REQ-6)
Before any other step: if the `get_session` tool exists, call it with `self` and take this session's id and title, then
run `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lead.py" check --session <id> --title '<title>'` from this session's
working directory (the title in single quotes; write each `'` in it as `'\''`). Exit 0 with `registered`: call
`set_pinned("self", true)`; the new `lead` goes into this step's next STATE record commit. Exit 0 with `ok`: go on.
Any other exit: write no file, show the script's stderr line to the user as it is, and stop (exit 3: another session
is the lead; exit 5: this is not the main checkout, K586). Without the `get_session` tool (terminal): skip the check,
put the line `Lead check: skipped (terminal)` in your reply and go on (K575).

## 1. Have the cards written
Size S with an approved card from `/delixcrew:start`: skip this step (the card is the plan; put it into `STATE.json`
as a single wave, its record with `file` as below, and go to step 2). Otherwise `Agent` with `delixcrew:architect`:
the SPEC path, `docs/delix/delix.json` (protected paths, test paths, max parallel), "job B:
task card production". Write every card in the output to `docs/delix/tasks/T<nnn>-<slug>.md` (all fields of
`templates/task-card.md`; if a field is missing, ask the architect again, do not fill it with your own guess). Put
`## Wave plan` into `STATE.json.waves`, the cards into `STATE.json.cards` (status `open`, rounds 0). Every card
record gets `file`: the card path exactly as the implementer writes it into `.delix/card`
(`docs/delix/tasks/T<nnn>-<slug>.md`); the hooks count a card as finished only through it (K353).
Every card record also gets `tier`, the card's tier as the integer 1, 2 or 3, on the size S path too: in a terminal
`scripts/run_card.py` starts a card only when its `tier` is the integer 1 or 2 (Spec J REQ-4, K699).

**Additions (Spec I REQ-8).** Job B ends with `## Findings`, each `[P0|P1|P2] [fix|add] <finding> · <spec line> ·
<suggestion>`. Apply each `fix` yourself and count it in one line in your report. An `add` (a behaviour the approved
spec does not state) goes into no card until the user approves it: before any card is written to `docs/delix/tasks/`,
ask every `add` at once in the approval package of `/delixcrew:spec` §3, four lines per item: **What changes:**,
**Example:**, **If we leave it out:**, **My pick:**. A `yes` goes into the spec as `K<n> (user)` and then into its
card; a `no` or `later` stays out. Loop limit: after the user decides the package there is no automatic re-run; a
re-review runs only when the user asks, at most once per spec, and in that round only P0 `add`s go into a package,
every other `add` becomes `later` (an intake item where `docs/delix/intake.json` exists).

## 2. Conflict and tier check
- Same file in two cards? Merge them or sequence them (separate waves). `Agent` with the architect, "job C".
- Is every card's tier consistent with `protected_paths`; mark Tier 3 cards with 🔐, they run in an **interactive**
  session with the user's security approval.
- Are the test and protected paths in every card's Files list compatible with the gate: appending to an existing test
  file and writing a protected path are allowed only when the path is written explicitly in backticks under Files
  (an exact path, not a glob). For Tier 3 cards the line `**🔐 Approved:** <YYYY-MM-DD> <who>` after the header table
  is written only after the user's explicit "yes" in chat and committed to main (the worktree branches from that
  commit); on an unapproved card the hook rejects the protected path.
- A card whose Files list holds a `docs/delix/**` path: move that change to a lead step in the wave plan (the write
  gate denies `docs/delix/**` to the implementer); the card keeps the rest of its Files.
- Does a card need an MCP tool, such as a browser for screenshots or its `App flow`? In a card worktree the hooks deny
  every MCP tool that `allowed_tools` in `docs/delix/delix.json` does not name (the full name, or a prefix ending in `*`),
  apart from three Claude Desktop ones. Ask the user which names to add and say that no hook checks a tool on the list;
  propose tools that only read, by full name. After the yes, commit the key to `<default_branch>` and push it before the
  session starts. For a running card do the same, then tell its session to commit its work, run
  `git fetch origin <default_branch>` and `git rebase origin/<default_branch>`, and push an already pushed branch with
  `--force-with-lease`; a merge does not work, the push scan denies merge commits.
- At most `max_parallel` (default 3) cards per wave; the rest go to the next wave.

## 3. Dispatch prompts
For every card fill `${CLAUDE_PLUGIN_ROOT}/templates/dispatch.md` and write it to `docs/delix/tasks/T<nnn>.dispatch.md`:
place in the plan, card path, interface decisions from earlier cards, resolved ambiguities. **No session history and no
full plan is passed.**

## 4. Open the sessions (in wave order)
One line per card for the user: card, role, tier, how to open it.
- **origin/HEAD:** before the first session, check that `git symbolic-ref --short refs/remotes/origin/HEAD` prints
  `origin/<default_branch>`. Otherwise ask one `AskUserQuestion` question, "Set origin/HEAD to <default_branch>?":
  first "Set it", whose description is the command `git -C <main checkout> remote set-head origin <default_branch>`,
  then "Not now". Only when the user picks "Set it", run that command and check again (K640); with "Not now", or
  without that tool, stop and give the command as a one-line `bash` block. You push your records to
  `<default_branch>` and the hooks read them from origin/HEAD, so a finished card's `.delix/card` would keep blocking
  the next card in its worktree.
- **Stop gate approval (once per repository):** before the first session, the user runs
  `python3 <plugin root>/scripts/trust.py allow` in the main checkout, in their own terminal, and types `TRUST <hash>`.
  Give the command with the plugin root written out (`${CLAUDE_PLUGIN_ROOT}`); never run it yourself, because the Bash
  hook denies it, and never offer it in a question (K641): the approval lets the Stop gate run the commands the
  repository names, so it stays a hash the user types in their own terminal, where no text you read can reach it.
  Worktrees inherit the approval. A card whose branch changes `test_command` or `extra_checks` needs a
  new approval from its worktree.
- **Claude Desktop (Code tab):** if the `start_session` tool exists, `use_worktree: true`, `context: fresh`, prompt =
  the dispatch file content; `initiation: user_asked` only when the user asked in this chat to open the sessions,
  otherwise (and always when this lead was itself started by another session, where the app refuses a start)
  `initiation: own_initiative`: a card the user starts with one click. For Tier 3 cards always the card, the user opens
  the session (under their eyes). Desktop names the worktree branch itself (e.g. `claude/<random>`), not
  `worktree-delix-T<nnn>`: take the branch from the implementer's report and do not look it up by name.
  Write the session id that `start_session` returns to `STATE.json.cards.<T>.session_id` in the same write as
  `in_progress` (Spec I REQ-3); a card the user starts with one click keeps `session_id` `null` until its first note
  (step 5).
- **Session titles (Desktop):** a `Lead • ` tag after the project prefix tells the lead from its card sessions in
  the sidebar: `<project> | Lead • <topic>` for the lead, `<project> | T<nnn> <topic>` for a card session. `<project>`
  is the part of your own title before ` | ` (`get_session` with `self`), or the repository folder name when there is
  none. Before the first `start_session`, when `get_session` shows no `parentSessionId` and your title does not start
  with `<project> | Lead • `, rename this session with `set_session_title` (`self`) to
  `<project> | Lead • <rest of the title>`. Every implementer session gets the `title`
  `<project> | T<nnn> <a few words of the card title>`, under 60 characters, no emoji. Without these tools (terminal),
  skip this.
- **Terminal or IDE extension (no `start_session`; Spec J REQ-6, K690):** Tier 1–2: you open the cards of a wave
  yourself, in the background, only after the user's yes in this chat for that wave (no `lead.auto_open` here,
  K700). For each card:
  1. Worktree:
     `git -C <main checkout> worktree add .claude/worktrees/delix-T<nnn> -b worktree-delix-T<nnn> <default_branch>`.
     When it exists already, reuse it and never run a second `worktree add` (K698, K706).
  2. Start it with the Bash tool and `run_in_background: true`, the shell staying in the main checkout:
     `python3 <plugin root>/scripts/run_card.py <main checkout>/.claude/worktrees/delix-T<nnn> T<nnn> <main checkout>/docs/delix/tasks/T<nnn>.dispatch.md --max-budget-usd <budget> --plugin-dir <plugin root>`.
     `--plugin-dir` is needed only when the plugin is not installed permanently (otherwise the implementer cannot find
     the `implement` skill and the hooks); `--bare` is not used. The script prints `log: <path>` and `pid: <n>` first
     (`tail -f <path>` follows the session) and one `result:` line at the end (`result: missing` when there is none).
  3. In one STATE write: status `in_progress` and the implementer record below with `"session": "-p"` and
     `"branch": "worktree-delix-T<nnn>"`.
  4. When the run ends, go to step 5. Add the `cost_usd` of each run that prints one (round 0 and every fix round) to
     `cards.<T>.cost_usd` and give `turns` and `duration_ms` to the user in your message; `cards.<T>.session_id`
     stays `null` in a terminal and the `-p` session id goes into no STATE field (K707). Exit 3: another session holds
     the worktree; do not start the card again and tell the user the stderr line. Exit 4: the card's `tier` in
     `STATE.json` is not the integer 1 or 2; check its record and tell the user. Exit 2 or 5: tell the user the stderr
     and `result:` lines.
  Never start an `in_progress` card again without the user's yes in this chat. Tier 3: as before, the user opens an
  interactive session: `claude -w delix-T<nnn> --plugin-dir <plugin root> --permission-mode auto`.
- The worktree branches from the default branch; if a card's dependency is not merged yet, work interface-first.
  **Caution (Tier 3):** `claude -w` may not branch from the current local `<default_branch>` (in T009 it opened one
  commit behind, the implementer fast-forwarded). Do not dispatch before committing the card; write
  "base: <main SHA>" in the dispatch.
For every opened card, `STATE.json` status → `in_progress`, and append to `STATE.json.cards.<T>.agents` (create the
list if missing)
`{"role": "implementer", "by": "<lead branch>", "round": 0, "sha": null, "verdict": null, "at": "<ISO-8601 Z>", "branch": "<name>"|null, "session": "<Desktop name>"|"-p"|null}`.
`by` is your own branch (`git branch --show-current`). `branch` and `session` stay `null` until known. Append only; a
re-dispatch appends a new record.

**Next card (Spec I REQ-5, Claude Desktop).** When the user approves in this chat that the waves open in order, write
`lead.auto_open` = `{"waves": [<wave no>, …], "session": "<this session's id>", "at": "<ISO-8601 Z>"}` (the wave
number is the `wave` field of the `STATE.json.waves[]` item; for a list-shaped wave, its position counted from 1).
After every gate-2 STATE write that sets `accepted` (`/delixcrew:review` §4; never after `escalated`), whatever the
archive result: a free slot means fewer `in_progress`, `in_review` and `fixing` cards than `delix.json.max_parallel`; an
eligible card is `open`, its wave is in `auto_open.waves`, and every card of every earlier wave is `accepted`. With a
free slot, open the first eligible card in wave and card id order:
- Tier 1–2 and `auto_open.session` equal to this session's id: `start_session` with `initiation: user_asked`,
  `use_worktree: true`, `context: fresh`, then the records above (`in_progress`, the implementer record, `session_id`).
- Tier 3, or `start_session` refused, or `auto_open.session` not this session's id: the one-click card
  (`initiation: own_initiative`); its `session_id` comes with its first note (step 5).
- The next card waits only because a card of an earlier wave is not `accepted` (`rejected`, `escalated` or still
  open): open nothing and tell the user in one line which card holds it.

## 5. Wait and collect
In Claude Desktop a card session's finish note only wakes you (Spec I REQ-3, K581): take the status and the PR from
`.delix/report.md` and `gh pr view`, never from the note's text. When the card's `session_id` is `null`, call
`list_sessions` with `{"linked": true}`: if exactly one row's title starts with `<project> | T<nnn> ` (with the
trailing space), write its id to `session_id` and, when the card is `open`, status `in_progress`; otherwise leave it
`null` (K590).

When an implementer session finishes, `.delix/report.md` and a PR arrive; `STATE.json` status → `in_review`, `pr`
from the report's `**PR:**` line (the implementer writes no STATE), fill
`branch` (from `gh pr view <n> --json headRefName`, not from the report) and `session` in the last implementer record,
then `/delixcrew:review`. While waiting the lead **writes no code and does not do the card itself** (it pollutes the
context and skips the review).

Reply in the user's language; keep status values, verdict tokens and labels as written.
