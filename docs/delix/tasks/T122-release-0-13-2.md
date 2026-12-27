# T122 🔐 — Release 0.13.2: texts of T120 and T121, version, CHANGELOG, site

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T122 | S | 3 | docs | 79 | open |

**🔐 Approved:** 2026-12-27 tahircengiz (gate 1: 0.13.2, evals skipped, one PR, no advisory)

> 🔐 Tier 3: `plugins/delixcrew/.claude-plugin/plugin.json` is a protected path. Without an `**🔐 Approved:**` line under
> the table, stop with `NEEDS_CONTEXT`. The change is applied in the lead's side session, without an implementer session,
> as for T113, T117 and T119. The registered lead does not change.
>
> **Private until released (K418):** this card and the commits of T121 stay local and reach GitHub in one push, step 5.

**Goal (1 sentence):** Ship T120 and T121 as delixcrew **0.13.2**, with README, site and CHANGELOG texts that say exactly
what changed and what the rule still does not cover. · **Spec:** none (size S; gate 1 is this card's approval).
Sources: the release texts in the cards of T120 and T121, their code, and the CLAUDE.md rules "Site (GitHub Pages)" and
"Releases".

**What ships:** T120 (merged, PR 195) and T121. Nothing under `plugins/delix-board/` changed after `v0.13.1`, so
delix-board stays 0.3.1.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify 🔐: `plugins/delixcrew/.claude-plugin/plugin.json` (version line only)
- Modify: `CHANGELOG.md`, `README.md`, `README.tr.md`
- Modify: `STATUS.md` (version line; the status test compares it with the plugin version)
- Modify: `site/index.html`, `site/usage.html`, `site/tr/index.html`, `site/tr/usage.html`

**Records**, written by the lead on the same branch after gate 1: the Approved line here, STATE.json (wave 79, card T122),
STATUS §50 and the next K number, K869 (K862 to K864 were given out before this card
and are not used here).
The acceptance of T121 and T122 goes into a records PR after the release.

**Test:** none new. `redirect_split_tests.sh` (T121) and `skill_refs_tests.sh` (T120) hold the behaviour that the texts
describe; `site_tests.sh`, `status_tests.sh` and `changelog_tests.sh` compare the version and check the `Evals:` line.

`SECURITY.md` does not change: its table already says `0.13.x`. Of the site only version and day change: no page names
K389 or K390.

## Interfaces
None produced. Consumed: the two `Evals:` forms in `CLAUDE.md`; the version and day marks that the tests read.

## Decisions (all with gate 1)
- **K865**: the version is 0.13.2. No new command, key, step or file format, and no project has to change anything.
- **K866**: whether the paid evals run for this release (step 4).
- **K867**: one PR for T121 and T122, as for T118 and T119. Both cards get the same PR number in STATE.json.
- **K868**: no security advisory. For it: Known limits names K389 and K390 and says that the Bash write rule is a word
  check and that a quoting form it does not model can hide a target; the third form is of that kind, and the CHANGELOG
  describes all three. Against it: `SECURITY.md` promises an advisory for a vulnerability, 0.8.0 announced one, Low, for
  gaps in the same rule (K374, K377), and the `--permission-mode auto` session that dispatch opens has no Bash prompt,
  only the auto mode classifier (K358).

## Global Constraints
- English and Turkish say the same. Every sentence about a rule matches the code, no more and no less.
- README and CHANGELOG lines that this card adds have at most 122 characters.
- `<day>` is the day of the merge. It stands in six places: the CHANGELOG heading, the `STATUS.md` version line and the
  four site footers. If the PR merges on another day, change all six together.

## Steps
0. No Approved line on this card: stop with `NEEDS_CONTEXT`.
1. The branch holds, on `origin/main`, the three commits of T121 (card, test, hook) and its review record, then this card.
   `git range-diff 429952e..7b3d721 8a7236e..ae1e85e` must show three `=` lines. If main moved, rebase first and use the
   new base and the new SHA of the commit "T121: the write rule reads …", here and in Verification 7.
2. Apply the edits below. Each Find occurs exactly once; if one does not match, stop and check main. Commit the files by
   name: `T122: sürüm 0.13.2`.
3. Run all Verification commands. `qa` and `security` review T122 on the local SHA; T121 was reviewed at `7b3d721`, and
   step 1 shows that its commits are the same. A finding in the files of T122 is fixed here. A finding in T121's files is
   fixed in a T121 commit, only after the maintainer's yes (protected path); then `qa` and `security` review that
   difference, and Verification 7 compares with T121's last commit.
4. K866 "run": ask again right before the run, then follow section 5 of the T117 card (same command, cost limit and rules
   for a failed or partial run), give the `Evals:` line its real result and have that difference reviewed. After the run
   nothing under `plugins/delixcrew/` changes. K866 "skip": the line below stays.
5. **Do not push before steps 1 to 4 are done and the maintainer can answer the next questions in the same sitting.** Push
   and PR, merge, tag `v0.13.2` and the GitHub Release are separate questions. Before the push, run Verification 1 once
   more as CI does: with `init.defaultBranch=master` and without gitleaks on `PATH`. Between the PR and the merge: CI
   green. The push cannot be
   taken back: a red CI is fixed in the same sitting, and the PR is not left open or closed with the fix unreleased. A
   changed SHA after the review needs a review of the difference. The merge publishes the site.

**Red commit:** none, a release card without a failing test (implement §1).

### Edits
**E1** version.
<!-- EDIT plugins/delixcrew/.claude-plugin/plugin.json -->
Find:
```text
"version": "0.13.1"
```
Replace:
```text
"version": "0.13.2"
```

**E2** `STATUS.md` version line.
<!-- EDIT STATUS.md -->
Find:
```text
- **delixcrew:** 0.13.1 (2026-12-27; etiket `v0.13.1`, GitHub Release)
```
Replace:
```text
- **delixcrew:** 0.13.2 (<day>; etiket ve GitHub Release merge'den sonra)
```

**E3** the four site pages, two edits in each: in the header `data-version="0.13.1">delixcrew 0.13.1</span><span>` becomes
`data-version="0.13.2">delixcrew 0.13.2</span><span>`; in the footer `data-version="0.13.1">delixcrew 0.13.1</span> · `
and its day (`as of 2026-12-27.`, Turkish `durum 2026-12-27.`) become 0.13.2 and `<day>`. The line that names
`CHANGELOG 0.13.1 (T118)` as a source stays.

**E4** Known limits: the sentences about K390 and K389 go. The general sentence before them now names any form, because it
alone covers what the rule still does not read. The rest stays.
<!-- EDIT README.md -->
Find:
```text
so a quoting or substitution form it does not model
can hide a target. After `cp`, `mv` or `tee` it reads a one-level `$( )`, `<( )` or `>( )` only up to its first `)`:
```
Replace:
```text
so a form it does not model, such as a quoting or
substitution form, can hide a target. After `cp`, `mv` or `tee` it reads a one-level `$( )`, `<( )` or `>( )` only up
to its first `)`:
```
<!-- EDIT README.tr.md -->
Find:
```text
bu yüzden modellemediği bir tırnak ya da ikame
biçimi hedefi gizleyebilir. `cp`, `mv` ya da `tee`'den sonra tek düzeyli bir `$( )`, `<( )` ya da `>( )`'yi yalnız
```
Replace:
```text
bu yüzden modellemediği bir biçim, örneğin bir tırnak
ya da ikame biçimi, hedefi gizleyebilir. `cp`, `mv` ya da `tee`'den sonra tek düzeyli bir `$( )`, `<( )` ya da
`>( )`'yi yalnız
```
<!-- EDIT README.md -->
Find:
```text
versions did not read them either (K384). It reads a `$'…'` word as plain single quotes, so an escaped quote inside
one can end the word list; earlier versions did not read those words either (K390). A backslash newline between the
characters of a redirect operator, which bash joins into one operator, may hide the target from the rule; zsh rejects
such a command (K389). A target with very many path parts costs more than linear time in the path match the hooks
share (`scripts/common.py`); past the 60 s timeout the Bash hook fails closed on Claude Code 2.1.295 or later, which
applies `onFailure: "block"`; older versions lack the field, and there a timed-out hook does not block the call
(K387). The implementer push rule (T041,
```
Replace:
```text
versions did not read them either (K384). A target with very many path parts costs more than linear time in the path
match the hooks share (`scripts/common.py`); past the 60 s timeout the Bash hook fails closed on Claude Code 2.1.295 or
later, which applies `onFailure: "block"`; older versions lack the field, and there a timed-out hook does not block the
call (K387). The implementer push rule (T041,
```
<!-- EDIT README.tr.md -->
Find:
```text
`|`'den sonraki kelimeler okunmayabilir; önceki sürümler de okumuyordu (K384). `$'…'` kelimesini düz tek tırnak gibi
okur, bu yüzden içindeki kaçışlı bir tırnak kelime listesini bitirebilir; önceki sürümler de o kelimeleri okumuyordu
(K390). Bir yönlendirme operatörünün karakterleri arasındaki ters bölü ve yeni satır, bash'in tek operatöre
birleştirdiği bir yazım, hedefi kuraldan gizleyebilir; zsh böyle bir komutu reddeder (K389). Çok sayıda parçası olan
bir hedef yolun, hook'ların ortak yol eşlemesindeki (`scripts/common.py`) süresi doğrusaldan hızlı büyür; 60 s zaman
```
Replace:
```text
`|`'den sonraki kelimeler okunmayabilir; önceki sürümler de okumuyordu (K384). Çok sayıda parçası olan
bir hedef yolun, hook'ların ortak yol eşlemesindeki (`scripts/common.py`) süresi doğrusaldan hızlı büyür; 60 s zaman
```

