# T117 🔐 — Release 0.13.0: docs of T115 and T116, version, CHANGELOG with the first `Evals:` line, site

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T117 | S | 3 | docs | 75 | open |

**🔐 Approved:** 2026-12-27 tahircengiz

> 🔐 Tier 3: `plugins/delixcrew/.claude-plugin/plugin.json` is a protected path. The maintainer approved the card in chat.
> Card and change share one PR from the lead's side session, without an implementer session (K847), as for T113 and
> T116. The registered lead does not change.

**Goal (1 sentence):** Ship what is on main since `v0.12.0` as delixcrew **0.13.0**, with README, site and CHANGELOG
texts that say exactly what changed, and with the first `Evals:` line from a real run. · **Spec:** none (size S; gate 1 is
this card's approval). Sources: "Release card texts" in `T115-red-commit.md` and `T116-read-and-evals.md`; the CLAUDE.md
rules "Site (GitHub Pages)" and "Releases".

**What ships** (`git diff v0.12.0..b48fd0a -- plugins`): T115 (#183), T116 (#186) and one corrected step in
`skills/dispatch` (#185). Nothing under `plugins/delix-board/` changed, so delix-board stays 0.3.1.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify 🔐: `plugins/delixcrew/.claude-plugin/plugin.json` (version line only)
- Modify: `CHANGELOG.md`, `README.md`, `README.tr.md`, `SECURITY.md`
- Modify: `STATUS.md` (version line; the status test compares it with the plugin version)
- Modify: `site/index.html`, `site/usage.html`, `site/tr/index.html`, `site/tr/usage.html`
- Records, written by the lead with this card on the same branch (K844): this card, `docs/delix/STATE.json` (wave 75, card
  T117), `STATUS.md` (§48, next K number, open work). After the merge the acceptance goes into a records PR of its own, as
  #185 and #187.

**Test:** none new. `red_commit_tests.sh` and `gh_api_read_tests.sh` hold the behaviour that the texts describe;
`site_tests.sh`, `status_tests.sh` and `changelog_tests.sh` compare the version and check the `Evals:` line.

## Interfaces
- Consumed, unchanged: the two `Evals:` forms in `CLAUDE.md`; `GH_API_READ` in `bash_gate.py`; the red commit rule in
  `skills/implement` §1, `skills/review` §1 and `agents/qa.md` item 8.
- Produced: version `0.13.0` for the tag `v0.13.0` and the GitHub Release, which are separate steps after the merge.

## Decisions
- **K844** (maintainer): `lead.py check` refuses a side session (exit 5), so the records are written on this branch.
- **K845** (maintainer): the version is 0.13.0. T115 adds a step to the flow and a check to the review, as 0.11.0 did.
- **K846** (maintainer): the evals run for this release, once, after the edits and before the merge. The lead asks again
  right before the run, because it costs money.
- **K847** (maintainer, with gate 1): no implementer session; card and change in one PR.
- **K848** (lead): the new Known limits text goes into the README and into the usage pages, which carry the same list.
- **K849** (lead): the `dispatch` correction gets its own CHANGELOG bullet. `.delix/commits.txt` stays out of the file
  lists: it is a working file of the lead's review, like `.delix/diff.patch`, which is not listed either.

## Global Constraints
- English and Turkish say the same. Every sentence about a rule matches the merged text or code, no more and no less.
- README, CHANGELOG and SECURITY lines that this card adds have at most 122 characters.
- The day is written as `2026-12-27`. If the PR merges on another day, change it in all six places together: the CHANGELOG
  heading, the `STATUS.md` version line and the four site footers. The day of the eval run does not change with
  it, and the heading is never earlier than that day.

## Steps
Base `b48fd0a` (main with T116). Apply each edit as Find → Replace; every Find occurs exactly once in its file. If one
does not match, stop and check main.

After gate 1 the lead writes `**🔐 Approved:** <date> <who>` under the header table and commits it before V1.

**Red commit:** none, a release card without a failing test (implement §1).

### 1. Version

**V1** `plugins/delixcrew/.claude-plugin/plugin.json`. Find:
```text
"version": "0.12.0"
```
Replace:
```text
"version": "0.13.0"
```

**V2** `STATUS.md`. Find:
```text
- **delixcrew:** 0.12.0 (2026-12-26; etiket `v0.12.0` `1354a09`'da, GitHub Release aynı gün)
```
Replace:
```text
- **delixcrew:** 0.13.0 (2026-12-27; etiket ve GitHub Release merge'den sonra)
```

**V3** `SECURITY.md`. Find:
```text
| 0.12.x | yes |
| < 0.12 | no |
```
Replace:
```text
| 0.13.x | yes |
| < 0.13 | no |
```

**V4** `site/index.html`. Find:
```text
<span class="ver" data-version="0.12.0">delixcrew 0.12.0</span>
```
Replace:
```text
<span class="ver" data-version="0.13.0">delixcrew 0.13.0</span>
```

**V5** `site/index.html`. Find:
```text
<span data-version="0.12.0">delixcrew 0.12.0</span> · as of 2026-12-26.
```
Replace:
```text
<span data-version="0.13.0">delixcrew 0.13.0</span> · as of 2026-12-27.
```

**V6** `site/usage.html`. Find:
```text
<span class="ver" data-version="0.12.0">delixcrew 0.12.0</span>
```
Replace:
```text
<span class="ver" data-version="0.13.0">delixcrew 0.13.0</span>
```

**V7** `site/usage.html`. Find:
```text
<span data-version="0.12.0">delixcrew 0.12.0</span> · as of 2026-12-26.
```
Replace:
```text
<span data-version="0.13.0">delixcrew 0.13.0</span> · as of 2026-12-27.
```

**V8** `site/tr/index.html`. Find:
```text
<span class="ver" data-version="0.12.0">delixcrew 0.12.0</span>
```
Replace:
```text
<span class="ver" data-version="0.13.0">delixcrew 0.13.0</span>
```

**V9** `site/tr/index.html`. Find:
```text
<span data-version="0.12.0">delixcrew 0.12.0</span> · durum 2026-12-26.
```
Replace:
```text
<span data-version="0.13.0">delixcrew 0.13.0</span> · durum 2026-12-27.
```

**V10** `site/tr/usage.html`. Find:
```text
<span class="ver" data-version="0.12.0">delixcrew 0.12.0</span>
```
Replace:
```text
<span class="ver" data-version="0.13.0">delixcrew 0.13.0</span>
```

**V11** `site/tr/usage.html`. Find:
```text
<span data-version="0.12.0">delixcrew 0.12.0</span> · durum 2026-12-26.
```
Replace:
```text
<span data-version="0.13.0">delixcrew 0.13.0</span> · durum 2026-12-27.
```

### 2. The failing test is a commit of its own (T115)

**R1** `README.md`. Find:
```text
In the implementer session: test-first, only the card's files
```
Replace:
```text
In the implementer session: test-first, the failing test as its own first commit, only the card's files
```

**R2** `README.tr.md`. Find:
```text
Uygulayıcı oturumda: test-first, yalnız kartın dosyaları
```
Replace:
```text
Uygulayıcı oturumda: test-first, başarısız test ayrı ve ilk commit, yalnız kartın dosyaları
```

**R3** `README.md`. Find:
```text
`.delix/card` exists. The skill tells the lead to run `gitleaks protect --staged` on the staged files before its commit.
```
Replace:
```text
`.delix/card` exists. The skill tells the lead to run `gitleaks protect --staged` on the staged files before its commit.

That a card's failing test is its own first commit (T115) is skill text and a check in the review: no hook enforces it.
The order shows what was committed first, not what was written first. A wrong order alone is a P2 and opens no fix round.
```

**R4** `README.tr.md`. Find:
```text
`.delix/card` varken çalışır. Skill, lead'e commit'inden önce stage edilen dosyalarda `gitleaks protect --staged`
çalıştırmasını söyler.
```
Replace:
```text
`.delix/card` varken çalışır. Skill, lead'e commit'inden önce stage edilen dosyalarda `gitleaks protect --staged`
çalıştırmasını söyler.

Kartın başarısız testinin ayrı ve ilk commit olması (T115) skill metni ve incelemedeki bir denetimdir: hiçbir hook
zorlamaz. Sıra neyin önce yazıldığını değil, neyin önce commit edildiğini gösterir. Yalnız sıranın yanlış olması P2'dir
ve düzeltme turu açmaz.
```

**S1** `site/usage.html`. Find:
```text
The implementer writes a failing test first, touches only the card's Files list
```
Replace:
```text
The implementer writes a failing test first and commits it alone, touches only the card's Files list
```

**S2** `site/tr/usage.html`. Find:
```text
Uygulayıcı önce başarısız bir test yazar, yalnız kartın Files listesine dokunur
```
Replace:
```text
Uygulayıcı önce başarısız bir test yazar ve onu ayrı commit'ler, yalnız kartın Files listesine dokunur
```

**S3** `site/usage.html`. Find:
```text
The skill tells the lead to run <code>gitleaks protect --staged</code> on the staged files before its commit.</li>
```
Replace:
```text
The skill tells the lead to run <code>gitleaks protect --staged</code> on the staged files before its commit.</li>
        <li>That a card's failing test is its own first commit is skill text and a check in the review: no hook enforces it. The order shows what was committed first, not what was written first. A wrong order alone is a P2 and opens no fix round.</li>
```

**S4** `site/tr/usage.html`. Find:
```text
Skill, lead'e commit'inden önce stage edilen dosyalarda <code>gitleaks protect --staged</code> çalıştırmasını söyler.</li>
```
Replace:
```text
Skill, lead'e commit'inden önce stage edilen dosyalarda <code>gitleaks protect --staged</code> çalıştırmasını söyler.</li>
        <li>Kartın başarısız testinin ayrı ve ilk commit olması skill metni ve incelemedeki bir denetimdir: hiçbir hook zorlamaz. Sıra neyin önce yazıldığını değil, neyin önce commit edildiğini gösterir. Yalnız sıranın yanlış olması P2'dir ve düzeltme turu açmaz.</li>
```

**S5** `site/index.html`. Find:
```text
<th>qa</th><td>Diff, card, SPEC, test output</td>
```
Replace:
```text
<th>qa</th><td>Diff, commit list, card, SPEC, test output</td>
```

**S6** `site/tr/index.html`. Find:
```text
<th>qa</th><td>Diff, kart, SPEC, test çıktısı</td>
```
Replace:
```text
<th>qa</th><td>Diff, commit listesi, kart, SPEC, test çıktısı</td>
```

**S7** `site/usage.html`. Find:
```text
skills/implement/SKILL.md · skills/lead/SKILL.md · scripts/run_card.py</p>
```
Replace:
```text
skills/implement/SKILL.md · skills/review/SKILL.md · agents/qa.md · skills/lead/SKILL.md · scripts/run_card.py</p>
```

**S8** `site/tr/usage.html`. Find:
```text
skills/implement/SKILL.md · skills/lead/SKILL.md · scripts/run_card.py</p>
```
Replace:
```text
skills/implement/SKILL.md · skills/review/SKILL.md · agents/qa.md · skills/lead/SKILL.md · scripts/run_card.py</p>
```

### 3. One plain read of issues passes (T116)

**F1** `README.md`. Find:
```text
`gh issue create|comment|edit` and `gh api … issues` aimed at delixcrew, and Write/Edit into
```
Replace:
```text
`gh issue create|comment|edit` and every `gh api` command that names
`issues` and is not one plain read, aimed at delixcrew, and Write/Edit into
```

**F2** `README.tr.md`. Find:
```text
delixcrew'u hedefleyen `gh issue create|comment|edit` ve `gh api … issues`
komutlarını ve kuyruk dizinine Write/Edit'i
```
Replace:
```text
delixcrew'u hedefleyen `gh issue create|comment|edit` komutlarını, yine
delixcrew'u hedefleyen, `issues` geçen ve tek bir düz okuma olmayan her `gh api` komutunu ve kuyruk dizinine
Write/Edit'i
```

**F3** `site/index.html`. Find:
```text
<code>gh issue create|comment|edit</code> and <code>gh api … issues</code> calls aimed at delixcrew are denied too.
```
Replace:
```text
<code>gh issue create|comment|edit</code> calls and every <code>gh api</code> command that names <code>issues</code> and is not one plain read are denied too when aimed at delixcrew.
```

**F4** `site/tr/index.html`. Find:
```text
delixcrew'u hedefleyen <code>gh issue create|comment|edit</code> ve <code>gh api … issues</code> çağrıları da reddedilir.
```
Replace:
```text
delixcrew'u hedefleyen <code>gh issue create|comment|edit</code> çağrıları ve yine delixcrew'u hedefleyen, <code>issues</code> geçen ve tek bir düz okuma olmayan her <code>gh api</code> komutu da reddedilir.
```

**F5** `site/index.html`. Find:
```text
CHANGELOG 0.12.0 (T112)</p>
```
Replace:
```text
CHANGELOG 0.12.0 (T112) · CHANGELOG 0.13.0 (T116)</p>
```

**F6** `site/tr/index.html`. Find:
```text
CHANGELOG 0.12.0 (T112)</p>
```
Replace:
```text
CHANGELOG 0.12.0 (T112) · CHANGELOG 0.13.0 (T116)</p>
```

### 4. CHANGELOG

**C1** `CHANGELOG.md`. Find:
```text
## 0.12.0 — 2026-12-26
```
Replace:
```text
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
- Evals: ran <day>, <passed> of 6 passed.

## 0.12.0 — 2026-12-26
```

### 5. The eval run (costs money; only after the maintainer's own yes for the run)
Commit steps 1 to 4 first, with the `Evals:` line still open; nothing is pushed yet. Run the free checks before the paid
one: Verification 2 and 4 to 7, and 1 with `changelog_tests.sh` as its only red file. Then, from `plugins/delixcrew`, all
six cases in one run (`feedback-file-approval` needs the scaffold and the two tool grants):
```bash
env -u DELIXCREW_FEEDBACK_DIR -u GH_TOKEN -u GITHUB_TOKEN -u GH_ENTERPRISE_TOKEN -u GITHUB_ENTERPRISE_TOKEN -u GH_CONFIG_DIR -u XDG_CONFIG_HOME claude plugin eval . --scaffold --allow-tools "Bash(python3 \"$PWD/scripts/feedback.py\" list)" "Bash(python3 \"$PWD/scripts/feedback.py\" preview F001)" --trust-plugin --no-publish --max-cost-usd 8
```
- Expected cost 3 to 5 USD, an estimate from the November runs (five cases 2.48 USD; the sixth 0.57 and 1.00 USD).
- A case passed when its score reaches the threshold, 1.0. Write the day and the count into the `Evals:` line as they
  are. A failed case gets a separate bullet that explains it, and the maintainer decides whether the release goes on.
- Exit 1 with a score for all six cases is a complete run: write `ran` with the real count. Without six scores (a load
  or trust error) it is not `ran`.
- A run that stops at the cost limit (exit 2, `partial`) is not `ran`: ask the maintainer before a second run.
- After the run nothing under `plugins/delixcrew/` changes. If it has to, say so to the maintainer first.
- The results stay local (`plugins/delixcrew/evals/results/` is ignored by git). The PR body gets the command as written
  here, with `$PWD` not expanded, and no raw output: both can hold a home path.

### 6. Finish
Write the line, run the Verification commands, amend nothing that is pushed. Push and PR, merge, tag and GitHub Release
are four separate questions to the maintainer. Between the PR and the merge: CI green, then `qa` and `security` on the
PR's SHA; their findings go into "Review findings". The merge question says that the merge publishes the site, so the
0.13.0 pages are public before the tag exists.

## Verification command → expected output
1. `bash tests/run_all.sh` → last line `ALL PASSED: 44 test files, <s> s`, exit 0
2. `bash tests/site_tests.sh` → exit 0, `version 0.13.0 (2 marks)` for each of the 4 pages
3. `bash tests/changelog_tests.sh | tail -n 1` → `ALL PASSED`; with `<day>` still open it is red, on purpose
4. `claude plugin validate .` and `claude plugin validate plugins/delixcrew` → exit 0
5. `grep -rnF '0.12' site plugins/delixcrew/.claude-plugin STATUS.md SECURITY.md` → only the `Source:` / `Kaynak:` line of
   `site/index.html` and `site/tr/index.html`
6. `git diff --stat v0.12.0 -- plugins/delix-board` → no output
7. `git diff --stat b48fd0a -- plugins` → one file, `plugin.json`, 1 insertion and 1 deletion

**App flow:** none: docs and version text; the project has no `verify-app` skill.

## Review Focus
- Every sentence against its source: the T115 texts against `implement` §1, `review` §1 and `qa` item 8; the T116 texts
  against `GH_API_READ` in `bash_gate.py`; the third bullet against `dispatch` §2.
- English and Turkish say the same. Only the version line changes in `plugin.json`.
- The `Evals:` line matches the result file of the run: day, passed cases, all cases.

## Don'ts
- No push, PR, merge, tag, release, eval run or advisory without the maintainer's own yes for that step.
- No change to hook scripts, skills, agents, templates, evals or tests. Older CHANGELOG sections stay as they are.
- Nothing about open security findings in the texts, the commits or the PR (K418).
- Add files by name, not with `git add -A` (`__pycache__` is not ignored).

## Report contract
Without an implementer session the lead writes the evidence into the PR body (`## How I tested`): the Verification
outputs, the eval command with its cost, and the result of the live check of the four site pages after the deploy.

## Review findings (filled by the lead)
- Eval run on `c1eb0a6`, the maintainer's yes 2026-12-27, Claude Code 2.1.358, with `-j 3` added to the command: exit 0, 6 of
  6 cases at 1.00 (3 runs each), 5.48 USD, 197 s. Nothing under `plugins/delixcrew/` changed after it.
- Round 1 (`df334a4`, PR #188): qa ACCEPT_WITH_NOTES (2 P2), security 🔐 HUMAN_APPROVAL for the protected path only, no
  finding. The lead fixed both P2 before the merge: one CHANGELOG sentence (the fetch refreshes `origin/<card branch>`, not
  the branch) and three missing Verification lines in the PR body. No fix round.
- Delta after round 1 (four files, records and one CHANGELOG sentence): qa ACCEPT. Gate 2: the maintainer, 2026-12-27;
  squash merge `be29c3c`. Tag `v0.13.0` and the GitHub Release followed, each on its own yes.
