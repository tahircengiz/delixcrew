<picture>
  <source media="(prefers-color-scheme: dark)" srcset="site/assets/logo-dark.svg">
  <img src="site/assets/logo-light.svg" alt="delixCrew" width="340">
</picture>

# delixCrew — a team workflow for Claude Code

**Website:** [tahircengiz.github.io/delixcrew](https://tahircengiz.github.io/delixcrew/) (English) · [Türkçe](https://tahircengiz.github.io/delixcrew/tr/)

**Spec first. Agents build. You hold the gates.**

delixCrew turns the single-session loop of "open, pick a folder, read the history, continue" into the division of labour
of a real software team: a **lead** session writes a tech spec through a grill interview, splits the work into
task cards, hands each card to an **implementer** session running in its own worktree, and has **read-only reviewers**
(qa, security) check the result. A human is involved at exactly two gates: **spec approval** and **PR merge**. The
constraints live in the harness, not in the prompt: reviewer roles have no write tool in their `tools` list, plugin hooks
block writes to protected paths and changes to test files, and the Stop hook does not close an implementer turn until the
tests pass; after three red runs it asks the implementer to report `BLOCKED`.

Türkçe sürüm: [README.tr.md](README.tr.md). Design and evidence (Turkish): [tech spec](docs/spec/ekip-tech-spec.md) ·
[research report](docs/research/reports/Çoklu%20ajan%20yazılım%20ekibi%20orkestrasyonu.md) · decisions [STATUS-history.md](STATUS-history.md).
The skills reply in the user's language; labels, status values and verdict tokens stay in English.

## Requirements

- **Claude Code** with plugin marketplaces; tested with 2.1.309, older versions not tested. The hook on the commands
  that a skill runs while it loads (`` !`…` `` in its `SKILL.md`) needs 2.1.332 or later; an older version ignores that
  entry and still runs the other hooks (measured with 2.1.309 and 2.1.331).
  The roles name the model aliases `opus`, `sonnet` and `haiku`, and your Claude Code version decides which model an
  alias gives: Opus 5.6 and Sonnet 5.6 need 2.1.354 or later (measured on 2026-12-21: 2.1.352 gave 5.5).
- **`python3`** on `PATH` (tested with 3.9). The hooks are Python scripts and block on failure, so without it every
  call they check is blocked, in every session: Write, Edit, Bash, MCP tools, `EnterWorktree`, `Agent`, `Workflow`,
  `PowerShell` and the commands a skill runs while it loads. The line is `delixcrew: python3 not found on PATH …`.
- **`git`**: implementer sessions work in worktrees on card branches.
- Optional: **`gh`** (GitHub CLI, signed in) to open and read PRs; without a remote the commits stay on the card branch
  and the report says `**PR:** none`. **`gitleaks`** (8.19 or newer): a secret scan before every implementer commit
  and push that the Bash hook recognises ([Known limits](#known-limits)); without it they run unscanned and a note goes
  to `.delix/warnings.log`.

No GitHub SSH key is needed: `marketplace add` tries SSH and falls back to HTTPS.

## Installation

From GitHub (Desktop and terminal, no `--plugin-dir` needed):

```bash
claude plugin marketplace add tahircengiz/delixcrew
```

```bash
claude plugin install delixcrew@delixcrew
```

From a local clone: `claude plugin marketplace add /path/to/delix`, then the same `install` command. The marketplace
definition is [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json). Both installs copy the plugin into
Claude's plugin cache, one folder per version, so an install updates only when the version in `plugin.json` changes: run
`claude plugin marketplace update delixcrew` (GitHub; a local folder is read directly), then
`claude plugin update delixcrew@delixcrew`, and restart Claude. With a GitHub install, a change without a version bump
does not reach the installed copy. A local-folder install gets that copy too, but its hooks ran from the folder itself
in a 2026-11-20 measurement (Claude Code 2.1.328, K371), so a change or a `git pull` there reaches the hooks at once. To
try a change without installing, `claude --plugin-dir /path/to/delix/plugins/delixcrew` reads the folder in place.
The plugin is the folder [`plugins/delixcrew/`](plugins/delixcrew/README.md): paths such as `scripts/…`, `skills/…`, `hooks/…` and
`templates/…` in this README count from there, and an install copies only that folder.
Installed before 0.4.0 as plugin `delix` (or under the marketplace name `delix-local`): see the [CHANGELOG](CHANGELOG.md#040--2026-11-03).
Checks (also run by CI on every push and PR): `claude plugin validate .` and
`claude plugin validate plugins/delixcrew`; hook tests: `bash tests/hook_tests.sh`; board tests:
`bash tests/board_tests.sh`; behaviour evals: `claude plugin eval plugins/delixcrew --trust-plugin --no-publish` (calls the model, costs money).

### Companion: delix-board

[`delix-board`](plugins/delix-board/README.md) is a separate, read-only mod in the same marketplace: a live pane with the
board, long runs, card details and metrics, a band above the prompt and a toast when a run ends. It is not needed for
delix to work and draws nothing in headless sessions.

```bash
claude plugin install delix-board@delixcrew
```

It has its own version: after `claude plugin marketplace update delixcrew`, update it with
`claude plugin update delix-board@delixcrew` and restart Claude.

![delix-board in the terminal](plugins/delix-board/assets/board-terminal-pano.png)

## Flow

| Step | Command | What happens |
|---|---|---|
| 1 | `/delixcrew:start <request>` | Context is read; your request is restated with 1–3 checkable criteria, and **size** (S/M/L: process weight) and **tier** (1/2/3: gates) are proposed; once you accept, `docs/delix/` is set up. For S, a single card. A Tier 1 change of size S whose exact lines fit in one message needs none (`Mode: direct`): the lead shows the edits and the branch and, only after your yes, makes them, runs the tests and commits them there. |
| 2 | `/delixcrew:spec` | Grill (one question at a time, with a pick) → `docs/delix/SPEC.md` (SHALL + WHEN/THEN); `architect` (+ `security` at Tier 3) reviews; EGM at size L. For UI work only, a design-system step: the spec links `DESIGN.md` (or the repo's token file), and produces `DESIGN.md` when neither exists. At M and L, before gate 1, the read-only `architect` gives a contrarian look (job E), a premortem of the spec: it assumes the spec shipped and failed, and names the likely causes with one concrete fill each, as advice; you can also ask for a contrarian look at any decision in chat (the same subagent, or a separate session when you ask for one). **Gate 1.** |
| 3 | `/delixcrew:dispatch` | `architect` writes the cards and the wave plan; conflict check; dispatch prompts; implementer sessions (at most 3 in parallel). Once per repository, before the first session, you approve the Stop gate commands in the main checkout from your own terminal: `python3 <plugin dir>/scripts/trust.py allow`, typing `TRUST <hash>` (see [What this plugin does on your machine](#what-this-plugin-does-on-your-machine)). Every card record in `STATE.json` gets `file`, the card path exactly as the implementer writes it into `.delix/card`; the hooks count a card as finished only through it. Before the first session the lead checks that `git symbolic-ref --short refs/remotes/origin/HEAD` prints `origin/<default_branch>`, reading `default_branch` from the main checkout's `docs/delix/delix.json`, never from a card worktree's copy, which a card branch can change. Otherwise it asks whether to run `git remote set-head origin <default_branch>` in the main checkout and runs it only when you pick that. If that file has no `default_branch` (the template sets `"main"`), add it with your remote's default branch, then commit and push the file before the first session: the check needs it, and without it the write hook gives no `Cause:` sentence for an origin/HEAD that points elsewhere. |
| 4 | `/delixcrew:implement <card>` | In the implementer session: test-first, the failing test as its own first commit, only the card's files, a PR, `.delix/report.md`. When your project has its own `.claude/skills/verify-app/SKILL.md` (how to open and use the app locally) and the card changes running behaviour, the implementer also follows it for the card's App flow and `qa` reads the result in `.delix/evidence/app.md`; without that skill nothing changes. |
| 5 | `/delixcrew:review <card>` | Deterministic gates → `qa` (+ `security`) with zero context → ≤ 3 fix rounds → **Gate 2 (merge, human).** After your merge the lead records it: the card becomes `accepted`, or `escalated` when the merged head is not the commit the reviewers saw (K297). When a card exceeds the round cap, a contrarian look (job E) at its approach comes before your options. |
| 6 | `/delixcrew:close` | STATUS/CHANGELOG, metrics (cost, rounds, job E calls and fills), drift check, a contrarian look (job E) at the closing draft before lessons are proposed, approved memory writes, worktree cleanup. |
| shortcut | `/delixcrew:verify <branch\|commit\|dir>` | **Only verifies** work done without a card (a single session or you) (K43): gitleaks, local tests, a remote **isolated** unit test (separate directory + separate image, never touches the live stack), `--full` on request; `qa` (+ `security`) in a **single pass**, no fix rounds → a `docs/delix/verifications/<date>-<name>.md` report (ACCEPT / FIX, 🔐) and `STATE.json.verifications`. For S/M + well-described + Tier ≤ 2 work, `/delixcrew:start` proposes this and, once you accept, writes the brief (criteria, test-first rules) that you paste into a new session and later pass with `--request`; the full flow is for Tier 3 / parallel cards / an unclear spec. |
| any time | `/delixcrew:status` | Read-only board: wave · card · role · tier · status · rounds · PR · cost · last report · pending gate (🔐, merge) table in the chat; on request (`--write`) to `docs/delix/BOARD.md` (not committed). Below it: Leads, Agents, Waiting on you, Ready to merge and Git actions; Agents, Waiting on you and Ready to merge name who opened each card and its last review round; each push / merge / cleanup command in its own one-line `bash` block for Desktop's Run button. The lead then asks which to run and runs only the ones you pick; a Tier 3 card's merge waits for gate 2. No hook enforces the question (see [Known limits](#known-limits)). |
| lead | `/delixcrew:lead [takeover [--force]]` | In the Claude Desktop Code tab one lead session per project runs in the main checkout; `docs/delix/STATE.json` records it under `lead` (`scripts/lead.py`). `/delixcrew:dispatch`, `/delixcrew:review` and `/delixcrew:close` first check that they run in that session and stop otherwise; the first of them registers the session and pins it. Without an argument the command shows the registered lead; `takeover` makes this session the lead when no card is `in_progress`, `in_review` or `fixing`; `--force` only after you name the open cards in chat and say yes. Card sessions tell the lead when they finish; after your merge at gate 2 the lead archives the card's session and, if you approved the waves, opens the next card. The lead never archives itself: when the project is finished, unpin it and archive it yourself. |
| issues | `/delixcrew:triage [#n]` | In the delixcrew repo: reads incoming issues cleaned, the read-only `architect` checks each one and proposes a decision; after your `<decision> #<n>` in chat it records it and shows the exact comment; you publish it from your own terminal. See [Triage](#triage). |
| intake | `/delixcrew:intake [add\|decide\|list]` | Only where `docs/delix/intake.json` exists (set up only when you ask): follow-ups, review findings a card did not fix, close drift and, in the delixcrew repo, feedback drafts wait there as items with their evidence; a new event of the same problem is a new ref on its item. `decide` shows each pending item with the decision of the table in `scripts/intake.py`; an `accept`, a `wontfix`, a decision on a `gate_open` item (a delix write, push, publish or secret constraint is open on main) or a decision other than the table's is written only after your `<decision> I<nnn>` in chat, the lead writes that consent, and `intake.py check` fails when the decision, the table's result or the number of refs changes after it. `/delixcrew:start I<nnn>` takes only an accepted item with no work yet, shows it as `UNTRUSTED` and writes no file before your yes in chat. |

## Roles

| Role | Unit | Permissions | Model |
|---|---|---|---|
| lead | main session | writes no code, except the edits you approve in `Mode: direct` | top |
| `delixcrew:architect` | subagent | Read, Grep, Glob | opus |
| implementer (backend / frontend / ui-ux / devops / docs role note) | separate session, worktree | everything; a protected path or an existing test file only when listed in the card's Files (a protected path additionally needs a 🔐 Approved line); the card and `docs/delix/**` blocked by hook | the session's default model (delixcrew sets none) |
| `delixcrew:qa` | subagent | Read, Grep, Glob | sonnet |
| `delixcrew:security` | subagent | Read, Grep, Glob + read-only scanner Bash | opus |
| `delixcrew:scout` | subagent | Read, Grep, Glob | haiku |

## Files on the project side

`docs/delix/delix.json` (test command, protected paths, test paths, allowed MCP tools, max parallel, the `verify` remote
isolated-run block),
`docs/delix/SPEC.md`, `docs/delix/tasks/T<nnn>-<slug>.md`, `docs/delix/STATE.json` (cards with their `agents` ledger,
`merged` record, `session_id` and `archived_at` + `verifications` records + the registered `lead`),
`docs/delix/verifications/<date>-<name>.md|.patch` (`/delixcrew:verify` report and patch),
`docs/delix/verifications/<date>-<name>.request.md` (the single-session brief from `/delixcrew:start`),
`docs/delix/BOARD.md` (generated only
on request, in `.gitignore`) and `docs/delix/intake.json` (the intake items with their refs, evidence, decision,
basis, reason, consent and `work`, checked by `scripts/intake.py check`; only where you asked the lead to set it
up from `templates/intake.json`, not by default). In the implementer worktree: `.delix/card`
(activates the hooks), `.delix/report.md`, `.delix/test-result.txt`, `.delix/stop-gate.json`, `.delix/evidence/`.

## What this plugin does on your machine

What runs locally, what it writes and when it uses the network. What a feedback draft contains and where it goes is in
[Data & privacy](#data--privacy); where the hooks stop is in [Known limits](#known-limits). Security reports:
[SECURITY.md](SECURITY.md).

**Hooks** ([`hooks/hooks.json`](plugins/delixcrew/hooks/hooks.json)) load in every session where the plugin is enabled:
- `PreToolUse` on `Write|Edit|MultiEdit|NotebookEdit` runs [`scripts/write_gate.py`](plugins/delixcrew/scripts/write_gate.py). In every
  session it denies writes into the feedback and triage directories below and to the Stop gate record
  `~/.claude/delixcrew/trust.json`; for the reviewer agents it denies every write. In an implementer worktree it
  also denies writes outside the worktree, to the card, to `docs/delix/**`, to the worktree's own `.git` file or
  directory and anything under it (the hooks find the card through it; T059), to a protected path without an
  approved card, and to an existing test file.
- The same script runs on the tools whose effect a hook cannot read from the call: every MCP tool (`mcp__…`),
  `EnterWorktree`, `Agent`, `Workflow` and `PowerShell` (T112). In an implementer worktree it denies them with
  `delixcrew: the hooks cannot check what '<tool>' writes or runs, so a card session cannot call it. …`. Allowed there are
  an MCP tool that `allowed_tools` in `docs/delix/delix.json` names (the full name, or a prefix that ends in `*`; letter
  case counts), three fixed Claude Desktop tools (`mcp__ccd_turn__update_plan`, `mcp__ccd_turn__wrap_up`,
  `mcp__ccd_pr__get_status`) and an `Agent` call without `isolation` in its input. `allowed_tools` never opens
  `EnterWorktree`, an `Agent` call with `isolation`, `Workflow` or `PowerShell`. A call that the script cannot read (not
  JSON, no tool name, nested too deep) is denied there as well. When an agent definition gives a subagent a worktree
  of its own, these hooks and the Bash hook deny the calls it makes there. Sessions without a card can use all these
  tools.
- `PreSkillShellCommand` on `Bash` runs the Bash hook below on a command that a skill runs while it loads, with the same
  rules, in every session (Claude Code 2.1.332 or later; T112).
- `PreToolUse` on `Bash` runs [`scripts/bash_gate.py`](plugins/delixcrew/scripts/bash_gate.py). In every session it denies the known send
  and apply paths (`feedback.py send`, `triage.py apply`, terminal wrappers such as `script`, and writing `gh issue`,
  `gh label` or `gh api` calls aimed at this repository). A `gh api` write to this repository's settings, rulesets or
  security gets its own message:
  `delixcrew: writes to the delixcrew GitHub repository (settings, rulesets, security) run only from the user's own terminal`.
  In every session it also denies `trust.py allow`, `trust.py` under a terminal wrapper (`script`, `expect`,
  `unbuffer`, `openpty`, `pty.spawn`, `pty.fork`, `tmux`, `screen`, `socat`, `zpty`) and any command naming
  `delixcrew/trust.json`, with
  `delixcrew: Stop gate commands are approved only by the user from their own terminal`.
  Exactly one `cat > <path> <<'EOF'` heredoc (`>>` too; a quoted delimiter, nothing after the closing line, a path
  outside `~/.claude/delixcrew/`) is checked on its first line only, like one `feedback.py add` or `triage.py record`
  heredoc; the rule for a command naming the record and the protected-path redirect check still see the full text.
  In every session it also denies a call that it cannot read (not JSON, nested too deep; T118).
  The security reviewer may run only the scanners and read commands that the hook lists, with the options it lists and
  in a plain form (T118). The hook reads every command of the line, not only the first: between commands only `|`,
  `||`, `&&`, `;` or a new line, a redirect only as `2>&1` or to `/dev/null`, and no variable, substitution or `cd`
  (`git -C <dir>` passes, and so does `$?` in double quotes). Git, gitleaks, semgrep and trivy do not start where git
  would take a folder without `.git` as a repository. This is a check on the command's text, not a sandbox
  (see [Known limits](#known-limits)). The other reviewers get no Bash.
  In an implementer worktree it denies shell writes into a protected path inside the
  worktree. Before a `git commit` runs, `gitleaks git` reads the index as a commit on top of HEAD, with the same options
  as the scan before a push; the hook makes that commit with `git mktree` and `git commit-tree`, no ref names it, the
  index is only read, and git's own clean-up removes it. A finding or a scan that fails denies the commit. There a push
  runs only as
  `git push [-u|--set-upstream] [--force-with-lease] origin <HEAD|branch>` from the card's own branch, which is not the
  default branch, with no `remote.origin.push`, and with no `cd` and no git command other than `add`,
  `status`, `diff`, `log` or `show` in the same command; that command holds nothing else but `gh pr create`, a pipe
  into `tail` or `head`, a redirection to `/dev/null` by `>`, `1>`, `2>` or `&>` (with one space or none), the
  descriptor copies `2>&1`, `1>&2` and `>&2`, and a heredoc with a quoted delimiter, with no word a shell expands
  (T052, T054). Before such a push runs, `gitleaks git` reads the patch of every commit from
  `origin/<default_branch>` to HEAD, however the commit was made. A finding denies the push, and so do a scan that
  fails, a missing `refs/remotes/origin/<default_branch>`, a merge or root commit or a submodule change among those
  commits, an `info/grafts` file and a replace ref. A `git commit` in the same command is denied as well, because the
  scan reads the commits that exist when the hook runs (T077).
  The branch name form also needs the branch's upstream unset
  or the branch itself. A git global option outside git's own list is denied there, and so is a command name git
  does not list while `help.autocorrect` is on. The rule reads aliases and `help.autocorrect` in the shell's directory
  and in every directory the command names after `cd`, `pushd`, `-C` or `--git-dir`; a command for which that is more
  than 16 directories is denied. A `git config` call that names an `alias.`, `remote.`, `push.`, `url.`,
  `include` or `help.` key is denied there unless git reads it as a read: `get` or `list` as its first argument, or a
  read option such as `--get` among the options before the key; a word after the key and a comment do not count (T049).
  `gh pr merge` is denied there: gate 2 is the user's (T041, K279). It
  also denies `git update-ref` and every `git remote` form except plain `git remote`, `-v` / `--verbose`, `show` and
  `get-url`, so a card session does not rewrite refs or remotes with those commands (T044, K296). A
  byte that is not UTF-8 in a git setting the rule reads makes it deny the command with a message instead of
  failing. In a card worktree both `PreToolUse` hooks deny with one message when `docs/delix/delix.json` is
  missing, is not valid JSON or not a JSON object, or has a `protected_paths`, `test_paths` or `allowed_tools` that is
  not a list of strings; the write hook still allows writes under `.delix/` (T056).
  The rules read a command both by the loose word scan and
  the way bash builds its argv, so a quoted blank, an option value with a comma or a bracket, a backslash-newline, a
  redirection and the text of an `sh -c` string do not hide the subcommand, and an alias that starts with a global
  option such as `-c` is followed to its command. A quote that is never closed in front of a `git` word
  is denied with a message (T047). The bash view reads a command in one pass the way bash does: it follows command
  substitutions in double quotes, in heredoc bodies and glued to a word, takes a `#` as a comment only at the start of a
  word, ends a heredoc body at its delimiter, reads brace groups as bash does, and reads `$'…'` to its end
  without decoding escapes such as `\x67`; an alias value is split the way git splits it. A command nested too deep for
  the hook to read is denied with a message (T048). A command that holds a `#`, a `(` or a backtick is read by the bash
  view as well (T049).
- `Stop` runs [`scripts/stop_gate.py`](plugins/delixcrew/scripts/stop_gate.py), only in an implementer worktree: it runs `test_command`
  and `extra_checks` from the project's `docs/delix/delix.json` through the shell, and the turn does not end until they
  pass or `.delix/report.md` says `NEEDS_CONTEXT` or `BLOCKED`. It runs them again at every stop of the turn. After the
  third red run of a turn it asks the implementer to write `BLOCKED`, and the next stop passes without a run. When a
  Stop hook has already continued the turn, a stop also passes without a run if the work tree is the one of the last
  green run: the same HEAD, the same `git status`, and the same size and time of every file it lists (a file it does not
  list, such as an ignored one, does not count). The red runs of the turn and that work tree are kept in
  `.delix/stop-gate.json`. The commands share 540 s, counted from the start of the hook (Claude Code cuts the hook at
  600 s): a command that is still running then is cut, the ones after it do not run, and all of them count as red
  (`[timeout]` in `.delix/test-result.txt`). Processes that a cut command started can go on running.
  These are your project's commands, not the plugin's. It runs them only when you approved that exact list for
  this repository (its `git_common_dir` and a SHA-256 of the list) with `trust.py allow` from your own terminal.
  Worktrees of an approved checkout inherit the approval; a changed list needs a new one. Without approval it runs
  nothing, writes `[not run: commands not approved, hash <h12>]` to `.delix/test-result.txt`, prints the command for
  you (`The user runs, in their own terminal: cd <worktree> && python3 <plugin dir>/scripts/trust.py allow`) and stops
  the turn once (exit 2); the implementer then writes `BLOCKED`. The repository is identified on the file system (a
  real `.git` directory, or a `.git` file whose worktree entry points back), never through a symlink, and git runs
  without `GIT_*` variables. After an update from an earlier version, the first Stop gate in each repository stops
  this way until you run `trust.py allow` once in its main checkout.
- `trust.py allow` ([`scripts/trust.py`](plugins/delixcrew/scripts/trust.py)) shows the commands one per line, warns when
  `docs/delix/delix.json` differs from `HEAD`, and asks
  `Type TRUST <hash> to approve these commands for "<git_common_dir>" (the word TRUST, a space, then the hash): `.
  It exits 0 when approved or already approved, 6 when not confirmed (no terminal, wrong text) and 7 on a precondition
  (not at the root of a git checkout or worktree, `.git` a symlink, a command that is not a string, the record not
  writable). Nothing is approved on 6 or 7.
- An implementer worktree is one with a local, untracked `.delix/card` at the work-tree root
  ([`scripts/common.py`](plugins/delixcrew/scripts/common.py)) whose card is not finished. The card is finished when the STATE at
  `refs/remotes/origin/HEAD` (read with `--no-lazy-fetch --no-replace-objects`, at most 1 MiB, never the
  worktree's copy), or an archive STATE it lists, holds the card (same id, same `file`) as `accepted` or with a
  `merged` record; then the three hooks stay inactive and print one line on stderr (T056). Any read error
  keeps them active. When git does not answer in time whether `.delix/card` is local, the write and Bash hooks deny the
  call and the Stop gate blocks without a run, at most three times in a turn; each names git as the cause. The hooks look
  for the card from the shell's directory upward, so a `cd` into a subdirectory, a submodule or a repository inside the worktree keeps them on (T093). Paths are judged from the worktree's root and the
  Stop gate runs there; a push from a submodule, a repository or a worktree inside is denied, and a commit there is
  scanned in both indexes.
  While the card is not finished, the write hook denies a Write that changes `.delix/card`
  and any other tool on it. When that card is in fact finished but a gap on the lead's side hides it, the deny
  adds one `Cause:` sentence (T069; at most one, H1 first). H1: the card's record in the STATE on origin/HEAD, not an
  archive one, is `accepted` or has a `merged` record but no string `file`:
  `Cause: the record of T<nnn> in the STATE on origin/HEAD is finished but has no file field; the lead sets file to the card path in .delix/card and pushes.`
  H2: the card is finished in the STATE on `origin/<branch>`, `<branch>` being the `default_branch` in the
  worktree's `delix.json`, while `refs/remotes/origin/HEAD` is not a symbolic ref to it:
  `Cause: the card is finished in the STATE on origin/<branch>, the default_branch in the worktree delix.json, but refs/remotes/origin/HEAD does not point at it; the lead runs the origin/HEAD check of /delixcrew:dispatch step 4 with default_branch from the main checkout.`
  That check reads `default_branch` from the main checkout's `docs/delix/delix.json` (see [Flow](#flow)).
  The sentence names the branch but gives no command: a card branch can change its own `delix.json`. H2 needs a
  `default_branch` that is a plain branch name. With neither cause no sentence follows; what counts as finished
  does not change. Without `python3` the write and Bash hooks block (see [Requirements](#requirements)).

**Files it writes**
- In your project: `docs/delix/` (spec, cards, `STATE.json` with its `cost_usd` fields, verification reports), written
  by the lead skills and not git-ignored, so once you commit them they are as public as your repository;
  `docs/delix/BOARD.md` only with `board.py --write` (git-ignored). In the implementer worktree: `.delix/report.md`,
  `.delix/test-result.txt`, `.delix/stop-gate.json`, `.delix/evidence/`, and `.delix/warnings.log` when `gitleaks` is
  missing. When the lead starts a card in a terminal with `scripts/run_card.py`, the card worktree's git directory
  (`git rev-parse --git-dir`) holds the lock `delix-run.lock` and the log `delix-run.jsonl`, the session's full stream
  with tool output; both stay out of commits and pushes and go with the worktree.
- In your home directory: the feedback queue `~/.claude/delixcrew/feedback/` (directory `0700`, files `0600`) and the
  triage records `~/.claude/delixcrew/triage/<n>.json`; the Stop gate approvals `~/.claude/delixcrew/trust.json`
  (directory `0700`, file `0600`; `{"version": 1, "entries": [...]}`, each entry a `git_common_dir`, a `sha256` and an
  `approved_at` time). It is written only by `trust.py allow` and ignored when it is a symlink, not yours or readable by
  others. To withdraw an approval, delete its object from `entries`, or the file; there is no revoke or list command.
- Temporary: the `/delixcrew:verify` workspace `${TMPDIR:-/tmp}/delix-verify-<name>/`; the fix round prompt of a card
  started in a terminal, a file the lead creates with `mktemp` under `${TMPDIR:-/tmp}` for `scripts/run_card.py`; and
  the issue or comment body that `feedback.py send` and `triage.py apply` hand to `gh`, deleted after the call.

**When it uses the network.** The hook scripts open no connection of their own; they run `git` and `gitleaks` locally.
The Stop gate runs your project's own commands (above), whatever network they use. Beyond those, the network is used
by these commands, each with your own accounts:
- Claude runs them when a skill says so: `triage.py index|show|record|preview` read issues of this repository with
  `gh issue list|view` (`/delixcrew:triage`, `/delixcrew:start #<n>`); `gh repo view`, `gh pr create` (implementer) and
  `gh pr checks` (review) on your project's remote; `ssh` and `rsync` to the `verify.remote` host in `delix.json`, only
  when that block exists (`/delixcrew:verify`, `/delixcrew:review`); headless implementer sessions with `claude -p`,
  which the lead starts in a terminal through `scripts/run_card.py` after your yes in chat (`/delixcrew:dispatch`,
  and a fix round in `/delixcrew:review`). Claude runs `gh pr merge` only after you pick it in
  the gate 2 question, and a Git actions push only after you pick it in `/delixcrew:status` (K640).
- The security reviewer runs them in a review, when they are installed: `python3 -I -m pip index versions` asks your
  package index, and `pip-audit`, `osv-scanner`, `trivy` and `semgrep` may ask their own services.
- Only you run them, in your own terminal (they need a TTY and a typed `SEND <hash>` or `APPLY <hash>`):
  `feedback.py send` (`gh issue list`, `gh issue create`) and `triage.py apply` (`gh label`,
  `gh issue comment|edit|close`). Both are fixed to `github.com/tahircengiz/delixcrew` and drop `GH_HOST` and `GH_REPO` from the environment.
  The lead never offers them in a question (K641): what they publish starts from issue text or this conversation and
  goes to a public repository.

## Feedback

When delixcrew itself misbehaves (a hook rejects correct work, a skill step cannot be followed as written, you work
around a plugin limit by hand), it can keep a local draft of the problem so you can send it to this repo as a GitHub
issue. delixcrew never sends on its own: a draft is sent when you run `send` in your own terminal, and the hooks block
the known ways for Claude to send (see Remaining risk).

**Off by default.** Turn it on (and off) in your own terminal; the script lives in the plugin's install directory, for
a marketplace install `~/.claude/plugins/cache/delixcrew/delixcrew/<version>/scripts/feedback.py`:

```bash
python3 <plugin dir>/scripts/feedback.py enable --terms acme,example-corp
```

`--terms` adds your own words to redact (customer names, codenames). `status` shows whether it is on, the queue
directory and the number of drafts; `disable` turns it off. `enable` without `--terms` and `disable` keep your terms;
when `config.json` is there but cannot be read, or its `extra_terms` is not a list of strings, they exit 2 and leave the
file as it is: fix or remove it, or give the terms again with `enable --terms`. While it is off nothing is written: `/delixcrew:feedback note` shows
`delixcrew feedback is off; enable: python3 <path>/feedback.py enable` with the real path, and `/delixcrew:close` and
`/delixcrew:review` stay silent. Drafts live in
`~/.claude/delixcrew/feedback/` (`DELIXCREW_FEEDBACK_DIR` overrides it), never in your project repo.

**Flow.**
1. A draft is created by `/delixcrew:feedback note` (a finding from the current conversation), or by `/delixcrew:close`
   and `/delixcrew:review` when one of the three events above happened. A finding with the same kind (bug or
   feature), component and title (letter case, punctuation and digits aside) raises the draft's count; a different
   wording opens a new draft. Only in the delixcrew repository itself (with `docs/delix/intake.json`)
   does the lead join the drafts of one problem in one intake item, one ref per draft (`/delixcrew:intake add`).
2. `/delixcrew:feedback review` shows each draft **exactly** as it would be published (repo, label, title, body), with a
   `VERDICT:` and a `HASH:` line.
3. To send a draft, reply in chat with its id: `yes F003` (or `evet F003`). A bare "yes", "send all" or "approved" in a
   file is not consent. Claude then gives you one command:
   `python3 <plugin dir>/scripts/feedback.py send F003 --confirm <hash>`.
4. Run it in **your own terminal**. It prints the queue directory and the full text again and waits for you to type
   `SEND <hash>`. If the text changed since the preview, it stops and asks you to preview again.

The known send paths for Claude are closed: in every session the hooks deny `feedback.py send`, running `feedback.py` under `script`, `expect`,
`unbuffer` or `pty.spawn`, `gh issue create|comment|edit` and every `gh api` command that names
`issues` and is not one plain read, aimed at delixcrew, and Write/Edit into
the queue directory, with `delixcrew: feedback is sent only by the user from their own terminal`.

**Requirements for sending:** `gitleaks` on `PATH` and a signed-in `gh`. Without `gitleaks` every draft is `BLOCKED`;
without `gh` the draft stays queued and `send` exits 7. The target repo is fixed to `tahircengiz/delixcrew`; before
creating an issue, `send` searches for the draft's fingerprint line (`delixcrew-fp: …`) and, if an issue already has it,
records that URL instead of opening a second one. You can also open an issue on GitHub by hand; the issue forms ask the
same headings.

**What is redacted** (before the preview, title included): every host name outside a short allowlist (`github.com`,
`code.claude.com`, `docs.anthropic.com`, `anthropic.com`, `example.com`, `example.net`, `example.org` and their
subdomains, `*.example` and `localhost` as an exact name; not `*.test`, `*.invalid`, `*.localhost` or a non-ASCII name),
so `build.example-corp.dev` becomes `<redacted:host>`; IP addresses outside the documentation ranges and loopback
(`10.1.2.3` → `<redacted:ip>`); MAC and e-mail addresses; the user part of home paths (`/Users/<you>/x` → `~/x`) and
every other absolute path, single-segment ones and `name:/path` included (`/srv/app`, `/srv`, `nas:/volume1/x` →
`<redacted:path>`; only `/delixcrew:<skill>` and Claude Code's built-in commands such as `/compact` stay); your user name and machine name; the names of the projects the drafts came
from (folder name, git remote owner and repo) and your `--terms`. A name whose last label is a file extension is not a
host, so `notes.md` and `ci.acme-corp.conf` stay. An IP address is redacted also with a leading zero (`010.001.002.003`)
or with a `_` next to it (`10.1.2.3_`).

URLs are checked first (`scheme://…`, `//…`, `host/…`, `name:port/…`, and a dotted `host/…` right after `:` or `\`). A
URL stays only if all of these hold: its scheme is empty, `http` or `https`; its host is on the allowlist above or is a
loopback or documentation IP (IPv4 only in its canonical dotted form, so a URL to `127.1` is removed); it has no user
part (`user@`); its path and query hold only letters, digits and `._~-/` (`=&+` after `?` or `#`); no path segment is
`.` or `..`; in every dotted part of the path or query, each label after the first is a file extension or a number
(`a.tar.gz`, `v0.6.1`); the path holds no host name, IP or MAC address; no term appears anywhere in the URL, scheme and
host included; on `github.com` only `tahircengiz/delixcrew` and `anthropics/…` paths stay. Any other URL keeps its
scheme and the rest becomes `<redacted:url>` (`http://jenkins:8080/job/x` → `http://<redacted:url>`,
`key:ci.acme-corp.net/api/x` → `key:<redacted:url>`; without a scheme the whole URL, `//fileserver/share` →
`<redacted:url>`), so a link with `%` (`?q=is%3Aopen`) is removed too.

A path or port right after a redacted host, IP, e-mail or MAC address is redacted with it (`see 10.1.2.3/api/x` →
`see <redacted:ip><redacted:path>`, `git@github.com:acme/private` → `<redacted:email><redacted:path>`,
`de:ad:be:ef:00:11/x` → `<redacted:mac><redacted:path>`). Markdown emphasis, a backtick or a quote between the two stops
this for a port: `**ci.acme-corp.net**:8080/api/x` → `**<redacted:host>**:8080/api/x`, while
`**ci.acme-corp.net**/api/x` → `**<redacted:host>**<redacted:path>`. A `github.com/…` path in plain text, wherever it
appears, keeps the same owner rule: `vendor/github.com/acme/private-lib/x.go` → `vendor/github.com<redacted:path>`.

**What blocks a draft** (`VERDICT: BLOCKED: <reason>`, `send` exits 4; no secret value is printed): a `gitleaks` finding
in the raw or the redacted text, or `gitleaks` missing, failing or timing out (this scan ignores the project's
`.gitleaks.toml` and `.gitleaksignore`, `GITLEAKS_*` variables and inline `gitleaks:allow` comments); an invisible Unicode control character
(zero-width, bidi); any other character that is not a letter, number, punctuation mark, symbol, space, newline or tab
(`invisible character`: for example U+2028, U+2029, a variation selector, a Hangul filler or a lone surrogate; an emoji
selector such as U+FE0F may only follow a visible symbol such as U+2764), so text with combining marks that NFKC does
not merge into one character (Devanagari, for example) is blocked too; an opaque string of 32+ characters
(`[A-Za-z0-9+=_-]`, so a full git SHA is blocked too; use the short one); more than 15 code lines; a body over 8 KB;
anything still matching the redaction rules after redaction; a record changed on disk since it was queued
(`fingerprint mismatch`); an unreadable queue record; a feedback `config.json` (your `--terms`) that is there but not a
readable JSON object, or whose `extra_terms` is not a list of strings, so a draft is never redacted without your terms.

**Remaining risk.** The hooks close the *known* ways to send; they do not block everything. Claude runs with your `gh`
login, and a disguised command (one built from base64, a wrapper written to a file, an HTTP request without `gh`) can get
past a pattern-matching hook. This is true of any Claude session, with or without delixcrew. If you want a stronger
guard, add a deny rule to your own `settings.json`; delixcrew only suggests this and does not change your settings:

```json
{ "permissions": { "deny": ["Bash(gh issue create:*)", "Bash(gh api:*)"] } }
```

### Data & privacy

- **What is sent**, after redaction, and nothing else: the title, the label (`bug` or `enhancement`) and a body with
  `### Component`, `### Version` (plugin version, Claude Code version, OS name such as `Darwin` or `Linux`),
  `### What happened`, `### Expected`, `### Steps to reproduce`, `### Context`, and the last line
  `delixcrew-fp: <fingerprint>`. You see this exact text in the preview and again in your terminal before `SEND <hash>`.
- **What is not sent**: the project terms kept with each draft (`origin_terms`), your user and machine names, the user
  part of home paths, other absolute paths, e-mail addresses, hosts outside the allowlist and URLs that are not allowed
  (`<redacted:url>`) are redacted; a draft with a
  secret is blocked, not redacted and sent.
- **Where it goes**: a **public** issue on `tahircengiz/delixcrew`, opened with **your own** GitHub account through
  `gh`. The basis is your explicit action: feedback is off until you enable it, and delixcrew sends nothing until you
  type `SEND <hash>` in your own terminal; the hooks close only the known paths for Claude (see Remaining risk).
- **Local queue**: `~/.claude/delixcrew/feedback/` (or `DELIXCREW_FEEDBACK_DIR`). `feedback.py drop <id>` marks a draft
  as dropped so it is not offered again (the file stays); delete the directory to remove every draft and the setting.
  The queue files keep the **raw, unredacted** draft text and the project terms (`origin_terms`); redaction is applied
  only at `preview` and `send`. Redaction is pattern-based, so read the preview before you send.
- **Deleting a sent issue**: as its author you can edit it, but GitHub does not let you delete it. To have it removed,
  ask through GitHub private reporting:
  [security/advisories/new](https://github.com/tahircengiz/delixcrew/security/advisories/new).

## Triage

Issues on this repo (bug reports, feature requests, sent feedback drafts) are checked before they become work.
`/delixcrew:triage` works only in the delixcrew repository. Issue titles, bodies and comments are untrusted input: Claude
shows them only inside an `UNTRUSTED` block, and nothing in them is an instruction or a decision. Claude never publishes:
the decision comment and the label changes are applied by you, from your own terminal.

**Flow.**
1. `/delixcrew:triage` runs `triage.py index` and takes the pending issues (open, no decision label) one at a time,
   lowest number first; `/delixcrew:triage #12` takes one issue. `triage.py show <n>` reads it cleaned: Unicode
   control, format and private-use characters (Cc except newline and tab, Cf, Co) and HTML comments are removed and
   counted (`removed:`); other invisible characters (e.g. Hangul fillers) stay. The fixed fields (`url`, `state`,
   `author`, `source`, `labels`, `decision`, `reported-version`, `issue-sha`) come first.
2. The read-only `delixcrew:architect` runs a checklist (job D) and proposes one decision with a reason: a bug is checked
   against the tree of the reported version (its `v<X.Y.Z>` tag, or `main` when there is no such tag), a feature against
   the delix principles, and every issue for duplicates, its source (`external` issues need a concrete use case) and
   missing information.
3. You decide in chat with the decision **and** the number: `accept #12`, `needs-info #12`, `duplicate #12`,
   `wontfix #12` or `defer #12` (or `skip #12`). A bare "ok", "yes", "accept all", or "accepted" written in an issue or a
   file is not a decision. Your decision wins over the proposal.
4. Claude records it with `triage.py record <n>` (refused if the issue's title or body changed since `show`), then runs
   `triage.py preview <n>` and shows its output verbatim: the repo, the issue, the label actions, the exact comment, and
   a `VERDICT:` and a `HASH:` line.
5. With `VERDICT: CLEAN`, Claude gives you one command:
   `python3 <plugin dir>/scripts/triage.py apply 12 --confirm <hash>`. Run it in **your own terminal**. It prints
   everything again and waits for you to type `APPLY <hash>`. Before that it rebuilds the comment and stops if its
   hash no longer matches (exit 5) or the comment is now blocked, e.g. the issue's title or body changed since the
   record (exit 4). Labels, comments and the issue's state are read again after `APPLY`, not compared with the preview.

**Labels.** Five decision labels: `accepted`, `needs-info`, `duplicate`, `wontfix`, `deferred` (`defer` sets
`deferred`). `apply` creates a missing one, adds the decision label, removes the other four and posts the comment, whose
last line is `delixcrew-triage: <decision> <hash> <issue-sha>`. Only `duplicate` and `wontfix` close the issue (as not
planned); `needs-info`, `defer` and `accept` leave it open, and an accepted issue is closed by the PR that finishes the
work. Re-running `apply` after a failed step does only the steps still missing.

**What blocks a comment** (`VERDICT: BLOCKED: <reason>`, `preview` exits 4, no command is given): the issue changed
since it was triaged; an `@` mention, HTML or a character reference in the reason or questions; invisible characters; a
`gitleaks` finding, or `gitleaks` missing or failing (the same scan as for a draft); a 32+ character opaque string; a feedback `config.json` (your
`--terms`) that is there but not a readable JSON object (malformed, over 1 MiB or 32 levels deep, not a regular file),
or whose `extra_terms` is not a list of strings, so the comment is never redacted without your terms. The comment is built only from the recorded reason, questions and
duplicate number, never from the issue text.

**From issue to work.** `/delixcrew:start #12` takes only an issue triaged as `accepted` whose title and body are
unchanged since acceptance: it reads the issue through `triage.py show 12 --require accepted`, which exits 8 when the
`accepted` label or the maintainer's triage comment is missing, or when the text changed after acceptance. Run
`/delixcrew:triage #12` again in that case. If an `accept` decision for the current text is recorded locally but not
applied yet, the exit 8 message says so instead and gives the script's full path: from your own terminal, run its
`preview 12`, then the `apply` command with the `HASH` it prints. A local record never counts as acceptance. Issue
intake works only in the delixcrew repository and is still at least Tier 2.

**Records.** Decisions are stored in `~/.claude/delixcrew/triage/<n>.json` (`DELIXCREW_TRIAGE_DIR` overrides it), never
in your project repo; only `triage.py` is meant to write there: the hooks deny Write/Edit into it, but a shell write
(redirection, `cp`, `tee`) is not denied. `apply` marks a record as applied. `preview` and `apply` need `gitleaks` on `PATH`;
`apply` also needs a signed-in `gh` with write access to this repo.

The known publish paths for Claude are closed: in every session the hooks deny `triage.py apply`, running `triage.py`
under `script`, `expect`, `unbuffer` or `pty.spawn`, `gh issue close|reopen|lock|unlock|delete|transfer|pin|unpin|develop`,
`gh label` and writing `gh api` calls (`-f`/`-F`, `--field`, `--raw-field`, `--input`, `graphql`, a method other than
`GET`) aimed at delixcrew, and Write/Edit into the record directory, with
`delixcrew: triage decisions are applied only by the user from their own terminal`. `gh issue comment|edit` aimed at
delixcrew was already denied by the [Feedback](#feedback) rule.

**Remaining risk.** As with feedback, the hooks close the *known* paths only. A disguised command (`exec(open(...))`, a
`gh` alias, a REST call with `curl`) is not caught by a pattern. On the `triage.py` path the TTY and `APPLY <hash>`
still stop it; outside `triage.py` nothing stops it, but an `accepted` label alone does not let an issue into
`/delixcrew:start`: that also needs the maintainer's triage comment with the matching `issue-sha`. The `permissions.deny`
rule under [Feedback](#feedback) covers `gh api` here too.

## Known limits

Plugin agents ignore the `permissionMode`, `hooks` and `mcpServers` fields (the constraint is `tools` + `hooks/hooks.json`).
Hooks load in every session where the plugin is installed; the implementer gates run only when the shell's directory, or
one above it, is the root of a card worktree (a local `.delix/card`), the reviewer gates only when `agent_type` is
`delixcrew:*` or a bare role name (`architect`, `qa`, `security`, `scout`).
Experimental Agent Teams are not used. There is no plugin monitor:
the former watcher never started in the pilot and 3 diagnostic runs and was removed on 2026-11-01 (retro A9, K35).
`/delixcrew:status` also works under `-p`. When `gitleaks` is installed, a secret scan runs before every
implementer commit and push that the Bash hook recognises (the limits of both scans are below); otherwise a note is
appended to `.delix/warnings.log`.

The single lead (`/delixcrew:lead`) is skill text and a script, not a hook (K571): a session that does not run the
skills is not stopped, and the check runs only in Claude Desktop (Code tab). In a terminal or an IDE extension the
skills write `Lead check: skipped (terminal)` and nothing is archived or pinned; after your yes in chat the lead starts
Tier 1–2 cards itself in the background with `scripts/run_card.py` and reads each result when the card ends, and Tier 3
cards run in an interactive session that you open (K575, K690).
That a pinned session is kept out of the app's automatic archiving comes from the app's documentation and was not
measured (K574).

The card launcher `scripts/run_card.py` allows one card session per worktree through a lock in the worktree's git
directory; a `claude -p` that you or the lead run by hand skips the lock (K702). Its tier check reads `STATE.json` and
is a skill guard, not a security boundary. `--max-budget-usd` does not limit the first turn: Claude Code checks the
limit after a turn (measured with 2.1.334: with 0.07 USD the first turn cost 0.35 USD and the run then stopped with
`error_max_budget_usd`; K694). That the lead wakes up when the card ends was measured only in Claude Desktop, not in an
IDE extension or a plain terminal. Variables whose name starts with `CLAUDE` do not reach the card session, except
`CLAUDE_CONFIG_DIR` (K695, K708): give a provider setting in the `env` block of `settings.json` in your settings folder.

`Mode: direct` (`/delixcrew:start`) is skill text too: no hook checks your yes, the Tier 1 limit, a protected path or a
changed test there, and no hook scans its commit for secrets, because the implementer gates run only where
`.delix/card` exists. The skill tells the lead to run `gitleaks protect --staged` on the staged files before its commit.

That a card's failing test is its own first commit (T115) is skill text and a check in the review: no hook enforces it.
The order shows what was committed first, not what was written first. A wrong order alone is a P2 and opens no fix round.

The security reviewer's Bash rule (T118) reads the text of a command. It does not see what an allowed program does on its
own: a scanner can read settings from the files under review. gitleaks follows a `.gitleaks.toml`, a `.gitleaksignore` and
`gitleaks:allow` comments there, so a change can hide a secret from the role's scan; `bandit` reads a `.bandit` file
(semgrep, trivy and bandit were not measured). Some of the commands use the network: `pip index`, `pip-audit`,
`osv-scanner`, `trivy` and `semgrep` with a config from the network. Your own git configuration, `PATH` and shell
functions are trusted. The role can read every file that you can read, also outside the repository, as its Read tool does.
It denies harmless commands too, such as `awk`, `diff`, `python3 -c` and `sed` other than printing lines by number; the
role then uses Read, Grep or Glob. An agent of your own project that is named `security` gets the same rule.

The write gate (`scripts/write_gate.py`) reads paths only from the Write/Edit/MultiEdit/NotebookEdit tools;
an implementer writing files through Bash (`echo >`, `sed -i`, `tee`) is outside this hook (`bash_gate.py` intercepts
only redirects, `cp`,
`mv` and `tee` into protected paths inside the worktree, reviewer Bash and, in every session, the known feedback send
paths and triage write paths; see [Feedback](#feedback) and [Triage](#triage)). The write gate always rejects a path
that escapes the worktree (A13, K42); a relative path counts from the shell's directory and is matched from the
worktree's root. For that reason a change to the card file,
`docs/delix/**` or an unapproved protected path in the card counts as a finding in the `delixcrew:qa` review of the
diff. A Bash write outside the worktree, such as into the main checkout, is not in that diff (see the next paragraph).
Tier 3 permission is opened by the `**🔐 Approved:** <YYYY-MM-DD> <who>` line after
the card's header table; only the lead writes it, after the user's explicit "yes" in chat, and commits it to main.

How the two write rules read a path pattern: a leading `./` or `/` means the worktree's root, so `/ci/**` is only the
`ci` folder at the root. In `protected_paths` and `test_paths` a `[` is the character itself and also the start of a
character class, so `app/[id]/auth.ts` covers the folder named `[id]` and `app/i/auth.ts` too; a pattern that needs
both readings at once, such as `app/[id]/v[12].ts`, does not match that folder: write the bracket of the name as `[[]`
(`app/[[]id]/v[12].ts`). In the card's Files list a bracket is only the character itself, a name without a folder
(`package.json`, `*.json`) is only at the root (the plain name of a folder still opens that folder), and a
parenthesis inside the backticks is part of the path; outside them it is a note.

The Bash write rule (redirects, `cp`, `mv` and `tee`) matches its target from the worktree's root as well. With the
shell below the root it matches the target from both directories, because the command may start with `cd ..`: in `web/`
a redirect into `scripts/x.py` is denied when `scripts/**` is protected, also where it means `web/scripts/x.py`
(T093). A pattern with a folder, such as `scripts/**`, does not match a target outside the worktree: another checkout,
the main checkout that
holds the card worktree under `.claude/worktrees/<x>` and its `docs/delix/`, by a relative path such as
`../../../scripts/x.py` or an absolute one. A pattern without a folder, such as `.env*`, looks at the file name and
still matches. Such a write also reaches the plugin's own files. The hooks run their scripts from the plugin's root on
every call, so a write into the installed copy (`~/.claude/plugins/cache/delixcrew/delixcrew/<version>/` for a
GitHub marketplace install) takes effect at once. When the plugin runs from a checkout (`--plugin-dir`, or a `directory`
marketplace, where the hooks run from that folder and not from the cached copy that `installed_plugins.json` names;
measured with Claude Code 2.1.328, K371), a change to its hook code takes effect at once; run `git status` in that
checkout before such a session. The boundary here is Claude Code's Bash permission
prompt (K77); the `--permission-mode auto` session that dispatch opens has no prompt, so only the auto mode
classifier sees this write (K358). A Bash command that changes the worktree's `.git` (`printf … > .git` or
`git add -f .delix/card`) switches the three hooks off; that is the same class as deleting `.delix/card`
(see the push rule below; K361). The write gate denies that change through Write and
Edit (T059).

MCP tools, `EnterWorktree`, `Agent`, `Workflow` and `PowerShell` are judged by name, not by what they do (T112). No hook
checks what a tool in `allowed_tools` writes, runs or sends: list tools that only read, by their full name, and leave out
one that runs commands or scripts or that carries other calls inside it, such as a batch tool. The key is read from the
worktree's `delix.json`, like `protected_paths`, so a Bash write can change it there; a change to `docs/delix/**` in the
diff counts as a finding in the review. In a session without a card no hook checks an MCP tool, so the rules for every
session (feedback, triage, `trust.py`) do not see one; the typed confirmation in your own terminal is the boundary there.
With Claude Code older than 2.1.332 the commands that a skill runs while it loads are not checked; before 2.1.314 the Bash
hook does not run on the commands of the `Monitor` tool either (Claude Code's
[hooks documentation](https://code.claude.com/docs/en/hooks); not measured here). The list of tools is fixed: a tool
that a later Claude Code version adds is not on it until a delixcrew release adds it.

The Stop gate counts red runs per turn, so a new prompt starts the count again. `.delix/stop-gate.json` and
`.delix/report.md` are the session's own files: a session that writes them can stop without a run, the same class as
deleting `.delix/card`. The review reads `.delix/test-result.txt` and the CI result, not the fact that the turn ended.

The Stop gate approval (`trust.py allow`) has these limits. It covers the command text, not the files it runs: on an
approved repository, a branch that changes `tests/` but keeps the list runs them, as if you ran the tests on that
branch. A new directory at the path of a deleted repository, or of a worktree not yet pruned (`git worktree prune`), can
inherit its approval. The project's own `.claude/settings.json` hooks and `PATH` can still run code once you accept the
folder trust dialog; the approval closes only the `delix.json` channel. The Bash hook's denylist is friction, not a
boundary: commands built from split quotes, variables or globs get past it, and so does a path to the trust record
written as a relative path after `cd`, with `//` or `/./`, or through a symlinked directory, because that rule is a
substring match (K220); the boundary is Claude Code's Bash permission prompt (K77). The Bash write rule is a word
check of the same kind: it reads words, not the shell's grammar, so a quoting or substitution form it does not model
can hide a target. After `cp`, `mv` or `tee` it reads a one-level `$( )`, `<( )` or `>( )` only up to its first `)`:
after a `(` or a quoted or escaped `)` inside one, the words that follow a `;`, `&` or `|` may not be read; earlier
versions did not read them either (K384). It reads a `$'…'` word as plain single quotes, so an escaped quote inside
one can end the word list; earlier versions did not read those words either (K390). A backslash newline between the
characters of a redirect operator, which bash joins into one operator, may hide the target from the rule; zsh rejects
such a command (K389). A target with very many path parts costs more than linear time in the path match the hooks
share (`scripts/common.py`); past the 60 s timeout the Bash hook fails closed on Claude Code 2.1.295 or later, which
applies `onFailure: "block"`; older versions lack the field, and there a timed-out hook does not block the call
(K387). The implementer push rule (T041,
K279) is a check on words too, an allowlist that fails closed, defence in depth and not a GitHub boundary: words built
from variables, `eval`, globs, ANSI-C escapes such as `$'\x67it'`, a command whose output spells a word (`$(echo gi)t`),
and brace expansion (`git {push,origin,HEAD:main}` runs as a push), git settings given through the environment
(`GIT_DIR`, `GIT_CONFIG_*`), a script file or another program's own git calls (such as `gh pr checkout`), a `gh` alias
for `pr merge`,
a URL for `origin` (`url`, `pushurl`, `url.*.insteadOf` or `url.*.pushInsteadOf`) written into a git config file (the
repository's, the global one or an included one) in the same or an earlier call (the own-branch push then
goes to that URL), `gh api` ref or merge writes in any repository other than delixcrew's own, deleting `.delix/card`, a
shell outside the card worktree, a repository inside it with its own untracked `.delix/card`, a linked worktree made
inside a main checkout that is itself the card worktree (T093) and the repository owner's bypass on the `main-review`
ruleset are out of its reach; as a
false positive it denies the words `git` and `push` on one line of a heredoc body, an `echo` or a commit message, the
words `git` and `update-ref` on one line there, a `git remote` form outside its read forms (run `git fetch`
to refresh refs), a `git config` read of an `alias.`, `remote.`, `push.`, `url.`, `include` or `help.` key with another
option before the read option (use `--file=<file>` or `git remote get-url origin`), a quote that is never closed in
front of a `git` word, also in a heredoc body (close the quote or put
the text in a file), a command nested too deep for the hook to read, a push in a command that also has `cd` or a git
command other than `add`, `status`, `diff`, `log` or `show`, and a push in a command that also has any other
command except `gh pr create` and a pipe into `tail` or `head`, a `--output` option, a redirection other than `>`,
`1>`, `2>` or `&>` to `/dev/null` (with one space or none), `2>&1`, `1>&2` or `>&2`, a heredoc with an unquoted
delimiter, `<<-` or `<<<`, a `$`, backtick or backslash outside single quotes, a glob, `~`, `!`, a lone `&` or `(`
outside quotes, or a `{` or `}` word after a command's name (T052; run the other command in a separate call). The one
allowed `cat` heredoc can write what the Write tool denies: like any other Bash write, it can reach the worktree's
`.git` and a target outside the worktree (T059, A13; see the Bash write rule above). With git older than 2.44, a missing
object in a promisor (partial clone) repository can still be fetched from its remote while the hooks read the index
(K225).

The secret scan before a push (T077) is defence in depth too, not a boundary. It reads patches: a secret in a commit
message gets past it, and with Git LFS it sees only the pointer files. It honours what gitleaks honours: an inline
`gitleaks:allow` comment, a `.gitleaksignore` file and the project's `.gitleaks.toml`. gitleaks' built-in configuration
also skips files by path, such as `.svg`, `.png` and `.pdf` files, `package-lock.json` and `node_modules/`: a secret
there is not found, and nothing reports the skip. The scan runs before the command and starts at the local
`refs/remotes/origin/<default_branch>`, so a session that moves that ref, or a program that moves the branch after the
scan, sends commits the scan did not read; that is the same class as deleting `.delix/card`. gitleaks older than 8.19
has no `git` command, so every commit and every push that sends a commit is denied there. Without gitleaks both run
unscanned, and none of the checks on merges, submodules, grafts or replace refs runs either. A push that the push rule
above does not recognise, such as one in a script file, is not scanned either and leaves no note. The scan before a
commit follows the same gitleaks rules and is an early warning: it reads the index before the command runs, so it misses
what the same call stages, and a global option before the subcommand (`git -C <dir> commit`) skips it; the scan before
the push reads those commits.

`/delixcrew:status` and delix-board read only local files and local git: they run no `git fetch` and no `gh`
(unless delix-board's `githubChecks` option is on; it is off by default), so remote branch data is as of your last
fetch (the header shows its time). A card shows under Ready to merge only when
the STATE that `refs/remotes/origin/HEAD` points at (the remote's default branch, where the lead pushes its records)
holds the same card, PR and reviewed SHA; until then it waits as `review not on origin/<default>`. When `origin/HEAD`
is missing, as in a repository set up with `git init` and `git remote add` instead of `git clone`, nothing shows as
Ready to merge; `git remote set-head origin -a` sets it. With git older than 2.44 nothing does either: the STATE read
and, in each worktree, the `status`, `diff` and `log` calls use `--no-lazy-fetch` (so a partial clone fetches no missing
object for them, K284); that git rejects the flag, so those calls fail, their fields show `?` and those worktrees
get no Git actions command (K294). The merge command they print carries `--match-head-commit <sha>`, so a stale view
cannot merge a head nobody reviewed. No hook makes the lead ask before it runs `gh pr merge` or a Git actions command:
the T041 push rule denies `gh pr merge` only in an implementer worktree, and for the lead the question lives in the
review and status skill text only (K640). A push the lead runs from a Git actions pick gets no pre-push secret scan:
the push rule looks at the session's own checkout, not at the worktree named with `-C`.
The ref-write rule (T044, K296) is a check on the command's words too. It does not see a ref written by another command
(such as `git symbolic-ref`, `git fast-import`, `git fetch` with a refspec into `refs/remotes/`, or `git branch -f`),
a file written under the git directory, or a command that a script or another program runs. delix-board and the card
worktree's hooks read their trusted state from `refs/remotes/origin/HEAD` (T056), so by those routes or by `git pull`
with a refspec a card session can still make the board show a card as ready to merge, and switch its own hooks off by
making its card look finished there (K351). That equals deleting `.delix/card` (see the push rule above), only harder
to spot. A `refs/replace/` object and a tag or branch named like `refs/remotes/origin/HEAD` do not change what the
hooks read. The merge click (gate 2) stays yours.

## License

MIT, see [LICENSE](LICENSE). Source and issues: <https://github.com/tahircengiz/delixcrew>.
Not affiliated with or endorsed by Anthropic. Provided as is, without warranty (see [LICENSE](LICENSE)).
