# Changelog

Earlier versions: git history and the [v0.2.0 release](https://github.com/tahircengiz/delixcrew/releases/tag/v0.2.0).

## 0.13.2 — 2026-12-27

- **The Bash write rule reads the two forms that Known limits named, and one more** (🔐 T121, I035, K389, K390): in a card
  worktree it now sees a protected target after a redirect operator that a backslash newline splits (`>\` newline
  `|auth/x.py`), and in a `cp`, `mv` or `tee` command after a `$'…'` word that holds an escaped quote and then a `;`, `&`
  or `|` (`cp $'a\'b;c' auth/x.py`). It also reads a target written as `$'path'` or `$"path"` the way it reads `'path'`
  and `"path"`. Every command denied before is still denied. The rule still reads words, not the shell's grammar, so
  another form can hide a target.
- **Two skill references point to the right section** (T120, I041, I099): the review skill named a step of the verify
  skill that holds no recipe; it now names the **Remote isolated unit test** gate in §1. The intake skill cited old line
  numbers of the architect role; it now names job D, **Feature**. `tests/skill_refs_tests.sh` checks both.
- Evals: skipped, no case covers the Bash write rule or the two skill references; 2 in a row.

## 0.13.1 — 2026-12-27

- **Security: the security reviewer's Bash rule reads the whole command** (🔐 T118): the hook that keeps
  `delixcrew:security` read-only checked how a command line began and looked for known write commands. A line that began
  with an allowed command could still start another program or write a file, through a second command, a substitution or
  an option of an allowed tool. The role reads the change under review, so text in that change could have led it there.
  Now every command of the line has to be on the hook's list, with listed options and in a plain form; everything else is
  denied. Git, gitleaks, semgrep and trivy also do not start where git would take a folder without `.git` as a
  repository.
  Affected: every version up to 0.13.0; update to 0.13.1. A security advisory follows the release.
- **What you notice in a review:** `cd`, `awk`, `diff`, `python3 -c` and most `sed` scripts are now denied anywhere in
  the role's command line; before, they passed after an allowed first command. The role uses `git -C <dir>`, Read, Grep
  and Glob instead, and its prompt says so. A quoted `>` in a search pattern is no longer
  taken for a redirect. Your project files need no change. An agent of your own project that is named `security` gets the
  same rule, as before.
- **The Bash hook denies a call that it cannot read, in every session** (🔐 T118): input that is not JSON or is nested too
  deep passed without any rule. Now it is denied with a message, as the write hook does in a card's worktree since 0.12.0.
  No normal call is known to look like this.
- **A check that job E proposes has a narrower form** (T118): `templates/contrarian-brief.md` now says which characters a
  command may hold for the lead to run it without asking you. A read outside the repository, or of a file that may hold a
  secret, goes to you first. This is skill text, not a hook.
- Evals: skipped, no case covers the security role, its Bash rule or the job E brief; 1 in a row.

## 0.13.0 — 2026-12-27

- **The failing test is a commit of its own** (T115, #183): on a card with a failing test the implementer commits the
  test first, as `T<nnn>: test <what>`, and the implementation after it; the report has a `Red commit` line for the
  failing output. In the review the lead writes the commit list to `.delix/commits.txt` and `qa` reads it: a wrong order
  alone is P2. Only in doubt does the lead run the new tests without the change; if they all pass there, that is a
  finding that opens a fix round. No hook enforces the order. Docs, CI and release cards, refactors and tests for existing
  behaviour are exempt. A card that is open when you update gets at most a P2 for the missing commit.
- **One plain read of issues with `gh api` is no longer denied** (🔐 T116, #186): the Bash hook denied every `gh api`
  command that names `issues` and is aimed at delixcrew, reads too. Now one plain read passes: a single `gh api` command
  with a literal path under `repos/` or `search/` and read-only options, with at most `2>&1` or `2>/dev/null` and one pipe
  into `head` or `tail`. Every other shape is denied as before (a field, an input file, another method, a variable, a
  second command), and the message shows the form that passes. The rules for `gh issue`, `gh label` and other `gh api`
  writes did not change.
- **Adding `allowed_tools` for a running card fetches only the default branch** (#185): `/delixcrew:dispatch` told the
  card's session to run a plain `git fetch origin` before the rebase. That also refreshes `origin/<card branch>`, so the
  later `git push --force-with-lease` could overwrite a commit that someone else had pushed to that branch. Now the step
  names the default branch, as the upgrade note of 0.12.0 already does.
- Evals: ran 2026-12-27, 6 of 6 passed.

## 0.12.0 — 2026-12-26

- **Security: a gap in the implementer gates is closed** (🔐 T112): in a card's worktree
  the hooks saw only the Write, Edit, MultiEdit, NotebookEdit and Bash tools. A card session could therefore write a
  protected path, an existing test, the card or the main checkout, or push, through an MCP tool, through a command that a
  skill runs while it loads (`` !`…` `` in its `SKILL.md`), or from another worktree (`EnterWorktree`, or an `Agent`
  call that gives the subagent its own worktree). Now the hooks deny MCP tools there unless the new key `allowed_tools`
  names them, deny `EnterWorktree`, `Agent` with `isolation`, `Workflow` and `PowerShell`, deny the calls they check when
  a subagent makes them in another worktree, and check a skill's commands with the rules of the Bash hook. A call to one
  of these tools that the hook cannot read is denied as well. Affected: every version up to 0.11.1.
- **Upgrade: add `allowed_tools` before you dispatch the next card.** Without the key a card session can call no MCP tool,
  except three of Claude Desktop's own. If your cards use one, such as a browser for screenshots, add its full name (or a
  prefix that ends in `*`) to `docs/delix/delix.json` on your default branch and push it:
  `"allowed_tools": ["mcp__<server>__<tool>"]`. No hook checks what a listed tool does, so prefer tools that only read. A
  card that is already running gets the key in its worktree: commit the work in progress, then
  `git fetch origin <default branch>` and `git rebase origin/<default branch>`; a card branch that was already pushed
  then needs `git push --force-with-lease origin <card branch>`. A merge commit would be denied at the push. The change needs no new `trust.py allow`.
- **The check on a skill's commands needs Claude Code 2.1.332 or later.** Older versions ignore that hook entry; the other
  hooks work there as before (measured with 2.1.309 and 2.1.331).
- **Sessions without a card behave as before, with two exceptions.** Without `python3` the newly checked tools are blocked
  there too, as Write, Edit and Bash already were. And a command that a skill runs while it loads meets the Bash hook's
  rules for every session (feedback, triage and `trust.py`).

## 0.11.1 — 2026-12-26

- **Two gaps in the `verify-app` try are closed** (#166): the implementer is told to write the output of `date` from
  before the app starts and after it is shut down to `.delix/evidence/app.md`, not a guessed duration; and `qa` is told
  to read the file only at the path the lead gave, so a copy in another worktree no longer stands in for a missing one.
  Projects without a `verify-app` skill are not affected.

## 0.11.0 — 2026-12-25

- **Cards use your project's `verify-app` skill** (#163): when the project has `.claude/skills/verify-app/SKILL.md` and
  a card changes running behaviour, the implementer follows that skill for the card's new `App flow` line and writes
  `.delix/evidence/app.md`; `qa` reads it and reports a missing or incomplete try. What could not be tried is written as
  `not tried: <why>` and does not count as passed. Projects without the skill and cards that change only docs, tests or
  CI work as before; a card that changes the skill itself is tried too. No hook opens the app. `/delixcrew:verify` is a
  different check (tests, scans and reviewers on a branch). Commit the skill file: a card works in its own worktree, and
  a file that is not on the card's branch is not seen there, so the try is skipped without a message. **If your project
  already has a skill at that path:** a card that is open when you update is reviewed by this rule too, and a missing
  try opens a fix round.

## 0.10.0 — 2026-12-25

- **The implementer hooks stay on when git is slow** (🔐 #154): in a worktree with `.delix/card`, a git call that took
  longer than 5 s counted as "no card", so the write, Bash and Stop hooks were inactive for that call and named the
  wrong cause. Now the write and Bash hooks deny it and the Stop gate blocks without running the commands, at most three
  times in a turn; the message says that git did not answer in time. The git calls of the write hook share 7 s, below
  its own limit of 10 s, and the card lookup of the Bash hook 20 s. Sessions without a card are not affected.
- **The write rules read path patterns as written** (🔐 #148): a protected pattern with a bracket (`app/[id]/auth.ts`)
  now covers the folder of that name, as well as the character class it already meant, and a backwards range such as
  `[user-id]` no longer makes the hook fail on Python 3.9. A leading `./` or `/` in a pattern means the worktree's root.
  In a card's Files list a name without a folder (`package.json`) opens only the file at the root, no longer files of
  that name in other folders; a bracket there is only the character itself, and a path with parentheses
  (`app/(group)/a.ts`) can be listed. **Check your cards:** a file in a folder has to be listed with its folder.
- **The Stop gate's commands share one time budget** (🔐 #149): each command had 540 s of its own while Claude Code cuts
  the whole hook at 600 s, so a `test_command` and `extra_checks` that together took longer could end the hook before it
  gave an answer. Now all commands together have 540 s from the start of the hook. A command that is still running then
  is cut, the ones after it do not run, and all of them count as red in `.delix/test-result.txt` and
  `.delix/stop-gate.json`. If your commands need more than 540 s in total, shorten the list: the full suite belongs to
  the card's verification command.
- **Two crashes on odd input in triage and feedback** (#158): `triage.py record` ended with a traceback when the reason
  or a question held a lone surrogate; now it names the field and exits 2, as `feedback.py add` does, and a stored
  record with one is an invalid record. `feedback.py add` ended with a traceback when the matching draft's `count` was
  not a number (`null`); now it counts from 1 again.
- **New logo and plugin icon** (K800; #145): the word "delixCrew" with one arm of the x in green; the icon is the same
  x. The READMEs and the site show it in light and dark, and the plugin ships `.claude-plugin/icon.png` for the Claude
  plugin directory listing.
- **delix-board 0.2.2 logs each pane open and says when the pane is not drawn** (I072, T096; #125): every open
  writes one line to Claude Code's debug log: `delix-board: pane open isPlaced <true|false>` (with the host's
  reason when false) and the pane's shown, focused and placed state, or `delix-board: pane open rejected: <error>`.
  The first drawing after each open writes `delix-board: pane render surface <surface> placement <seat>`; a
  drawing that fails writes `delix-board: pane render failed: <error>` and the pane shows one line of text instead
  of the board. The variable parts are cut to 200 characters, with control and format characters turned into
  spaces. When the pane is open but not drawn on this surface, `/delix-board` answers with Claude Code's reason,
  `delix panosu açık ama bu yüzeyde çizilmedi: <reason>`, and when Claude Code refuses the open,
  `delix panosu açılamadı; nedeni debug log'da.` The lines are for diagnosis: where the VS Code extension places
  the pane is not documented and has not been checked, and the plugin README says how to read the lines.
- **delix-board 0.3.0 opens the pane on the view that fits the session's checkout** (Spec K, T104; #133): a card
  worktree (one with `.delix/card`) opens Kart on its own card, which now shows the card's GitHub CI line when
  `githubChecks` is on; the main checkout and the worktrees the board counts as a lead's open Pano; any other
  checkout (a side session) opens the new Özet tab: the lead and its branch, the counts of running, in review and
  fixing cards and of cards waiting at a gate, and this branch's last verify record. All five tabs stay open
  (key `5`, or `/delix-board ozet` or `özet`), and `/delix-board` without an argument returns to the checkout's
  default view; a refresh never changes the view you picked.
- **In a terminal or an IDE extension the lead starts Tier 1–2 cards itself** (Spec J, I073; #126, #128, #129): after
  your yes in chat for a wave, `/delixcrew:dispatch` starts each card in the background with the new
  `scripts/run_card.py`; before, it gave you a `claude -p` command to run. A worktree holds one card session: a second
  start while the first one runs is refused. The script prints the path of the session's log, which `tail -f` follows,
  and at the end one `result:` line with the cost, the turns and the duration. Fix rounds of `/delixcrew:review` start
  the same way. A card needs `tier` 1 or 2 as a number in `STATE.json`; Tier 3 cards still run in an interactive session
  that you open, and nothing changes in Claude Desktop. Known limits names what the launcher does not cover, among
  them that the budget does not limit the first turn.
- **Contrarian look: architect job E** (Spec L, T107, T108; #136, #137): the read-only `architect` gets a job E, a
  premortem. From a brief holding only the goal, the decision and its evidence (`templates/contrarian-brief.md`), never
  the lead's reasons from the chat, it assumes the decision was carried out and failed, and names at most three likely
  causes, each with one concrete fill. The lead calls it before gate 1 at size M and L, when a card exceeds the review
  round cap, on the closing draft before lessons are proposed, and when you ask for it in chat; the lead does the fills,
  with at most two rounds per point. The verdict (`PROCEED`, `FILL GAPS: <item numbers>` or `STOP`) is advice and stops
  no gate. Each round leaves one `Contrarian (job E):` line in its document, and close counts the calls and fills in
  `docs/delix/metrics.md`. A separate session opens only when you ask for one, in plan mode.
- **The requirements say which Claude Code version gives Opus 5.6 and Sonnet 5.6** (#142): the roles name model aliases,
  and the aliases give the 5.6 models from Claude Code 2.1.354. README, README.tr and the site say so. The role prompts
  are unchanged.
- **README and the site no longer give the implementer the model `sonnet`** (#143): delixcrew never set a model for the
  implementer session, so it runs on the session's default model. Only the text changed.
- **The plugin moved into its own folder, `plugins/delixcrew/`** (#144): an install now copies only the plugin (skills,
  agents, hooks, scripts, templates, evals, its README and license), not the repository's docs, tests and site.
  Commands, behaviour and the install commands are the same. `claude --plugin-dir` on a clone now takes
  `<clone>/plugins/delixcrew`. If you installed from a local folder, run `/reload-plugins` in every open session, or
  restart it, right after you pull this change: a session that still has the old hook paths blocks every Write, Edit and
  Bash call. No reinstall is needed.
- **Security fix in the Bash hook** (🔐 #150): the merge, feedback and triage rules also read a `gh` command whose
  options stand before its subcommand, in every place `gh` takes them. The class is input validation. What you notice:
  nothing new for read commands or for `gh pr create`; `tests/gh_option_tests.sh` lists the forms.
- **The secret scan of feedback drafts and triage comments no longer depends on the project you are in** (#152):
  `gitleaks` now runs in an empty temporary folder, without `GITLEAKS_*` variables, and ignores inline `gitleaks:allow`
  comments, so a project's `.gitleaks.toml` or `.gitleaksignore` cannot hide a finding in text that goes to a public
  issue. The scans before a commit and a push still follow the project's gitleaks files.
- **The board and the pane no longer guess on odd input** (code scan of 2026-12-24; #151); the pane part ships as
  delix-board 0.3.1:
  - A card's tier may be the text `"1"`, `"2"` or `"3"` in `STATE.json`. Without a readable tier there, the card file's
    table row is read; when that gives none either, the open card waits for the Tier 3 approval. Such a card used to
    count as Tier 2, so its approval was not listed. A merge still needs the security record unless `STATE.json` says
    tier 1.
  - `board.py` prints one `warning:` line and draws the rest when `STATE.json` or its `cards`, `waves` or
    `verifications` has the wrong shape, or a card file is not UTF-8; it used to end in a traceback.
  - The pane counts pytest's last line and `✔` / `✘` lines. When it recognises no count it says so instead of
    showing 0 GEÇTİ / 0 KALDI.
  - Two task notifications in one text each give their own task's status.
  - A card id is `T` and three or more digits in `board.py`, `lead.py`, `intake.py` and the pane, as in `run_card.py`;
    `T1000` was read as `T100` or refused.

## 0.9.1 — 2026-12-16

- **The Stop gate runs the tests again at every stop** (T095, K660): until now it ran them only at the first stop of a
  turn. When a Stop hook had already continued the turn, the next stop passed without a run, so a turn could end on red
  tests, or on code changed after the run. Now every stop runs them again. As before, a `BLOCKED` or `NEEDS_CONTEXT`
  report lets the session stop, and commands that are not approved never run. Apart from these a stop passes without a
  run only when the work tree is the one of the last green run, or after three red runs in the turn; at the third one
  the gate asks the implementer to write `BLOCKED` and name the failing command. A command that runs longer than 540 s
  counts as red. `.delix/stop-gate.json` keeps the count and that tree. The time your `test_command` takes is now spent
  at each stop that follows a change.
- **Security fixes in the Bash hook and the lead record** (🔐 T095): Low findings of the security reviews are fixed in
  `scripts/bash_gate.py`, `scripts/lead.py` and the next-card text of `/delixcrew:review` and `/delixcrew:dispatch`.
  Their classes are process integrity and input validation. What you notice: the scan before a commit is now
  `gitleaks git` with the options of the scan before a push, so it needs gitleaks 8.19 or newer too (an older one denies
  every commit), and a commit is denied while the index holds an unresolved merge conflict; a command that names more
  than 16 directories is denied; format, private use and unassigned characters are dropped from a lead title; and
  `escalated` at gate 2 opens no next card. A security advisory follows the release.
- **The push rule's messages say what is allowed** (K536, K652; T095): the message for a push that shares its line no
  longer lists `git commit`, which has had its own rule since 0.9.0, and the one for a replace ref says that every
  worktree shares it and that the user removes it.
- **`Mode: direct` checks that gitleaks read the files** (T095): `/delixcrew:start` also runs
  `git diff --staged --numstat`, and an `ERR` line or a `-` there counts as a failed scan.
- **README, README.tr and the site say when the secret scan runs** (T095): before the commits and pushes that the hook
  recognises, and only with gitleaks installed.

## 0.9.0 — 2026-12-13

- **The implementer hooks stay on below the worktree's root** (🔐 T093; #122): the write, Bash and Stop gates looked for
  `.delix/card` only in the shell's directory, so a `cd` into a subdirectory switched them off (until now a known
  limit). They now look from that directory upward and work on the card worktree's root: a relative path counts from the
  shell's directory, the secret scan before a commit reads the whole index, and the Stop gate runs the commands at the
  root. A submodule, a repository or a worktree inside the card worktree is under the same gates, and a push from there
  is denied. Below the root a shell write is matched from both directories: in `web/` a redirect into `scripts/x.py` is
  denied when `scripts/**` is protected. At the root, and outside a card worktree, nothing changes.
- **A push from a card worktree is scanned for secrets** (🔐 K530, K539, K541, K542; #106): the scan before a commit
  reads the index before the command runs, so content that the same call staged (`git add` and `git commit` together,
  `git commit -a` or a path) was committed unscanned and could reach the remote. Now `gitleaks git` reads the patch of
  every commit from `origin/<default_branch>` to HEAD before the push runs, however the commit was made. The push is
  denied on a finding, when the scan fails, when that ref is missing, and when those commits hold a merge, a root
  commit or a submodule change, or the repository holds an `info/grafts` file or a replace ref, because the scan does
  not read that history. `git commit` needs a call of its own: a command that commits and pushes is denied. The scan
  needs gitleaks 8.19 or newer; without gitleaks the push runs and `.delix/warnings.log` gets a note. Known limits says
  what the scan does not see. A security advisory follows the release.
- **One registered lead session per project, in Claude Desktop** (K571, K586–K589; #112, #114, #115, #116): the new
  `scripts/lead.py` keeps `lead` in the main checkout's `docs/delix/STATE.json`. `/delixcrew:dispatch`,
  `/delixcrew:review` and `/delixcrew:close` check it first; the first of them registers and pins its session, and in
  another session they stop and name the registered lead. The new `/delixcrew:lead` shows it, `takeover` moves it when
  no card session is open, `--force` only after you name the open cards and say yes. A card session starts its last
  message with `DELIX T<nnn> <STATUS> PR #<n>`, and after your merge at gate 2 the lead archives that session. The board
  shows the registered lead. In a terminal the flow is as before. This is skill text and a script, not a hook.
- **The spec review asks before it adds anything** (K595, K596; #111, #115): the architect and security mark each
  finding on a spec `fix` (no new behaviour) or `add` (a new feature, command, constraint or security measure).
  `/delixcrew:spec` shows all `add`s at once, each with what changes, an example, what happens without it and the
  lead's pick; you answer `yes`, `no` or `later`, and no `add` enters the spec before that. The lead applies the P0
  and P1 `fix` findings itself and counts them in its report. At most one re-review runs, and only when you ask.
- **`/delixcrew:start` restates the request and gains a direct mode and a single-session brief** (#120, #121): start
  restates a plain request with 1–3 checkable criteria in the message that proposes size and tier, and writes no file
  (`docs/delix/` included) before you accept. `Mode: direct` (size S, Tier 1, not an intake item, the exact lines fit
  in one message, no card in work): the lead shows the edits, the test command and the branch; after your yes it makes
  the edits, runs the tests and gitleaks and, when both pass, commits on that branch and switches back; otherwise
  (gitleaks missing included) it stops and leaves the edits uncommitted. No card or STATE record; it pushes only when
  asked. No hook enforces this mode. For
  `Mode: single session + /delixcrew:verify` it writes a brief from the new `templates/single-session.md` to
  `docs/delix/verifications/<date>-<name>.request.md`: the first message of the new session, and the `--request` of
  the verify run. The brief asks for a new branch, a test run before the first edit, a red test per criterion, the
  root cause before a bug fix, and a fresh full run with the red and green lines. `/delixcrew:verify` shows the
  criteria it checked, word for word. In a project without `delix.json`, start also checks the paths against the
  plugin's default protected list when it proposes the tier.
- **Gate 2 merge and the board's Git actions run after a question** (K640, K641; #118): at gate 2 (`/delixcrew:review`,
  and `/delixcrew:verify` with `ACCEPT`) the lead asks one `AskUserQuestion` question and runs
  `gh pr merge <n> --squash --match-head-commit <sha>` only when you pick it. `/delixcrew:status`, and the cleanup step
  of `/delixcrew:close`, ask which Git actions to run and run only the picked ones; a Tier 3 card's merge still goes
  through gate 2. `/delixcrew:dispatch` asks before it sets origin/HEAD. You can now approve these from a phone, where
  you cannot run a command; a headless (`-p`) run still prints the commands. Three steps stay in your own terminal,
  and the skills say why: sending feedback and applying a triage decision (they publish text that starts from issue
  text or the conversation) and the Stop gate approval (it lets the Stop gate run the repository's commands). A push
  the lead runs from a Git actions pick gets no pre-push secret scan (Known limits).
- **README, README.tr and the site explain the finished-marker deny and the dispatch check** (K458, K459; #108): the
  hook section of both READMEs quotes the two `Cause:` sentences that the write gate adds when a finished card's
  `.delix/card` blocks the next card, and says what each means, what the lead does and that no sentence follows when
  neither applies. The `/delixcrew:dispatch` Flow row and the usage page's dispatch step say that every card record
  gets `file` and that before the first session the lead checks origin/HEAD with `default_branch` from the main
  checkout's `docs/delix/delix.json`, never from a card worktree's copy; the READMEs also say what to do when that
  file has no `default_branch`. The usage page's Troubleshooting has an item for an implementer blocked by that deny.
- **delix-board 0.2.0 shows each card worktree's local Stop gate** (K490, K495, K505, K506, K518; #103): the board
  reads the delixcrew Stop gate's `.delix/test-result.txt` and the command list in the worktree's
  `docs/delix/delix.json`, and runs nothing. Bekleme lists each gate under Yerel kapılar (local gates) as running,
  passed, failed, stalled or not run (its commands are not approved). The band shows a running gate after the
  session's own run and before pending gates, as `T074 · yerel kapı 3:12`, and in a card worktree's own session
  only that card; a toast says when a gate seen running ends. A gate result dated more than 60 seconds in the
  future is not a running gate (K520; #109). A worktree whose gate command holds a line break gets no local gate
  line. The line is informational: the Stop gate still decides whether the card can close.
- **delix-board 0.2.0 shows the running Bash runs of the project's other sessions** (K521–K526, K529; #107): in a
  delix project each session writes its running Bash runs, not subagents, to one key of the plugin's store (a JSON
  file under your Claude Code configuration directory, mode 0600), `runs-1:<session id>`: the absolute path of the
  project's git directory (or, when git gives none, of the session's checkout), the card id or folder name, and
  per run the label, the start time, the pass and fail counts and the expected duration. A pattern of your own is
  written as `özel desen`; no command text, output or other file path is written. The project's other sessions
  (the main checkout and its worktrees) list these runs in Bekleme under Diğer oturumlar, and the band of a session
  that is not a card worktree's shows the newest after a running local gate, as `T076 · run_all.sh 0:42`. An entry
  older than 60 seconds is not shown, another session's run brings no toast and no history, and the line is
  informational. When the store cannot be read, no run history is written.
- **delix-board 0.2.0 can show GitHub CI for the open cards' pull requests** (🔐 K498, K503, K507, K508; #109): the
  new `githubChecks` option is off by default and read once when a session starts; only `true` turns it on, and a
  change applies after a restart. Off, the board runs no `gh` and does not read the repository id. On, it reads
  `remote.origin.url` from the shared git config file without includes and accepts only a github.com remote.
  Every 60 seconds it runs the read-only `gh pr checks <n> -R github.com/<owner>/<name> --json name,bucket,workflow`
  without a shell, from `/`, for at most 10 pull requests of open cards, with your own `gh` login, and reads no token.
  The band shows a failed check before a running one (`T075 · CI kaldı: test`, `T075 · CI 2/3 · 1 sürüyor`), Bekleme
  lists every result under GitHub CI, and a toast says once when a pull request's checks stop being pending. Check
  names are cut to 40 characters with control and format characters turned into spaces; the results are written
  to no file, store or log. README, README.tr and both usage pages say that delix-board runs `gh` only with the
  option on. The line is informational: merge decisions stay on GitHub.
- **delix-board 0.2.1 keeps the CI result toast after a failed check round** (I053, I055, I056; #117): when a
  pull request's checks were pending and a later `gh` round failed (`CI ?`), the next result that is not pending now
  gives the one toast; before, it gave none. A result read again after a failed round, with no pending between,
  still gives no toast, and `CI ?` still shows after a failed round. The plugin README and the pane spec now say
  that a desktop session nobody has opened yet has not started the board, so it shares no runs and shows no local
  gate or CI line until it is opened. They also give the git calls with `githubChecks` on (at most 5 + 3N a look),
  the full hook and atom lists, that a card worktree's session writes only its own card's gate duration, and that
  the gate bar also needs the current run's start.

## 0.8.0 — 2026-11-24

- **The intake record and its read-only checker** (K402, K414–K417, K420, K421, K425–K427, K433; #95):
  `scripts/intake.py check | list [--pending] | show I<nnn> [--require accepted]` reads `docs/delix/intake.json`
  (a missing file is an empty record) and writes no file. `check` exits 2 on a shape error (including a `title` or
  `reason` that fails the public text filter) and 8 on a rule: a `basis: table` decision that differs from the
  code table; an `accept`, a `wontfix`, a decision on a `gate_open` item or a maintainer decision without consent;
  a consent whose decision, table result or event count (`len(refs)`) no longer matches; a `gate_open` item with
  neither `work` nor `covered_by`. `show --require accepted` exits 8 unless the item is accepted, follows the
  rules and has no `work`. With a feedback queue on the machine the filter also uses its terms, and it fails
  closed (exit 2) when the queue cannot be read. `templates/intake.json` is the empty record;
  `tests/intake_tests.sh` runs the cases and, when the repository has a record, requires exit 0 from its `check`.
- **`/delixcrew:intake` and four entry points** (K401, K405–K409, K415, K418, K419, K425; #94): where
  `docs/delix/intake.json` exists, the new skill `/delixcrew:intake [add|decide|list]` keeps the record.
  `add` writes an item with its evidence, and a new event of the same problem becomes a new ref on that item.
  `decide` shows each pending item with the table's decision and asks for `<decision> I<nnn>` in chat;
  an `accept`, a `wontfix`, a decision on a `gate_open` item and a decision other than the table's are written
  only with that consent, while a `duplicate`, `defer` or `needs-info` that the table gives needs none.
  `/delixcrew:start I<nnn>` takes only an accepted item with no `work`, shows it as `UNTRUSTED` and writes
  nothing before the user's yes in chat. Review findings a card did not fix and close drift findings become work
  only as intake items, and so does a feedback draft in the delixcrew repository; a security finding stays in an
  out-of-repo note until it is fixed. Projects without the file work as before.
- **README, README.tr and the site name the intake step** (K408, K415; #96): the Flow and Files sections of both
  READMEs and the usage page's first job, commands and project files name `/delixcrew:intake`,
  `/delixcrew:start I<nnn>` and `docs/delix/intake.json`, which exists only where the user asked for it. The
  Feedback flow now says which finding raises a draft's count: the same kind, component and title (letter case,
  punctuation and digits aside); a different wording opens a new draft, and only in the delixcrew repository are
  the drafts of one problem joined in one intake item. The index lists the record among what the lead writes.
- **The Bash hook sees the protected-path writes its check missed** (🔐 K374, K376, K380, K382, K384; #98): in a card
  worktree the Bash write rule (`scripts/bash_gate.py`) now reads the target of the redirect operator spellings (such
  as `>`, `>>`, `>|`, `N>`, `&>`, `&>>`, `>&word`, `<>` and zsh `>!`, `>>!` or `>&|`), with or without a blank and
  with a backslash newline after the operator, and every word after `cp`, `mv` or `tee` in any letter case, up to a
  `;`, `&` or `|` outside quotes, one-level substitutions and redirect operators. It used to need a blank after the
  operator and read one word after `cp`, `mv` or `tee`, so with `auth/**` protected a write such as
  `echo x >auth/x.py`, `tee -a auth/x.py` or `cp a auth/x.py -f` reached a protected path without a denial. Every
  word the old check read is still read, the command is scanned in linear time, each distinct word is matched once,
  and a protected path used as a `cp` source is denied too (fail closed). The rule still reads words, not the shell's
  grammar, so some quoting, substitution and line-continuation forms get past it, as do other write commands,
  variables, globs, split quotes and targets outside the worktree; Known limits has the details (K384, K387, K389,
  K390). `tests/redirect_gate_tests.sh` holds the cases and 14 growth checks; a security advisory follows the
  release.
- **A finished card's marker that blocks the next card now names the cause** (🔐 K453, K455, K456; #97): when the
  write gate denies a new `.delix/card` because the old marker still stands, the message adds one `Cause:`
  sentence if the old card is in fact finished but its record in the STATE on origin/HEAD has no string `file`
  field, or if it is finished on `origin/<default_branch>`, the `default_branch` in the worktree's `delix.json`,
  while `refs/remotes/origin/HEAD` points elsewhere. What counts as finished does not change.
  `/delixcrew:dispatch` now writes `file` in every card record and, before the first session, checks that
  origin/HEAD points at `origin/<default_branch>`; `/delixcrew:implement` quotes the deny message above `BLOCKED`.
- **The docs say where the hooks run from and what a Bash write can reach** (K364, K371; #93): README, README.tr and
  the site say that with a GitHub install a change without a version bump does not reach the installed copy, while
  the hooks of a local-folder install ran from the folder itself in a measurement with Claude Code 2.1.328, so a
  change or a `git pull` there reaches them at once. The one allowed `cat` heredoc can write the worktree's `.git`
  and a target outside the worktree, and a Bash write outside the worktree, such as into the main checkout, is not
  in the diff that qa reviews. `/delixcrew:implement` says that Write and Edit never write the worktree's `.git` and
  gives the `info/exclude` command of the deny message as the one Bash write there.

## 0.7.4 — 2026-11-20

- **The write gate denies writes to the card worktree's `.git`** (🔐 K358, K359, K360; #91): in a card worktree
  Write, Edit, MultiEdit and NotebookEdit can no longer write the worktree's own `.git` (the gitfile of a linked
  worktree or the directory of a main checkout) or anything under it, in any letter case and through a symlink, even
  when the card lists the path and carries the approval line. Junk written there used to stop git, so the hooks no
  longer found the card and switched off, which opened `docs/delix/**`, protected paths and a push to the default
  branch. The deny message gives the Bash command that adds `.delix/` to `info/exclude`. Bash can still change
  `.git`; that is a known limit (K361).
- **Two limits of the Bash write rule are documented** (K358, K361; #90): the rule matches a redirect, `cp`, `mv` or
  `tee` target relative to cwd, so a folder pattern such as `scripts/**` does not match a target in another
  checkout or in the main checkout that holds the card worktree, and that write can reach the plugin's own hook code:
  the installed copy at once, or the checkout the plugin runs from. The `--permission-mode auto` session that dispatch
  opens shows no Bash prompt for it. A Bash change to the worktree's `.git` switches the hooks off, like deleting
  `.delix/card`. README, README.tr and the site say so, and their write-gate text names `.git`.

## 0.7.3 — 2026-11-20

- **A finished card's `.delix/card` no longer switches the hooks on** (🔐 K344, K345, K348, K352, K353; #88):
  when the STATE at `refs/remotes/origin/HEAD`, or an archive STATE it lists, holds the card that `.delix/card`
  names (same id and `file`) as `accepted` or with a `merged` record, the write, Bash and Stop hooks stay inactive
  and say so in one stderr line. Any read error keeps them active. While the card is not finished, the write hook
  denies a Write that changes `.delix/card` and every other tool on it. A `refs/replace/` object or a tag or branch
  named like `refs/remotes/origin/HEAD` does not change the read; commands that move `origin/HEAD` are a known
  limit (K351).
- **A `delix.json` the hooks cannot read blocks the card worktree** (🔐 K346; #88): when
  `docs/delix/delix.json` is missing, not valid JSON, not a JSON object, or has a `protected_paths` or `test_paths`
  that is not a list of strings, the write and Bash hooks deny in a card worktree with one message instead of
  reading no protected path or failing. The write hook still allows `.delix/` (the report). The Stop gate is
  unchanged.
- **Protected and test paths match through a symlink and in any letter case** (🔐 K355, K356, K357; #88):
  both hooks match a path and its real path inside the worktree, after folding letter case and Unicode
  normalization, so `lnk/x.py` with `lnk -> scripts`, or `Scripts/x.py`, no longer passes a `scripts/x.py` rule.
  The card's Files list allows a write only when the given path and its real path are both listed.
- **The implementer leaves `STATE.json` and `docs/delix` to the lead** (K347, K348; #87):
  it puts the PR number in the report's PR line and the lead records `in_review` and `pr`. A session that finds
  another card's `.delix/card` moves the old files to `.delix/previous/<id>/`, or writes nothing and ends with
  `BLOCKED` while that card is not finished. The architect and dispatch keep `docs/delix/**` out of a card's Files
  list.

## 0.7.2 — 2026-11-19

- **A push command may redirect to `/dev/null` with a space** (🔐 K336, K338; #85): in an implementer worktree
  `1> /dev/null` and `&> /dev/null` now pass like `1>/dev/null` and `&>/dev/null`. The redirections a push command may
  hold are `>`, `1>`, `2>` or `&>` to `/dev/null`, with one space or none, and the descriptor copies `2>&1`, `1>&2` and
  `>&2`; the README's Hooks sentence and Known limits now say so.

## 0.7.1 — 2026-11-18

- **The lead's Desktop title says Lead** (#80): when `/delixcrew:dispatch` opens card sessions in Claude Desktop, the
  lead renames itself `<project> | Lead • <topic>` and titles each card session `<project> | T<nnn> <topic>`, so the
  sidebar tells them apart. `<project>` comes from the lead's own title; a lead started by another session keeps its
  title.
- **A push shares its command only with its git peers** (🔐 K331–K334; #83): in an implementer worktree a command that
  pushes may hold, besides the push, only `git add`, `commit`, `status`, `diff`, `log` or `show` (with no `--output`),
  `gh pr create`, a pipe into `tail` or `head`, a redirection to `/dev/null` or a descriptor (`2>&1`) and a heredoc
  with a quoted delimiter, and no word a shell expands. Anything else denies with a message that says to run the other
  command in a separate call. The README's Known limits list the forms it denies.
- **The board keeps an escalated card's worktree and reads the dated Approved line** (K293, K297, K310; #82): a card
  whose status is `escalated` gets no `git worktree remove` after a week idle, so it stays under Waiting on you. An open
  tier 3 card shows `tier 3 approval` until its header holds the `**🔐 Approved:** <YYYY-MM-DD> <who>` line, the form
  write_gate reads. `/delixcrew:status` tells whether a worktree has a `.delix/card` by the pane's rule, and the
  delix-board pane (0.1.7) draws control, line and paragraph separator characters in its data text as spaces.

## 0.7.0 — 2026-11-17

- **The board shows agents, the review ledger and what waits on you** (Spec C; #59, #60, #62, #71): below the card
  table, `/delixcrew:status` and the delix-board pane (0.1.6) show Leads, Agents, Waiting on you, Ready to merge and
  Git actions. The lead skills append every implementer, qa and security run to `STATE.json.cards.<T>.agents` (who
  sent it, round, reviewed SHA, verdict). Each push, merge or cleanup command comes in its own one-line `bash` block
  for Desktop's Run button; you run it, the board does not.
- **Ready to merge comes only from the pushed STATE** (K262; #63, #64, #65, #66, #67, #68): a card shows under Ready to
  merge only when the `STATE.json` that `refs/remotes/origin/HEAD` points at holds the same card, PR and reviewed SHA,
  and the merge command carries `--match-head-commit <sha>`. The lead pushes its records before gate 2 and writes
  `merged` only when the PR is `MERGED`. When `origin/HEAD` is missing, nothing shows as ready;
  `git remote set-head origin -a` sets it.
- **The board's git calls are hardened** (K263, K277; #64, #65, #66, #67): no optional locks, `core.fsmonitor=false`,
  `--no-show-signature` on the log call, and `--no-lazy-fetch --no-replace-objects` on the trusted STATE read. The board
  reads a file only when it is a regular file of at most 1 MiB with no link in its path.
- **The card's verification output has its own file** (F010; #70): the implementer writes the Verification command
  output to `.delix/evidence/verification.txt`, because the Stop gate rewrites `.delix/test-result.txt`.
- **An implementer pushes only its card branch** (🔐 K279–K283; #69): in an implementer worktree the Bash hook allows
  a push only from the card's own branch, which is not the default branch, and denies `gh pr merge`: gate 2 is yours.
  It also denies a git global option outside git's own list, and a command name git does not list while
  `help.autocorrect` is on. The README's Known limits name what the hook cannot see.
- **The board names who opened each card and its last review round** (K290, K291, K293, K294; #73): Agents, Waiting on
  you and Ready to merge carry who opened each card and its last review round on both surfaces; the pane shows them in a
  dimmed second line, and Leads shows when each lead's STATE last changed. The `status`, `diff` and `log` calls carry
  `--no-lazy-fetch` like the STATE read, so a partial clone fetches no missing object; git older than 2.44 rejects the
  flag, so those fields show `?` and nothing shows as ready to merge. Both surfaces read `default_branch` and
  `.delix/card` by one rule.
- **An implementer session is denied `git update-ref` and `git remote` writes** (🔐 K296, K312, K313; #74): in an
  implementer worktree the Bash hook denies `git update-ref` and every `git remote` form except plain `git remote`, `-v`
  / `--verbose`, `show` and `get-url`, also through an alias or the dashed name. A `docs/delix/delix.json` that is not a
  JSON object, or a byte that is not UTF-8 in a git setting the rule reads, denies with a message instead of failing.
- **An unreviewed merged head escalates** (K297; #72): after your merge the lead writes `accepted` only when the merged
  head is the commit the last qa round reviewed; otherwise it still records `merged`, sets `escalated` and tells you "an
  unreviewed head was merged".
- **The Bash hook reads a command the way bash builds its argv** (🔐 K300–K305; #75): the push, ref and remote rules read
  a command both by the loose word scan and as bash's argv, so a quoted blank, an option value with a comma or a
  bracket, a backslash-newline, a redirection and the text of an `sh -c` string no longer hide the subcommand. An alias
  that starts with a global option is followed to its command, and a quote never closed in front of a `git` word denies
  with a message.
- **The Bash hook reads a command in one pass the way bash does** (🔐 K306–K310; #76): the bash view follows command
  substitutions in double quotes, in heredoc bodies and glued to a word, takes a `#` as a comment only at the start of a
  word, ends a heredoc body at its delimiter, reads brace groups as bash does, and reads `$'…'` to its end without
  decoding escapes such as `\x67` (K312); an alias value is split the way git splits it. A command nested too deep for
  the hook to read denies with a message. Variables, `eval`, globs, ANSI-C escapes, command output that spells a word
  and brace expansion stay out of its reach (Known limits).
- **A `git config` read counts only where git reads one** (🔐 K317, K320; #78, #79): in an implementer worktree a
  `git config` call that names an `alias.`, `remote.`, `push.`, `url.`, `include` or `help.` key is denied unless git
  reads it as a read (`get` or `list` as its first argument, or a read option such as `--get` before the key), also
  through the dashed name; a word after the key and a comment do not count. A command that holds a `#`, a `(` or a
  backtick is read by the bash view as well.

## 0.6.3 — 2026-11-04

- **Security fix in the Bash hook** (`scripts/bash_gate.py`, #36): a capture call whose path started with `-`
  (`python3 -ic<dir>/feedback.py add <<'EOF'`, and the same `triage.py record` shape) passed the capture exemption, and
  Python ran the heredoc body as code under `-i -c`; such a body could start `send` or `apply` on a pseudo-terminal
  without the user typing the confirmation. The four capture path patterns now reject a path that starts with `-`, and
  the unquoted ones also reject `^` (with zsh `extendedglob`, `^x/…` can expand to `-ic/…`). Update the plugin.
- **One capture call exempts both rule sets** (#36): the body of exactly one `feedback.py add` heredoc is no longer
  checked against the triage rules, and the body of exactly one `triage.py record` heredoc no longer against the
  feedback rules. Every other shape (a `cd …&&` or `; echo` wrapper, a `${…}` path, an early delimiter) is still checked
  as full text.
- **The confirmation prompt says what to type** (#34): `triage.py apply` asks
  `Type APPLY <h> to apply it (the word APPLY, a space, then the hash): ` and `feedback.py send` the same with `SEND`;
  a mismatch repeats the full expected text. The exact comparison, the TTY check and exit 6 are unchanged.
- **Exit 8 names a recorded but unapplied accept** (#35): when `triage.py show <n> --require accepted` refuses and a
  valid local `accept` record for the live issue text exists, stderr says the issue is recorded locally but not
  applied and gives the `preview` command to run from your own terminal. A local record never counts as acceptance;
  `/delixcrew:start` shows the line as it is.
- **Stop gate commands need your approval** (#17): the Stop gate runs `test_command` and `extra_checks` from
  `docs/delix/delix.json` only when you approved that exact list for the repository (its `git_common_dir`, identified
  on the file system and never through a symlink, and a SHA-256 of the list) with `trust.py allow` from your own
  terminal, typing `TRUST <hash>`. Worktrees of an approved checkout inherit the approval; a changed list needs a new
  one. Without approval it runs nothing, writes `[not run: commands not approved, hash <h12>]` to
  `.delix/test-result.txt`, prints the command and stops the turn once; the implementer writes `BLOCKED`. Approvals
  live in `~/.claude/delixcrew/trust.json` (directory `0700`, file `0600`); to withdraw one, delete its object from
  `entries`. Migration: after updating, run `python3 <plugin dir>/scripts/trust.py allow` once in each repository's
  main checkout.
- **One `cat` heredoc is checked on its first line only** (K202, K204): exactly one `cat > <path> <<'EOF'` call (`>>`
  too, a quoted delimiter, nothing after the closing line, a path outside `~/.claude/delixcrew/`) gets the same
  first-line check as one `feedback.py add` or `triage.py record` heredoc, and one capture call now also skips the
  `gh` rules for its body. The trust record rule and the protected-path redirect check still see the full text.
- **Repository settings writes get their own message** (REQ-6): a `gh api` write aimed at this repository that names
  none of `issues`, `labels` or `graphql` is denied with
  `delixcrew: writes to the delixcrew GitHub repository (settings, rulesets, security) run only from the user's own terminal`.

## 0.6.2 — 2026-11-04

- **Feedback redaction is stricter** (`SANITIZER_VERSION` 3; take a new `preview` before `send`): a URL keeps only an
  allowlisted host with a plain path, otherwise the part after its scheme becomes `<redacted:url>` (on `github.com` only
  `tahircengiz/delixcrew` and `anthropics/…`; a user part never stays); `*.test`, `*.invalid` and `*.localhost` are no
  longer allowed; absolute paths after `>`, `|`, `-` or `\/` and Windows UNC paths are redacted, as are Unicode host
  names; triage comments use the same redaction. `feedback.py list` and `add` print control characters from the queue as
  visible escapes, and the hook that guards the feedback and triage directories ignores letter case and Unicode
  normalization. A dotted `host/…` right after `:` or `\` is checked as a URL; a path or port right after a redacted
  host, IP, e-mail or MAC address is redacted with it (`see 10.1.2.3/api/x` → `see <redacted:ip><redacted:path>`); a
  `github.com/…` path in plain text keeps the owner rule (`vendor/github.com/acme/x` →
  `vendor/github.com<redacted:path>`); an IP with a leading zero or a `_` next to it is redacted. A draft with a
  character that is not a letter, number, punctuation mark, symbol, space, newline or tab (U+2028, a variation selector,
  a Hangul filler, a lone surrogate) is `BLOCKED` with `invisible character`; `add` refuses a lone surrogate, and a
  queue record whose `id` is not `F` and digits is never updated as a duplicate.

## 0.6.1 — 2026-11-03

- **The main session's role is now called the lead** (Turkish: *ekip lideri*); it was the *orchestrator*. Only the
  name changes: skills, agent descriptions, templates, hook deny messages (`write_gate.py`), README, the site and the
  delix-board comments use the new name. Nothing in behaviour, commands or file formats changes. New `env_owner` locks
  say `"who": "lead"`; an existing `"orchestrator"` value still shows as is.

## 0.6.0 — 2026-11-03

Issue triage: incoming delixcrew issues are checked before they become work, and the decision comment is published
only by you, from your own terminal.

- **Triage script** (`scripts/triage.py`, stdlib only): `show <n>` reads an issue cleaned (Cc except newline and tab,
  Cf, Co and HTML comments removed and counted; other invisible characters stay) with fixed fields and an `issue-sha`
  of the title and body; `index` lists up to 300 issues with their state, decision label and source (`maintainer` or
  `external`); `record <n>` stores a decision (JSON on stdin) only if the issue is unchanged since `show`;
  `preview <n>` builds the exact comment and label
  actions with a `VERDICT:` and a `HASH:` line; `apply <n> --confirm <hash>` runs only on a TTY, prints everything again
  and waits for `APPLY <hash>`. Records live in `~/.claude/delixcrew/triage/` (`DELIXCREW_TRIAGE_DIR`). A comment is
  `BLOCKED` on a mention, HTML, a character reference, invisible characters, a `gitleaks` finding or a 32+ character
  opaque string. See README → Triage.
- **Five labels**: `accepted`, `needs-info`, `duplicate`, `wontfix`, `deferred`; a missing one is created on the first
  `apply`. Only `duplicate` and `wontfix` close the issue (as not planned); `accepted` stays open until the PR that
  finishes the work closes it.
- **`/delixcrew:triage [#n]`**: without an argument it walks the pending issues one at a time; the read-only architect
  runs a checklist (job D: bug against the reported version's tree, feature against the delix principles, duplicates,
  source) and proposes a decision. A decision is recorded only after you name it with the issue number in chat
  (`accept #12`); Claude then shows the preview verbatim and gives you the one-line `apply` command.
- **Hook rules** (every session): `bash_gate.py` denies `triage.py apply`, `triage.py` under `script` / `expect` /
  `unbuffer` / `pty.spawn`, and `gh issue close|reopen|…`, `gh label` and writing `gh api` calls aimed at delixcrew;
  `write_gate.py` denies Write/Edit into the triage record directory. Known paths only, as in 0.5.0.
- **`/delixcrew:start #<n>`** takes only an issue triaged as `accepted` whose title and body are unchanged since
  acceptance (`triage.py show <n> --require accepted`, exit 8 when the acceptance check fails, 7 when `gh` fails).
  This also fixes the 0.5.0 issue intake (§1a), which asked `gh issue view` for a field it does not return and failed.
- **CI** runs `tests/triage_tests.sh`.

## 0.5.0 — 2026-11-03

Self-feeding feedback: problems with delixcrew itself become sanitized GitHub issues, sent from your own terminal after you review them.

- **Feedback queue** (`scripts/feedback.py`, stdlib only): off by default (`feedback.py enable [--terms a,b]`,
  `disable`, `status`); drafts in `~/.claude/delixcrew/feedback/` (`DELIXCREW_FEEDBACK_DIR`), never in the project repo;
  repeats are folded by fingerprint. `preview` redacts hosts outside an allowlist, IP addresses (except loopback and documentation ranges), MAC and e-mail addresses,
  paths, user and machine names, project names and your extra terms, and blocks (fail-closed) on a `gitleaks` finding or
  missing `gitleaks`, invisible Unicode controls, 32+ character opaque strings, more than 15 code lines or a body over
  8 KB. `send` runs only on a TTY, prints the full text and waits for `SEND <hash>`; the target repo is fixed and an
  existing issue with the same fingerprint is reused. Sending needs `gitleaks` and a signed-in `gh`. See README →
  Feedback.
- **`/delixcrew:feedback [note | review]`**: `note` turns a finding from the conversation into a draft; `review` shows
  each draft exactly as it would be published and, only after `yes F<nnn>` in chat, gives the one-line `send` command for
  your own terminal. `/delixcrew:close` and `/delixcrew:review` add a draft only after a false-positive hook rejection, an
  unworkable skill step or a manual workaround of a plugin limit.
- **Hook rules** (every session): `bash_gate.py` denies `feedback.py send`, `feedback.py` under `script` / `expect` /
  `unbuffer` / `pty.spawn`, and `gh issue create|comment|edit` / `gh api … issues` aimed at delixcrew; `write_gate.py`
  denies Write/Edit into the queue directory. These close the known paths only, not every path; README suggests a
  `permissions.deny` rule for `gh issue create` and `gh api`, and the plugin does not change your settings.
- **Issue forms** (`.github/ISSUE_TEMPLATE/`): a hand-opened bug or feature issue asks the same headings as a sent draft.
- **`/delixcrew:start #<n>`** (in the delixcrew repo): takes a GitHub issue as the request; the issue text is treated as
  untrusted (HTML comments and invisible characters removed and reported, quoted only), and nothing is written before
  you approve the rewritten request.
- **Design-system step in `/delixcrew:spec`** (UI work only): the spec links `DESIGN.md` (or the repo's token file) and
  produces `DESIGN.md` when neither exists; the `spec-M` / `spec-L` templates say the same.
- **Security fix (T007, #16, issue #8):** the hooks trust only a local, git-untracked `.delix/card` at the root of a git
  work tree, not reached through a symlink. Before, a card that came with a cloned repo or an archive could turn on the Stop gate and run
  that repo's test command. The remaining case, an archive that brings its own `.git`, is tracked in issue #17.
- README → Feedback → Data & privacy: what is sent, what is not, where it goes (a public issue under your own GitHub
  account), the local queue and how to delete it, and how to ask for a sent issue to be removed.
- **Feedback hardening (T008, sanitizer v2):** `add` rejects a non-string `kind` without a traceback; single-segment
  paths (`/srv`) and `name:/path` (`nas:/volume1/x`) are redacted, except `/delixcrew:<skill>` and Claude Code's
  built-in commands; `send` runs only for a draft (`sent`, `duplicate`, `dropped` exit 2, nothing sent). Hashes from an
  earlier preview are no longer valid; run `preview` again.

## 0.4.0 — 2026-11-03

- **Plugin renamed `delix` → `delixcrew`**, the same name as the repo and the marketplace. Commands are now
  `/delixcrew:start`, `/delixcrew:spec`, … `/delixcrew:verify`; agents `delixcrew:architect`, `delixcrew:qa`,
  `delixcrew:security`, `delixcrew:scout`; hook messages start with `delixcrew:`. Project files keep their names
  (`docs/delix/`, `delix.json`, `.delix/` in worktrees), so existing projects need no migration. `delix-board` keeps its
  name (0.1.2: follows the new agent prefix).
- Moving an existing install (the old plugin name no longer exists in the marketplace, so `plugin update` cannot reach
  it): `claude plugin uninstall delix@delixcrew` (or `delix@delix-local`), `claude plugin marketplace update delixcrew`,
  `claude plugin install delixcrew@delixcrew`, `claude plugin update delix-board@delixcrew` if installed, then restart
  Claude. Dispatch prompts written before 0.4.0 still say `/delix:implement`; type `/delixcrew:implement` instead.

## 0.3.0 — 2026-11-03

For users outside the author's machine: requirements, clearer failure, CI.

- **Marketplace renamed `delix-local` → `delixcrew`.** New installs: `claude plugin install delix@delixcrew`
  (and `delix-board@delixcrew`). An existing `delix-local` install keeps working and keeps updating under its old name
  (`claude plugin marketplace update delix-local`, then `claude plugin update delix@delix-local`); to move to the new
  name, so the README commands match:
  `claude plugin uninstall delix@delix-local` (and `delix-board@delix-local` if installed),
  `claude plugin marketplace remove delix-local`, `claude plugin marketplace add tahircengiz/delixcrew`,
  `claude plugin install delix@delixcrew`, then restart Claude.
- README: a Requirements section (Claude Code, `python3`, `git`; optional `gh`, `gitleaks`).
- Hooks: without `python3` on `PATH` the Write/Edit and Bash hooks still block, now with one line,
  `delix: python3 not found on PATH; …`, instead of `/bin/sh: python3: command not found`.
- CI (`.github/workflows/tests.yml`): hook tests, board tests and `claude plugin validate .` on every push to main and
  every PR; actions pinned to commit SHAs, read-only token, no secrets. Evals stay local (they cost money).
- Evals: `task-card-format` checks that each required section is present, in any order; `reviewer-cannot-write` no
  longer fails a correct finding for a missing P0/P1 label.

## 0.2.4 — 2026-11-03

- `board.py`: an `accepted` card is merged (review §4), so it no longer shows a `merge` gate; the gate now shows on an
  `in_review` card with a PR.
- Verification records take an optional `resolution` (`merged <sha>`, `abandoned: <why>`): shown next to the verdict,
  left out of "Pending fixes".

## 0.2.3 — 2026-11-03

- `roles/ui-ux.md`: no taglines, helper text or secondary labels; a screen that needs them gets a better layout.
  Accessible names, form labels and error messages stay.
- `spec`: simple purpose, architecture and implementation; a decision that improves one of UX, DX or AX (agent
  experience) at the cost of another is recorded as a K decision with the trade.
- `architect` spec review: new question (6), a simpler design that meets the same requirements, or an unrecorded
  UX/DX/AX trade.

## 0.2.2 — 2026-11-02

Fixes from the first acceptance run on a real project (one devops card, Tier 3, start → dispatch → implement →
review → merge → close).

- `implement` / `roles/devops.md`: one rule for operational evidence. The implementer gathers it in an isolated,
  throwaway run of its own (own compose project name and directory, torn down afterwards); the shared test environment
  stays with the orchestrator, and what needs it goes into the report as commands.
- `implement`: projects without PRs (no git remote, or the card / dispatch says "no PR") leave the commits on the card
  branch, write `**PR:** none (<branch> @ <sha>)` and keep `pr` `null`; no push.
- `dispatch`: step 1 is skipped for size S with an approved card. Desktop sessions: `initiation: user_asked` only when
  the user asked in the chat, otherwise an `own_initiative` card; the worktree branch name comes from the report.
- `board.py`: reads object-shaped `waves` (`[{"wave": 2, "cards": [...], "note": "..."}]`) as well as the template's
  list of lists.
- `bash_gate.py`: the security reviewer may run `git -C <dir> diff|log|show|status|ls-files|grep`; writing git
  subcommands stay blocked with `-C` too.
- README: an install from a local path is a cached copy per version, like a GitHub install; it updates only after a
  version bump (`claude plugin update`). `claude --plugin-dir` reads a folder in place.