**E5** CHANGELOG, a new section above 0.13.1.
<!-- EDIT CHANGELOG.md -->
Find:
```text
## 0.13.1 — 2026-12-27
```
Replace:
```text
## 0.13.2 — <day>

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
```

## Verification command → expected output
1. `bash tests/run_all.sh | tail -n 1` → `ALL PASSED: 47 test files, <s> s` (longer than the default Bash timeout)
2. `bash tests/site_tests.sh` → exit 0, `version 0.13.2 (2 marks)` for each of the 4 pages
3. `bash tests/changelog_tests.sh | tail -n 1` → `ALL PASSED`
4. `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0
5. `grep -rnF '0.13.1' site plugins/delixcrew/.claude-plugin` → only the `Source:` / `Kaynak:` line of `site/index.html`
   and `site/tr/index.html`
6. `git diff --stat v0.13.1 -- plugins/delix-board` → no output
7. `git diff --stat ae1e85e -- plugins` → one file, `plugin.json`, 1 insertion and 1 deletion
8. `grep -nE 'K389|K390' README.md README.tr.md` → no output

**App flow:** none: docs and version text; the project has no `verify-app` skill.

## Review Focus
- Every CHANGELOG sentence against `bash_gate.py`, the review skill and the intake skill on this branch.
- README: the two sentences go and the general one is widened, in both languages; the other rewrapped words are the same.
- Only the version line changes in `plugin.json`.

## Don'ts
- No push, PR, merge, tag, release or eval run without the maintainer's own yes for that step.
- No change to hook scripts, skills, agents, templates, evals or tests. Older CHANGELOG sections stay as they are.
- Before the push nothing about the third form of T121 goes into anything that leaves this machine. A form that stays
  open is not written here, in the PR or in STATUS (K418).
- Add files by name, not with `git add -A` (`__pycache__` is not ignored).

## Report contract
The lead writes the evidence into the PR body (`## How I tested`): the Verification outputs, and later the live check of
the four site pages after the deploy.

## Lead check (2026-12-27, the card's text alone applied to a copy of this branch)
- 15 edits in 9 files, every Find exactly once; Verification 2 to 8 as written.
- The forms of the CHANGELOG entry, tried on both hooks: 0.13.1 lets them pass, this branch denies them.
- Full suite: 47 files, all passed, 230 s; on the final text with `init.defaultBranch=master` and no gitleaks: 199 s.
- `lead.py check` refuses this side session (exit 5, K586), so STATE.json and STATUS were written only after the
  maintainer's yes to that at gate 1.
- Architect: FIX (1 P1, 4 P2). Security: 🔐 HUMAN_APPROVAL, 4 Low on the texts and step 5. All applied; the
  architect's second read: ACCEPT.

## Review findings (filled by the lead)
- Round 1, local, before the push (`330cdb5`): qa ACCEPT, security 🔐 HUMAN_APPROVAL for the protected path only, no finding.
  No fix round. Gate 2: the maintainer, 2026-12-27; squash merge `6d7a476` (PR #198, with T121). Tag `v0.13.2` and the
  GitHub Release followed.
