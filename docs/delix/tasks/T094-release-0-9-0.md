# T094 🔐 — Release 0.9.0: version, CHANGELOG, the push scan's documentation, site marks

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T094 | S | 3 | devops | 56 | open |

**🔐 Approved:** 2026-12-13 tahircengiz

> 🔐 Tier 3: `.claude-plugin/plugin.json` is a protected path (`.claude-plugin/**`, `docs/delix/delix.json`). The lead adds
> the dated `🔐 Approved` line here after the maintainer's item-specific yes in chat, and commits it to main before the
> session. Without that line, stop with `BLOCKED`.

**Goal (1 sentence):** Ship everything under `## Unreleased` as **0.9.0**, and document what T077 (#106) changed, which no
card has documented yet (K534).

**Spec:** none. Sources: K534, K642, K650; the CLAUDE.md rule "Site (GitHub Pages)"; for the push scan
`scripts/bash_gate.py:150-165` and `:840-912`; for the lead items `README.md` (Flow, row `lead`),
`skills/spec/SKILL.md` §3 and `skills/dispatch/SKILL.md:28-37`.

**Edits:** the exact texts are in `docs/delix/tasks/T094.edits.md`: 47 edits, each with a Find that occurs once on the
base.

**Docs/site:** this card is the version update that CLAUDE.md asks for. The pages hold no "coming in" or
"ile gelecek" label.

## Files (base: main `b9f0ff7`; these ten only)
- Modify 🔐: `.claude-plugin/plugin.json` (A1)
- Modify: `SECURITY.md` (A2)
- Modify: `CHANGELOG.md` (B1 to B7)
- Modify: `README.md` (C1 to C6)
- Modify: `README.tr.md` (D1 to D6)
- Modify: `site/index.html` (Fv, F1 to F5, Ff)
- Modify: `site/tr/index.html` (Gv, G1 to G5, Gf)
- Modify: `site/usage.html` (Hv, H1 to H3, Hf)
- Modify: `site/tr/usage.html` (Jv, J1 to J3, Jf)
- Modify: `skills/implement/SKILL.md` (K1, K2)
- Test: none new (`tests/site_tests.sh` checks the version marks).

## Interfaces
- **Consumed:** the merged behaviour of T077 (#106), T085 to T089 (#111, #112, #114, #115, #116), T091 to T093
  (#120, #121, #122) and #118. No code, hook, script or test changes here.
- **Produced:** version `0.9.0`, which the user's tag `v0.9.0` names. It is the first version with the push scan.

## Lead decisions
- **D1 · Version and day:** `0.9.0`, `2026-12-13`. The footer date on the four pages equals the CHANGELOG date. delix-board
  keeps its own version (0.2.1).
- **D2 · One version line in SECURITY.md:** the table still names 0.6.x. A fix ships only as a new version, so only the
  newest minor version is supported: `0.9.x`.
- **D3 · The push scan's documentation (K534):** the hook paragraph and Known limits of both READMEs, the site overview,
  both usage pages, and the implement skill, which now says that commit and push need separate calls. The lead measured
  each limit that the text names on the base (a moved base ref, a commit message, an inline allow comment, a
  `.gitleaksignore` file, no gitleaks). Two come from sources, not from a run: gitleaks 8.19.0 added the `git` command
  (its release notes), and Git LFS keeps only pointer files in a commit.
- **D4 · CHANGELOG:** three new items after the T093 item (the push scan, the registered lead, the spec review's question)
  and PR numbers on five items. No other item changes a word.
- **D5 · The overview and the lead (intake I068, accepted by the maintainer at gate 1, `work: T094`):** F1 to F4 and G1 to
  G4 name the two cases the user approves: the edits of `Mode: direct` and the merge the user picks in a question (K640).
- **D6 · Not here:** the deny message for a push that shares its line still lists `commit` (K536). That text is in a
  protected script and in four test files; it goes with the next code card (K652).
- **D7 · After the merge (PR body, K641):** the tag, the marketplace update, the plugin update and a restart. No Stop gate
  approval step: `docs/delix/delix.json` is unchanged since `v0.8.0`.

## Base and after (lead prototype, 2026-12-13)
An applier that reads only the edits file gave the lead's prototype byte for byte. Compare with `shasum -a 256 <file>`
(first 16 hex). If one differs, find the edit before you go on.

| file | lines (base → after) | base | after |
|---|---|---|---|
| `.claude-plugin/plugin.json` | 19 → 19 | `9a9b421b216fa0a6` | `1b3f908bbc9f6f49` |
| `CHANGELOG.md` | 439 → 460 | `47d8a049a02fd881` | `03ddadaca6320208` |
| `README.md` | 533 → 548 | `ffef3d1e99c3ecb2` | `c4f3e57aa58c29f0` |
| `README.tr.md` | 535 → 550 | `59fc9cc5f9b3851e` | `eaa8a8ee5d690c84` |
| `SECURITY.md` | 34 → 34 | `d714e48cc5e3a3a9` | `8c267a0234d87f33` |
| `site/index.html` | 702 → 702 | `44c6cd5485023cef` | `bd3c6afd884d9762` |
| `site/tr/index.html` | 702 → 702 | `18b72afb0d98bb2a` | `37cb33829df9d624` |
| `site/tr/usage.html` | 258 → 259 | `fa1aa0676c41b7ee` | `a10e66f24c4e47af` |
| `site/usage.html` | 258 → 259 | `4f55d032a7115bb3` | `d889febe5fca9bc4` |
| `skills/implement/SKILL.md` | 76 → 78 | `3766cbd22371cedb` | `b9d781859e8eed76` |

Suite on this text: exit 0, 29 files, 2087 `✔`, no `✘`, 376 s (Python 3.9.6). On the draft before the architect's text
fixes: the same counts on Python 3.9.6 and 3.13.

## Global Constraints
- CLAUDE.md "Site (GitHub Pages)": all eight version marks change; English and Turkish carry the same content; every site
  claim comes from a file named in the section's Source / Kaynak line; the Umami tag does not change.
- Public repository: no user path, host or personal data in the added text, and no raw invisible character.

## Steps
1. `git fetch origin` and `git merge --ff-only origin/main`. Check the `🔐 Approved` line and the ten base sha256s.
2. Apply the edits of `docs/delix/tasks/T094.edits.md` with the **Edit tool**, in order. Change nothing else.
3. Compare the after sha256s. Run Verification and write the output to `.delix/evidence/verification.txt`. Take one
   screenshot of each page (kicker and footer) and of the two diagrams on `site/index.html` and `site/tr/index.html`.
4. Commit in a call of its own, with the ten paths added by name: `Sürüm 0.9.0: push öncesi gizli tarama, tek lead, start
   kipleri`. Then, in a separate call, `git push -u origin HEAD`.
5. Write the body to `.delix/pr-body.md` with the Write tool and run `gh pr create --title "<commit subject>"
   --body-file .delix/pr-body.md`. It has `## How I tested` and `## Merge sonrası (kullanıcı)`:
   - `git fetch origin && git tag -a v0.9.0 -m "delixcrew 0.9.0" <merge commit> && git push origin v0.9.0`
   - `claude plugin marketplace update delixcrew`, then `claude plugin update delixcrew@delixcrew`, then restart Claude.

   `<merge commit>` stays as it is: the number exists only after the merge.

## Verification command → expected output
- `bash tests/site_tests.sh` → exit 0, 23 `✔`, `version 0.9.0 (2 marks)` on each of the 4 pages, no `✘`.
- `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, 29 files, no `✘`. Run it in the foreground, and only
  while no other full run is on this machine.
- `claude plugin validate .` → exit 0 (the base gives the same two warnings).
- `grep -c '^## Unreleased' CHANGELOG.md` → `0`; `grep -n '^## ' CHANGELOG.md | head -2` → `5:## 0.9.0 — 2026-12-13`, then
  the `## 0.8.0 — 2026-11-24` line.
- `grep -rlF '0.8.0' site .claude-plugin` → no output.
- `git diff --numstat origin/main...HEAD` → exactly:
```text
1	1	.claude-plugin/plugin.json
29	8	CHANGELOG.md
22	7	README.md
21	6	README.tr.md
2	2	SECURITY.md
7	7	site/index.html
7	7	site/tr/index.html
5	4	site/tr/usage.html
5	4	site/usage.html
4	2	skills/implement/SKILL.md
```

## Review Focus
- Every sentence on the push scan against `scripts/bash_gate.py:840-912`: what is denied, what is not read, and what
  happens without gitleaks.
- English and Turkish say the same, in the READMEs and on the site.
- The registered-lead item against `scripts/lead.py` and the three skills; it claims no hook.
- Only the ten files change, and `plugin.json` changes only its version.

## Don'ts
- No tag, no release, no `gh api` write, no push to main, no merge.
- Touch no path outside Files: no script, hook, test, `docs/delix/**`, `plugins/**`, `agents/**` or other skill.
- Do not rewrap or reword a line that the edits file does not quote.
- If a Find is missing or not unique, stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (at most 1K tokens): the status token, the Verification results with the evidence file,
`python3 --version`, `gitleaks version`, the screenshot paths, the PR number in the `**PR:**` line, the branch, assumptions,
and every hook denial of your own commands. Do not write STATE.json. Read only this card, the edits file and the dispatch
prompt.

## Review findings (filled by the lead)
- Round 1 (`8c5ceee`, PR #123): the deterministic gates are green (CI `test` and `check` pass, the Stop gate gives
  `[exit 0]` twice, the ten files equal the card's table). qa: ACCEPT (0 P0, 0 P1, 0 P2). security: 🔐 HUMAN_APPROVAL,
  nothing above Low. `/security-review` was not run: the diff has no code (as for T068, K443).
- **[fix, the maintainer's decision in chat, K656] The new Known limits text on the push scan leaves out three limits.**
  The CHANGELOG says that Known limits names what the scan does not see, so the first published text has to name them.
  Measured by the lead on the base's scripts with gitleaks 8.30.1 and a made-up token in throwaway repositories:
  - gitleaks' built-in configuration skips files by path: `.svg`, `.png`, `.pdf`, `.docx`, `package-lock.json`, `go.sum`
    and `node_modules/` pass the commit scan and the push scan; `.jpg`, `.gif`, `.xlsx` and `yarn.lock` pass the push scan
    (commit scan not measured). `.json`, `.env`, `.webp` and `.pptx` are denied at the push.
  - A push that the push rule does not recognise (measured: in a script file) is not scanned and leaves no note.
  - `git -C <dir> commit`, `git -c k=v commit` and `git --no-pager commit` start no commit scan; the push scan reads
    those commits.
- Fix text: one passage in `README.md`, `README.tr.md`, `site/usage.html` and `site/tr/usage.html`; the exact blocks are in
  the fix message to the session. No other file changes. After the fix (first 16 hex of the sha256), in place of the
  table above: `README.md` 551 lines `8a034f94a14aac6d`, `README.tr.md` 554 lines `828c25ee1e50ef66`, `site/usage.html`
  `f1018a7534e19724`, `site/tr/usage.html` `9e29bf4bb0801476`. `git diff --numstat origin/main...HEAD` then gives
  `25 7 README.md` and `25 6 README.tr.md`; the other eight lines stay.
- Round 2 (`03d576e`, PR #123): the deterministic gates are green (CI `test` and `check` pass, the Stop gate gives
  `[exit 0]` twice, the ten files equal the lead's prototype of the fix). No fix round; merge is the maintainer's decision.
  - qa: ACCEPT_WITH_NOTES (0 P0, 0 P1, 2 P2). P2: the PR body keeps round 0's run time and numstat line. P2: the tools
    lines give gitleaks 8.19 as the floor for both scans, only the scan before a push needs it (intake after the merge).
    The lead checked qa's two open points: `docs/delix/delix.json` is unchanged since `v0.8.0`, and every PR that the
    CHANGELOG items name is merged.
  - security: 🔐 HUMAN_APPROVAL for the protected path, nothing above Low. Two Low points, both on the wording of the
    documents; the detail is in the out-of-repo lead note (K418).
