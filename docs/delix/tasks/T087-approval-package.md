# T087 — REQ-8: fix/add labels and the approval package (spec skill, architect, security)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T087 | S | 2 | docs | 50 | open |

**Goal (1 sentence):** The architect (job A and job B) and spec-level security label each finding `fix` or `add`, and
`/delixcrew:spec` asks every `add` in one four-line approval package before gate 1, with a loop limit.
**Spec:** `docs/delix/specs/I-single-lead.md` REQ-8; K594-K597.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `skills/spec/SKILL.md`
- Modify: `agents/architect.md`
- Modify: `agents/security.md`
- Create: `tests/approval_tests.sh`

## Interfaces
- **Produced:** the agent output `[P0|P1|P2] [fix|add] <finding> · <spec line> · <suggestion>` and the approval package
  (What changes / Example / If we leave it out / My pick). T088 quotes both.

## Edit anchors (base main `d2fd5b5`, full SHA `d2fd5b5292389e3514aafd68ec1c54f801fac665`)
- spec/SKILL.md:47 starts `- Fix P0/P1 findings (in the spec only), move P2s to "Open questions";` (replaced by S1).
- architect.md:23-24: ``Output: at most 7 findings, each `[P0|P1|P2] <finding> · <spec line> · <suggestion>`;`` ...
  ``End with a single verdict line: `READY` or `FIX`.`` (replaced by AR1).
