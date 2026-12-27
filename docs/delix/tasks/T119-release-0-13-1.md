# T119 🔐 — Release 0.13.1: texts of T118, version, CHANGELOG, site

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T119 | S | 3 | docs | 77 | open |

**🔐 Approved:** 2026-12-27 tahircengiz

> 🔐 Tier 3: `plugins/delixcrew/.claude-plugin/plugin.json` is a protected path. The change is applied in the lead's side
> session, without an implementer session, as for T113 and T117. The registered lead does not change.
> - **Private until released (K418, K532):** the exact texts are in the private brief outside the repository. Without it,
>   stop with `NEEDS_CONTEXT`.

**Goal (1 sentence):** Ship T118 as delixcrew **0.13.1**, with README, site and CHANGELOG texts that say exactly what
changed and what the rule still does not cover. · **Spec:** none (size S; gate 1 is this card's approval).
Sources: T118 and its merged diff; the CLAUDE.md rules "Site (GitHub Pages)" and "Releases".

**What ships:** T118 only. Nothing under `plugins/delix-board/` changed after `v0.13.0`, so delix-board stays 0.3.1.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify 🔐: `plugins/delixcrew/.claude-plugin/plugin.json` (version line only)
- Modify: `CHANGELOG.md`, `README.md`, `README.tr.md`
- Modify: `STATUS.md` (version line; the status test compares it with the plugin version)
- Modify: `site/index.html`, `site/usage.html`, `site/tr/index.html`, `site/tr/usage.html`
- Records, written by the lead with this card on the same branch after gate 1: this card, `docs/delix/STATE.json` (wave
  77, card T119), `STATUS.md` (§49, next K number). After the release the acceptance of T118 and T119 goes into a records PR.

**Test:** none new. `reviewer_shell_tests.sh` of T118 holds the behaviour that the texts describe; `site_tests.sh`,
`status_tests.sh` and `changelog_tests.sh` compare the version and check the `Evals:` line.

`SECURITY.md` does not change: its table already says `0.13.x`.

## Decisions
- **K854** (maintainer, with gate 1): the version is 0.13.1. No new command, key, step or file format, and no project has
  to change anything; 0.9.1 and 0.11.1 closed gaps as patch versions too.
- **K855** (maintainer, with gate 1): whether the paid evals run for this release (step 4).
- **One PR for T118 and T119** (part of gate 1), unlike T112 and T113: the time between the first push and the release is
  then one CI run, and the reviews are done before it. Both cards get the same PR number in `STATE.json`.

## Global Constraints
- English and Turkish say the same. Every sentence about a rule matches the merged code, no more and no less.
- README and CHANGELOG lines that this card adds have at most 122 characters.
- The release day stands in six places: the CHANGELOG heading, the `STATUS.md` version line and the four site footers. The
  brief's script takes it as an argument; if the PR merges on another day, change all six together.

## Steps
0. No Approved line for T119 on this card: stop with `NEEDS_CONTEXT`.
1. This branch stands on T118's commits (`d242790`); their content does not change. If main moved, rebase
   the branch, then check that the five files of T118 have the "after" sha256s of its card.
2. Apply the brief's edits (33 in 9 files) with the release day. Each Find occurs exactly once; if one does
   not match, stop and check main. Commit the files by name: `T119: sürüm 0.13.1`.
3. Run all Verification commands. `qa` and `security` review both cards on the local SHA; findings are fixed here. A finding
   in T118's files is fixed in a T118 commit, with new "after" sha256s on its card; T119 itself changes only `plugin.json`
   under `plugins/`, and Verification 7 then compares with T118's last commit.
4. K855 "run": ask again right before the run, then follow section 5 of the T117 card (same command, cost limit and rules
   for a failed or partial run), give the `Evals:` line its real result and have that difference reviewed. After the run
   nothing under `plugins/delixcrew/` changes. K855 "skip": the brief's line stays.
5. **Do not push before steps 1 to 4 are done and the maintainer can answer the next questions in the same sitting.** Push
   and PR, merge, tag `v0.13.1` and the GitHub Release are separate questions. Between the PR and the merge: CI green. A
   changed SHA after the review needs a review of the difference. The merge publishes the site.
6. The advisory draft comes after the release (as K811), as a separate question.

**Red commit:** none, a release card without a failing test (implement §1).

## Verification command → expected output
1. `bash tests/run_all.sh | tail -n 1` → `ALL PASSED: 45 test files, <s> s` (longer than the default Bash timeout)
2. `bash tests/site_tests.sh` → exit 0, `version 0.13.1 (2 marks)` for each of the 4 pages
3. `bash tests/changelog_tests.sh | tail -n 1` → `ALL PASSED`
4. `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0
5. `grep -rnF '0.13.0' site plugins/delixcrew/.claude-plugin` → only the `Source:` / `Kaynak:` line of
   `site/index.html` and `site/tr/index.html`
6. `git diff --stat v0.13.0 -- plugins/delix-board` → no output
7. `git diff --stat d242790 -- plugins` → one file, `plugin.json`, 1 insertion and 1 deletion (after a rebase: T118's last
   commit instead of `d242790`)

**App flow:** none: docs and version text; the project has no `verify-app` skill.

## Review Focus
- Every sentence against `bash_gate.py`, `agents/security.md` and `templates/contrarian-brief.md` as merged.
- English and Turkish say the same. Only the version line changes in `plugin.json`.

## Don'ts
- No push, PR, merge, tag, release, eval run or advisory without the maintainer's own yes for that step.
- No change to hook scripts, skills, agents, templates, evals or tests. Older CHANGELOG sections stay as they are.
- Before the push nothing from the brief goes into a branch name, STATUS, STATE, this card,
  a PR title or a PR body (K532). The branch holds the CHANGELOG text, so its push is the disclosure.
- Add files by name, not with `git add -A` (`__pycache__` is not ignored).

## Report contract
The lead writes the evidence into the PR body (`## How I tested`): the Verification outputs, and later the live check of
the four site pages after the deploy.

## Review findings (filled by the lead)
- Round 1, local, before the push (`6ce85fe`, T118 and T119 together): qa ACCEPT for T118 and ACCEPT_WITH_NOTES for T119
  (2 P2, texts); security 🔐 HUMAN_APPROVAL for both, for the protected paths only, no finding. The lead fixed both P2 in
  the next commit. No fix round.
- Delta after round 1 (`4a28a50`, texts only): qa ACCEPT, security no finding; the last change was a rewrap of three README
  lines. Gate 2: the maintainer, 2026-12-27; squash merge `16fa453` (PR #191). Tag `v0.13.1` and the GitHub Release followed.
