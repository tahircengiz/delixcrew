---
name: lead
description: Shows or moves the project's registered lead session (Claude Desktop, Code tab). Without an argument it shows the lead that docs/delix/STATE.json records; `takeover` makes this session the lead when no card session is open; `takeover --force` only after the user names the open cards in chat and says yes. Use when the user says "who is the lead", "take over the lead", or "/delixcrew:lead".
argument-hint: [takeover [--force]]
---

You are the `delix` lead; this step reads or moves the lead record and writes no code. Argument: $ARGUMENTS. The record
is `lead` in the main checkout's `docs/delix/STATE.json`; only `scripts/lead.py` writes it here (Spec I REQ-1, REQ-2).

## Show (no argument)
Run `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lead.py" show`. Exit 0 with `none`: no lead is registered; the next
`/delixcrew:dispatch`, `/delixcrew:review` or `/delixcrew:close` in Claude Desktop registers its session. Exit 0 with a
JSON line: give its title, session id and `since`. Any other exit: show the script's stderr line as it is.

## takeover
1. Without the `get_session` tool (terminal): write `Lead check: skipped (terminal)` and stop.
2. Call `get_session` with `self`, then run
   `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/lead.py" takeover --session <id> --title '<title>'`
   (the title in single quotes; write each `'` in it as `'\''`).
3. Exit 0: call `set_pinned("self", true)` (REQ-6). Stdout `ok`: this session already is the lead. Otherwise tell the
   user, from the `previous lead:` line, to unpin the old lead session and archive it themselves. The new `lead` goes
   into the next STATE record commit.
4. Exit 4: show the stderr line. A forced takeover is only for a lost lead (deleted, cannot be reopened): ask the user
   to name every open card in chat and say yes. Only after that yes run the same command with
   `--force --confirm <the cards the user named, comma-separated>`. Never run `--force` on your own. Exit 0: as step 3,
   and tell the user that those cards' finish notes go to the old lead, so you follow them with `/delixcrew:status`.
   Exit 4 again: show the stderr line and stop.
5. Exit 2 or 5: show the stderr line as it is and stop.

Reply in the user's language; keep status values and the script's lines as written.
