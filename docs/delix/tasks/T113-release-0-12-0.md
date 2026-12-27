# T113 🔐 — Release 0.12.0: docs of the gate change, `allowed_tools`, version, CHANGELOG, site

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T113 | S | 3 | docs | 71 | open |

**🔐 Approved:** 2026-12-26 tahircengiz

> 🔐 Tier 3: `docs/delix/delix.json` and `plugins/delixcrew/.claude-plugin/plugin.json` are protected paths. The card and
> the change share one PR, without an implementer session, as for T110 and T111: the write gate closes `docs/delix/**`
> to an implementer. The registered lead does not change. This card and its PR stay outside the repository until T112
> is merged (K811); then the PR opens the same day.

**Goal (1 sentence):** Ship T112 as delixcrew **0.12.0** with docs that say what the gates now deny, how a project allows
an MCP tool, what an existing project does when it upgrades, and what the gates still do not check.

**Spec:** none. Sources: T112 and its merged diff, the CLAUDE.md rule "Site (GitHub Pages)".

## Files (base: main `4725390`, which holds T112)
- Modify 🔐: `plugins/delixcrew/.claude-plugin/plugin.json` (version line only)
- Modify 🔐: `docs/delix/delix.json` (the new key only)
- Modify: `README.md`, `README.tr.md`, `plugins/delixcrew/README.md`, `SECURITY.md`, `CHANGELOG.md`
- Modify: `STATUS.md` (version line; the status test compares it with the plugin version)
- Modify: `plugins/delixcrew/templates/delix.json`
- Modify: `plugins/delixcrew/skills/dispatch/SKILL.md` (§2), `plugins/delixcrew/skills/implement/SKILL.md` (§0, §3)
- Modify: `site/index.html`, `site/usage.html`, `site/tr/index.html`, `site/tr/usage.html`
- Create: `docs/delix/tasks/T113-release-0-12-0.md` (this card)
- Test: none new; the gate coverage test of T112 holds the behaviour that these texts describe.

## Decisions
- **K830 · No implementer session**, one PR with the card, as T111.
- **K831 · 0.12.0**, a minor version: a new key, and card sessions lose MCP tools until a project lists them.
- **K832 · `skills/start` does not change.** Its text is at the limit of `tests/start_mode_tests.sh` (1540 words). The
  template carries `"allowed_tools": []` with a comment, and `dispatch` §2 asks when a card needs a tool.
- **K833 · The role notes do not change.** The evidence rule for frontend and ui-ux stands in `implement` §3; one sentence
  there covers both. T115 edits `implement` §1, so the two changes do not touch.
- **K834 · This repository allows 11 built-in browser tools by full name** (navigate, resize, read, find, console, network,
  tabs). Not on the list: tools that click, type, upload, run page scripts, start a server, or carry other calls inside
  them. Screenshots of the site come from a command (headless Chrome).
- **K835 · Known limits names what a user must know to configure the key:** no hook checks a listed tool; the key is read
  from the worktree; sessions without a card; Claude Code before 2.1.332 (a skill's commands) and before 2.1.314
  (`Monitor`, from the hooks documentation, not measured); tools that Claude Code adds later.
- **delix-board stays 0.3.1:** nothing under `plugins/delix-board/` changed after `v0.11.1`.

## Verification command → expected output
- `bash tests/run_all.sh` → `ALL PASSED: 41 test files`, exit 0.
- `bash tests/site_tests.sh` → exit 0, `version 0.12.0 (2 marks)` on each of the 4 pages.
- `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0.
- `grep -rnF '0.11.1' site plugins/*/.claude-plugin STATUS.md SECURITY.md` → no output.
- `git diff --stat v0.11.1 -- plugins/delix-board` → no output.
- The hook of T112 in a card worktree with this repository's `delix.json`: the 11 names pass; `preview_start`, `computer`,
  `javascript_tool`, `browser_batch`, `form_input` and `file_upload` are denied.
- Upgrade trial in a separate config folder: an install of `v0.11.1` from a git marketplace, then
  `claude plugin marketplace update` and `claude plugin update`, gives 0.12.0; a card worktree without the key denies an
  MCP tool, and after the key reaches it by `git fetch` and `git rebase` the same call passes.

**App flow:** `none: docs, configuration and version text; the project has no verify-app skill`

## Review Focus
- Every sentence about the gates against `write_gate.py`, `hooks.json` and `gate_coverage_tests.sh`: no more, no less.
- English and Turkish say the same. The upgrade step is complete for a project with a running card.
- Only the version line changes in `plugin.json`, only the new key in `docs/delix/delix.json`.

## Don'ts
- No push, PR, merge, tag, release or advisory without the maintainer's own yes for that step.
- No change to hook scripts or tests. Add files by name, not with `git add -A` (`__pycache__` is not ignored).

## Review findings (filled by the lead)
- Round 1 (`f970982`, PR #181): qa ACCEPT_WITH_NOTES (3 P2), security 🔐 HUMAN_APPROVAL for the protected paths only, one
  Low on the text. The lead fixed them before the merge (K838).
- Round 2 (`892e8dd`): CI green. qa ACCEPT_WITH_NOTES (1 P2), security 🔐 HUMAN_APPROVAL for the protected paths only, one
  Low. Both are text and are fixed in the records PR: the `write_gate` caption of the site said "only", and the upgrade step
  now fetches one branch, so that `--force-with-lease` still notices a commit someone else pushed to the card branch.
- Gate 2: maintainer 2026-12-26; merged as `1354a09`; tag `v0.12.0` and the GitHub Release the same day.
