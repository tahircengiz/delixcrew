# T110 🔐 — Release 0.11.0: version, CHANGELOG, site marks

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T110 | S | 3 | devops | 69 | open |

**🔐 Approved:** 2026-12-25 tahircengiz

> 🔐 Tier 3: `plugins/delixcrew/.claude-plugin/plugin.json` is a protected path (`plugins/*/.claude-plugin/**`). The
> maintainer approved its version line in chat, together with the version number and this way of working: the card and
> the change share one PR from a side session, without an implementer session, as for T109. The registered lead does not
> change. The reviewers have no chat context, as always.

**Goal (1 sentence):** Ship #163 (cards use the project's own `verify-app` skill) as delixcrew **0.11.0**, so that an
installed copy updates.

**Spec:** none. Sources: the merged PRs after `v0.10.0` (#147, #162, #163), the CLAUDE.md rule "Site (GitHub Pages)".

## Files (base: main `792a508`)
- Modify 🔐: `plugins/delixcrew/.claude-plugin/plugin.json` (version line only)
- Modify: `CHANGELOG.md`
- Modify: `SECURITY.md` (supported versions)
- Modify: `site/index.html`, `site/usage.html`, `site/tr/index.html`, `site/tr/usage.html` (version marks)
- Create: `docs/delix/tasks/T110-release-0-11-0.md` (this card)
- Test: none new (`tests/site_tests.sh` checks the version marks, `tests/verify_app_tests.sh` the rule of #163).

## Decisions
- **D1 · 0.11.0** (maintainer): a minor version. #163 is a new feature, and `qa` can now open a fix round for a missing
  try in the running app.
- **D2 · delix-board stays 0.3.1:** nothing under `plugins/delix-board/` changed after `v0.10.0`.
- **D3 · CHANGELOG:** the item of #163 gets its PR number, one sentence for projects that already have a skill at that
  path, and one that says the skill file has to be committed. Not listed, because no plugin user notices them: #147 (site workflow) and #162 (records).
- **D4 · SECURITY.md:** only the newest minor version is supported (T094 D2): `0.11.x`.
- **D5 · No "coming in" label** exists on the four pages. The footer date is already 2026-12-25.
- **D6 · `marketplace.json`** holds no version, so it does not change.
- **D7 · Not claimed:** no real card has used the rule yet. The release note says so.

## Verification command → expected output
- `bash tests/site_tests.sh` → exit 0, `version 0.11.0 (2 marks)` on each of the 4 pages.
- Every `tests/*_tests.sh` → exit 0.
- `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0.
- `grep -c '^## Unreleased' CHANGELOG.md` → `0`.
- `grep -rnF '0.10.0' site plugins/*/.claude-plugin` → no output.
- `git diff --stat v0.10.0 -- plugins/delix-board` → no output.
- Upgrade trial in a separate config folder: an install of `v0.10.0` from a git marketplace, then
  `claude plugin marketplace update` and `claude plugin update`, gives delixcrew 0.11.0 with the `verify-app` rule in
  its implement skill.

**App flow:** `none: the change is version text; the project has no verify-app skill`

## Review Focus
- The CHANGELOG item against `skills/implement`, `skills/review`, `agents/qa.md` and `agents/architect.md`: no item says
  more than the text does.
- Only the version line changes in `plugin.json`.

## Don'ts
- No tag, release, push to main or merge without the maintainer's own yes for that step.
- No change to the rules of #163; a fault found in them is reported.

## Review findings (filled by the lead)
- Round 1 (`1ea2b8c`): security 🔐 HUMAN_APPROVAL for the protected path, no finding at any level. Its note on the draft
  release note is closed: 127.0.0.1 and synthetic data are what the implementer is told, no hook enforces them.
- Contrarian (job E): FILL GAPS: 1, 2, 3 (asked through the maintainer's own premortem agent). Filled before the PR: 2,
  the CHANGELOG and the release note say that the skill file has to be committed. Part of the plan: 1, `qa` reviews the
  final commit and the merge names that commit; 3, after the merge and before the tag, an install of `v0.10.0` is
  updated from GitHub in a separate config folder and the live site is read.
- Round 2 (`554ffdd`): 38 of 38 suites exit 0. qa ACCEPT_WITH_NOTES (0 P0, 0 P1, 2 P2). Both are closed in the
  CHANGELOG and the draft release note: a card that changes the `verify-app` skill itself is tried too, and the release
  note says that the implementer is told to try, not that every card is tried. README and the usage pages leave the
  first one out; they stay as #163 wrote them.
