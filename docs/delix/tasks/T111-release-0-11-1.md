# T111 🔐 — Release 0.11.1: version, CHANGELOG, site marks

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T111 | S | 3 | devops | 70 | open |

**🔐 Approved:** 2026-12-26 tahircengiz

> 🔐 Tier 3: `plugins/delixcrew/.claude-plugin/plugin.json` is a protected path (`plugins/*/.claude-plugin/**`). The
> maintainer asked in chat for the 0.11.1 release PR to be prepared in this side session; that covers its version line
> and nothing more. The card and the change share one PR, without an implementer session, as for T110. The registered
> lead does not change. The reviewers have no chat context, as always.

**Goal (1 sentence):** Ship #166 (clock times in the app try evidence, `qa` reads it only where the lead said) as
delixcrew **0.11.1**, so that an installed copy updates.

**Spec:** none. Sources: the merged PRs after `v0.11.0` (#165, #166), the CLAUDE.md rule "Site (GitHub Pages)".

## Files (base: main `62b39d0`)
- Modify 🔐: `plugins/delixcrew/.claude-plugin/plugin.json` (version line only)
- Modify: `CHANGELOG.md`
- Modify: `site/index.html`, `site/usage.html`, `site/tr/index.html`, `site/tr/usage.html` (version marks, footer date)
- Create: `docs/delix/tasks/T111-release-0-11-1.md` (this card)
- Test: none new (`tests/site_tests.sh` checks the version marks, `tests/verify_app_tests.sh` the rules of #166).

## Decisions
- **D1 · 0.11.1** (maintainer): a patch version. #166 corrects two sentences of the 0.11.0 rule and adds no feature.
- **D2 · delix-board stays 0.3.1:** nothing under `plugins/delix-board/` changed after `v0.11.0`.
- **D3 · CHANGELOG:** the item of #166 gets its PR number and says who is not affected. #165 (records) is not listed.
- **D4 · SECURITY.md does not change:** `0.11.x` is already the supported version.
- **D5 · No "coming in" label** exists on the four pages, and they do not describe the two sentences of #166.
- **D6 · Not claimed:** no real card has written the clock times yet. The release note says so.

## Verification command → expected output
- `bash tests/site_tests.sh` → exit 0, `version 0.11.1 (2 marks)` on each of the 4 pages.
- Every `tests/*_tests.sh` → exit 0.
- `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0.
- `grep -c '^## Unreleased' CHANGELOG.md` → `0`.
- `grep -rnF '0.11.0' site plugins/*/.claude-plugin` → no output.
- `git diff --stat v0.11.0 -- plugins/delix-board` → no output.
- Upgrade trial in a separate config folder: an install of `v0.11.0` from a git marketplace, then
  `claude plugin marketplace update` and `claude plugin update`, gives delixcrew 0.11.1 with both sentences of #166.

**App flow:** `none: the change is version text; the project has no verify-app skill`

## Review Focus
- The CHANGELOG item against `skills/implement` and `agents/qa.md`: it says no more than the text does.
- Only the version line changes in `plugin.json`.

## Don'ts
- No tag, release, push to main or merge without the maintainer's own yes for that step.
- No change to the rules of #166; a fault found in them is reported.

## Review findings (filled by the lead)