- architect.md:40-41: ``Output: the cards in order, separated by `---`; at the end `## Wave plan` and
  `## Conflict check` (does the sa`` ... `appear in two cards).` (AR2 extends it).
- security.md:30 ends ``can show; "might be" items as single lines under `## Unsure about`.`` (SE1 after it).

## Text
**S1** (spec/SKILL.md:47 becomes the first bullet below; the other three bullets follow it):
```
- `fix` findings: fix P0/P1 in the spec yourself and count each in one line in your report; move P2s to "Open
  questions"; **do not fix every finding** (over-engineering).
- **Labels (Spec I REQ-8).** The architect (job A) and, at Tier 3, security mark each finding
  `[P0|P1|P2] [fix|add] <finding> · <spec line> · <suggestion>`. `fix`: no new behaviour (a contradiction, a wrong
  line, a missing test, an approved decision whose definition is incomplete). `add`: a new feature, command,
  constraint, security measure or scope change. Check each label at the source: you may treat a `fix` as an `add`, never
  the reverse; in doubt it is an `add` (K595).
- **Approval package.** Write no `add` into the spec before the user decides it. Ask all `add`s at once; each item has
  four lines, in plain words without technical abbreviations:
  - **What changes:** one sentence.
  - **Example:** a concrete use or problem ("if you run dispatch from another window without closing the lead …").
  - **If we leave it out:** what happens.
  - **My pick:** yes / no / later, with one reason.
  The user answers each item `yes`, `no` or `later` in their language (`evet`, `hayır`, `sonra`); `recommended`
  (`öneri`) applies your pick to every item. `yes`: the item goes into the spec with its decision written as
  `K<n> (user)` (`K<n> (kullanıcı)` in a Turkish spec). `no` or `later`: it stays out of the spec, gets one line under
  "Out of scope" and is not proposed again in this spec; `later` also opens an intake item where
  `docs/delix/intake.json` exists. Gate 1 is not asked while an `add` is undecided.
- **Loop limit.** After the user decides the package there is no automatic re-review. A re-review runs only when the
  user asks, at most once per spec; in that round only P0 `add`s go into a package, every other `add` becomes `later`
  directly (intake).
```

**AR1** (architect.md:23-24 become, wrapped at ≤ 120):
```
Output: at most 7 findings, each `[P0|P1|P2] [fix|add] <finding> · <spec line> · <suggestion>`; high-confidence only;
no style comments. End with a single verdict line: `READY` or `FIX`.
Labels (Spec I REQ-8): `fix` brings no new behaviour (a contradiction, a wrong line, a missing test, an approved
decision whose definition is incomplete); `add` is a new feature, command, constraint, security measure or scope
change. In doubt, `add`.
```

**AR2** (architect.md:40-41 end with, wrapped at ≤ 120):
```
… and `## Conflict check` (does the same file appear in two cards), and `## Findings`: every finding as
`[P0|P1|P2] [fix|add] <finding> · <spec line> · <suggestion>` (labels as in A). A behaviour the approved spec does not
state is an `add` and goes into no card; the lead asks the user before dispatch (Spec I REQ-8).
```

**SE1** (security.md, after line 30):
```
- At spec level (the lead gives a SPEC path and no diff, from `/delixcrew:spec` at Tier 3), each finding is
  `[P0|P1|P2] [fix|add] <finding> · <spec line> · <suggestion>` instead: `fix` brings no new behaviour (a
  contradiction, a wrong line, a missing test, an approved decision whose definition is incomplete), `add` is a new
  feature, command, constraint, security measure or scope change; in doubt, `add` (Spec I REQ-8).
```

## Global Constraints
- K597: PR review (`/delixcrew:review`) is not touched. Job C, job D and security's PR-level output stay byte for byte.
- Wrap at ≤ 120. Tests write non-ASCII as `\uXXXX` (`ı` = `ı`, `ö` = `ö`, `·` = `·`, `…` = `…`).

## Steps
1. Write `tests/approval_tests.sh` with the `has()` harness of T088 (whitespace-normalised match). Cases:
   - architect.md: the format string at least 2 times; `` `## Findings` ``; `goes into no card`; absent:
     `` `[P0|P1|P2] <finding> ``.
   - security.md: the format string; `At spec level`; `` `[Critical|High|Medium|Low] <file:line> `` still present.
   - spec/SKILL.md: the four labels; `` `yes`, `no` or `later` ``; `` `K<n> (user)` ``;
     ``you may treat a `fix` as an `add`, never the reverse``; ``Gate 1 is not asked while an `add` is undecided``;
     `no automatic re-review`; `at most once per spec`; ``only P0 `add`s go into a package``;
     `gets one line under "Out of scope"`.
   - **Red.**
2. Apply S1, AR1, AR2 and SE1 with the Edit tool. **Green**, then the full suite on both Pythons.
3. Evidence file; commit `T087: fix/add etiketi ve onay paketi (Spec I REQ-8)`; push and open the PR.

## Verification command → expected output
- `bash tests/approval_tests.sh` → `ALL PASSED`; the full suite → exit 0.
- `claude plugin validate .` → exit 0; `git diff --name-only origin/main...HEAD` → the 4 Files.

## Review Focus
- The old architect format is gone everywhere; job C and job D are unchanged.
- "In doubt `add`" is the same in all three places.

## Don'ts
- Untouchable: `skills/dispatch/**` (T088), every other skill, `agents/qa.md`, `agents/scout.md`, `scripts/**`,
  `docs/delix/**`, every existing test file.

## Report contract
As T085 (`docs/delix/tasks/T085-lead-script.md`), without the K592 line.

## Review findings (filled by the lead)
- Round 1 (`d0484797e1cf6836273926b219fb22bbf6cdaa3d`, 2026-12-02): PR #111. Deterministic gates: Stop gate
  `[exit 0]`; the lead's run from the commit gives `approval_tests` `ALL PASSED` on 3.9.6 and 3.13; the diff is
  the 4 Files; no added line over 120 characters (lead measured). CI did not start (GitHub Actions outage);
  gate 2 waits for it. qa ACCEPT (0 P0, 0 P1). security CLEAN, no finding. Three notes, not findings, go to
  the maintainer with the gate 2 screen: SE1's trigger wording, the intake route of a spec-level `later`, and
  the reviewer agent files outside `protected_paths` (pre-existing).
