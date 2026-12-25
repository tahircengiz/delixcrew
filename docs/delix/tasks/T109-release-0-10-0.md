# T109 🔐 — Release 0.10.0 and delix-board 0.3.1: versions, CHANGELOG, site marks

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T109 | S | 3 | devops | 68 | open |

**🔐 Approved:** 2026-12-25 tahircengiz

> 🔐 Tier 3: both `plugin.json` files are protected paths (`plugins/*/.claude-plugin/**`). The maintainer approved the
> version line of each in chat, together with the version numbers and the scope. The card and the change share one PR:
> the session that prepared it works in a worktree, where the lead scripts do not run (`lead.py` exit 5), and the
> registered lead was idle. The registered lead does not change. The reviewers have no chat context, as always.

**Goal (1 sentence):** Ship everything merged since `v0.9.1` as delixcrew **0.10.0** and the pane fixes of #151 as
delix-board **0.3.1**, so that an installed copy updates.

**Spec:** none. Sources: `STATUS.md` §34.13 and §32 (K747), the CLAUDE.md rule "Site (GitHub Pages)", the merged PRs
#125 to #158.

## Files (base: main `38d3db1`)
- Modify 🔐: `plugins/delixcrew/.claude-plugin/plugin.json` (version line only)
- Modify 🔐: `plugins/delix-board/.claude-plugin/plugin.json` (version line only)
- Modify: `CHANGELOG.md`
- Modify: `SECURITY.md` (supported versions)
- Modify: `docs/spec/delix-board.md` (the two version lines)
- Modify: `site/index.html`, `site/usage.html`, `site/tr/index.html`, `site/tr/usage.html` (version marks, footer date)
- Modify (round 1): `README.md`, `README.tr.md`, `plugins/delix-board/README.md` and the two usage pages: how to update
  delix-board
- Create: `docs/delix/tasks/T109-release-0-10-0.md` (this card)
- Test: none new (`tests/site_tests.sh` checks the version marks).

## Decisions
- **D1 · 0.10.0** (maintainer): a minor version. It has new features (the card launcher, job E) and rules that change
  behaviour (Files paths are read with their folder, the Stop gate's commands share 540 s).
- **D2 · delix-board 0.3.1** (maintainer): #151 changed the pane's code after 0.3.0; an installed pane updates only
  when its version changes. A patch version: the changes are fixes.
- **D3 · Scope** (maintainer): #141 is in (merged as `38d3db1` before this card). #147, the site workflow's action
  update, waits until after the release. Intake I079 needs no work: T102 (#131) closed it.
- **D4 · CHANGELOG:** one item is new, the card launcher (Spec J; #126, #128, #129), which K747 left to this card. The
  other items get their PR numbers, the write rules item gets the 🔐 that its PR has, and the pane item names 0.3.1. No
  other word changes; ten items are wrapped again at 120 characters. Not listed, because no plugin user notices them:
  #130 (tests), #119 (CI), #131, #132, #138, #139 and #141 (site and README text).
- **D5 · SECURITY.md:** only the newest minor version is supported (T094 D2): `0.10.x`.
- **D6 · No "coming in" label** exists on the four pages, so none turns into a shipped feature.
- **D7 · Not claimed:** the new pane and the Stop gate's time budget were not tried in a live session. The release note
  says so.

## Verification command → expected output
- `bash tests/site_tests.sh` → exit 0, `version 0.10.0 (2 marks)` on each of the 4 pages.
- Every `tests/*_tests.sh` → exit 0.
- `claude plugin validate .`, `claude plugin validate plugins/delixcrew`, `claude plugin validate plugins/delix-board` →
  exit 0.
- `claude plugin test plugins/delix-board` → 131 pass, 0 fail (added in round 1).
- `grep -c '^## Unreleased' CHANGELOG.md` → `0`.
- `grep -rnF '0.9.1' site plugins/*/.claude-plugin` → no output.
- Upgrade trial in a separate config folder: an install of `v0.9.1` from a git marketplace, then
  `claude plugin marketplace update` and `claude plugin update`, gives delixcrew 0.10.0 and delix-board 0.3.1.

## Review Focus
- The card launcher item against `plugins/delixcrew/scripts/run_card.py` and the dispatch and review skills.
- Every user-visible change of `git log v0.9.1..38d3db1` has an item, and no item says more than the code does.
- Only the version line changes in each `plugin.json`.

## Don'ts
- No tag, release, push to main or merge without the maintainer's own yes for that step.
- An open security note appears only by its class (K418).

## Review findings (filled by the lead)
- Round 1 (`f13ea72`, PR #161): 37 of 37 suites exit 0. qa ACCEPT_WITH_NOTES (0 P0, 0 P1, 2 P2), security
  🔐 HUMAN_APPROVAL for the protected paths, nothing above Low (two Lows on wording and evidence). `/security-review` was
  not run: the diff has no code (as for T094). Closed in round 1:
  - The upgrade trial had used a local folder. Repeated from a git URL (redirected to a local bare repository whose main
    moved from `v0.9.1` to `f13ea72`): 0.9.1 → 0.10.0 and 0.2.1 → 0.3.1, and the old version's cache folder stays.
  - The pane's own tests were not in the evidence: `claude plugin test plugins/delix-board` gives 131 pass, 0 fail.
  - The draft release note names the Stop gate's limit of three blocks when git is slow.
- Contrarian (job E): FILL GAPS: 1, 2, 3 (asked through the maintainer's own premortem agent), filled 3/3: the git trial
  above; the documents said how to install delix-board but not how to update it; the update of the maintainer's machine
  also runs `claude plugin update`.
