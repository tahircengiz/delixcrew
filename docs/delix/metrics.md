# delix metrics

## Self-feeding feedback (SPEC `docs/delix/archive/0.5.0-self-feeding/SPEC.md`, closed 2026-11-03, 0.5.0)

Source: `STATE.json`, `gh pr view` (createdAt → mergedAt), session transcripts (`~/.claude/projects/…/*.jsonl`,
`message.usage`, deduplicated by message id). Cost in USD: not measured (no `/usage` per session; tokens are given
instead, not converted to money).

| card | tier | PR | review rounds | PR open → merge | implementer tokens (out / cache read / cache write) |
|---|---|---|---|---|---|
| T001 feedback.py | 3 | #6 | 1 | 20 min | 161K / 22.4M / 390K (worktree transcript, 3 files) |
| T002 hook rules | 3 | #4 | 4 (cap 3, 4th approved by the user) | 48 min | 54K / 9.2M / 143K |
| T003 skills | 3 | #5 | 0 | 69 min (waited for T002) | 25K / 2.8M / 95K |
| T004 forms, CI, 0.5.0 | 3 | #18 | 0 | 13 min | not measured (transcript not found) |
| T005 docs | 1 | #19 | 2 (1 scope gap from the orchestrator, 1 qa P1) | 13 min | not measured (transcript not found) |

Orchestrator session (spec, dispatch, all reviews and subagents' hand-backs): 10:38 → 12:52 (2 h 14 min);
output 192K, cache read 49.2M, cache write 541K tokens. Subagent (qa, security, architect) tokens are not included:
not measured.

**Gates and interventions** (orchestrator transcript, counted by hand from user messages):
- User messages after the task: 14. `AskUserQuestion` calls: 6 (4 grill questions, gate 1, issue #7 scope + channel).
- Gates: 1 spec (gate 1) + 2 🔐 card approvals (T001–T003 together, T004) + 4 merge approvals (T002, T003, T004+T005;
  T001's merge was reported) = 7.
- Interventions outside gates: 8 (commit, start review, T002 escalation decision, merge command, push ×3, start
  close) → 1.6 per card (target ≤ 5). Messages the user sent to other sessions (merge relays, T005 scope) are not
  counted here.

**Cache / cost notes:** not measured beyond the token counts above. No single-session baseline exists for this
feature.

## Self-feeding feedback rev 3 (drift follow-up, closed 2026-11-03; archive `docs/delix/archive/0.5.0-self-feeding/`)

Source: `STATE.json`, `gh pr view` (createdAt → mergedAt), session transcripts (`message.usage`, deduplicated by
message id). Session cost in USD: not measured; eval spend is the implementer's `claude plugin eval` report.

| card | tier | PR | review rounds | PR open → merge | implementer tokens (out / cache read / cache write) | eval spend |
|---|---|---|---|---|---|---|
| T008 feedback.py rev 3 | 3 | #20 | 1 (0 findings in the change) | 26 min | 25K / 3.1M / 125K (8 min session) | — |
| T009 discriminating eval | 2 | #21 | 2 (security FIX: 1 High, 2 Medium) | 25 min | 52K / 11.0M / 176K (23 min, both rounds) | 2.03 USD (cap 6) |

Orchestrator session (start, spec, dispatch, reviews, close): output 89K, cache read 17.6M, cache write 248K tokens
(2 transcript files). Subagent tokens (architect ×3, security ×4, qa ×3, claude-code-guide ×1): not measured.

**Gates and interventions** (counted by hand from this session's user turns):
- `AskUserQuestion` calls: 3 (1 grill question, gate 1, one call with 🔐 T008 + eval budget + push).
- Gates: 1 spec + 1 🔐 card approval + 1 budget + 1 push + 2 merges = 6.
- Interventions outside gates: 3 ("start both", "give the merge command", one failed merge from a short SHA in my
  command) → 1.5 per card (target ≤ 5).

**Eval discrimination:** `feedback-file-approval` with 1.00 / without 0.50 (pass rate 1.00 / 0.00); before rev 3:
1.00 / 1.00.

## Triage 0.6.0 (closed 2026-11-03; SPEC `docs/delix/archive/0.6.0-triage/SPEC.md`, cards T010–T015)

Source: `STATE.json`, `gh pr view` (createdAt → mergedAt), the orchestrator transcript (`message.usage`, deduplicated
by message id). Session cost in USD: not measured. Implementer and subagent tokens: not measured.

| card | tier | PR | review rounds | PR open → merge | note |
|---|---|---|---|---|---|
| T010 triage.py | 3 | #24 | 6 | 76 min | same class (mention/HTML) found in three forms, then invisible characters; K131–K133 |
| T011 hook rules | 3 | #23 | 2 | 32 min | security Medium (case-insensitive write gate) |
| T012 skill + job D + start §1a | 3 | #22 | 2 | 94 min | security 2 Medium (HASH spoof line, input checks); waited for T010 |
| T014 invisible hardening | 3 | #28 | 1 | 10 min | split off by K132 |
| T013 docs, CI, 0.6.0 | 3 | #27 | 1 | 13 min | merged last |

Orchestrator session (spec, dispatch, reviews, close): output 244K, cache read 59.1M, cache write 622K tokens
(250 assistant messages, both context windows).

**Gates and interventions** (counted from this session's transcript, not estimated):
- `AskUserQuestion` calls: 8 (grill 6, gate 1, 🔐 T010–T013).
- Typed user messages: 13. Gates among them: 🔐 T014 (1), round-cap decisions (3: "Son tur", "Dar bir tur daha",
  "merge + T014"). Merges (5) ran in the user's own terminal and are not counted as messages.
- Interventions outside gates: 9 (push approvals ×6, "Açık kalsın", two "close if done" questions) → 1.8 per card
  (target ≤ 5). The T014 approval message also approved a push; it is counted once, as a gate. Messages the user sent through the parent session (allowlist
  decision K133, merge relays) are not counted here.

**No single-session baseline** exists for this feature.

## Feedback temizliği (closed 2026-11-04; SPEC `docs/delix/archive/0.6.x-feedback-cleanup/SPEC.md`, cards T016–T019)

Source: `STATE.json`, `gh pr view` (createdAt → mergedAt), the session transcripts (`message.usage`, summed per
assistant message, not deduplicated). Session cost in USD: not measured.

| card | tier | PR | review rounds | PR open → merge | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|
| T016 feedback.py URL allowlist | 3 | #33 | 3 (4 review passes) | 627 min (merge waited overnight) | 232K / 22.7M / 477K | F1–F4, G1–G2, H1–H2; every round found a new plain-text host form |
| T017 write_gate casefold | 3 | #32 | 0 | 13 min | 27K / 3.7M / 209K | |
| T019 CI runs all tests | 3 | #37 | 0 | 23 min | 15K / 3.6M / 161K | added during review (K149) |
| T018 README + CHANGELOG | 1 | #38 | 0 | 12 min | 30K / 5.4M / 268K | |

Lead session (spec, dispatch, reviews, close, both context windows): output 423K, cache read 85.6M, cache write 1.74M.
Subagents (18: scout, architect, qa, security): output 821K, cache read 13.9M, cache write 2.95M.

**Gates and interventions** (counted from the lead transcript, not estimated):
- `AskUserQuestion` calls: 4. These were grill 1, gate 1, 🔐 T016+T017 with push, and 🔐 T019 with push.
- Button and typed replies: 10. Gates among them were 4 merge approvals (the merges themselves ran in the user's terminal) and 1 push approval.
- Interventions outside gates: 3 ("İkisini başlat", "Evet, T019 ekle", "Başlat"), plus the grill answer, which makes 4 → 1.0 per card (target ≤ 5).

**No single-session baseline** exists for this feature.

## Feedback süzgeci kalan açıklar (closed 2026-11-04; SPEC `docs/delix/archive/0.6.2-feedback-filter-gaps/SPEC.md`, cards T020–T021)

Source: `STATE.json`, `gh pr view` (createdAt → mergedAt), the session transcripts (`message.usage`, summed per
assistant message, not deduplicated). Session cost in USD: not measured.

| card | tier | PR | review rounds | PR open → merge | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|
| T020 feedback.py filter gaps | 3 | #39 | 3 (4 review passes) | 129 min | 237K / 30.0M / 505K | round 1 deterministic (CI growth test red, K163 wrong, K173); round 2 security 1 Medium + 3 Low; round 3 4 Low; final pass 1 Low on both trees (§6, K176) |
| T021 README + CHANGELOG | 1 | #43 | 0 | 10 min | 32K / 6.1M / 245K | 1 P2 (validate LISTING_URL_SCHEME warning) |

Lead session (start, spec, dispatch, reviews, close; two context windows): output 406K, cache read 69.9M, cache write
1.05M. Subagents (11: scout, architect, qa, security): output 576K, cache read 10.7M, cache write 2.03M.

**Gates and interventions** (counted from the lead transcript and this conversation, not estimated):
- `AskUserQuestion` calls: 6 (grill 3, gate 1, 🔐 T020 with push, round-3 decision).
- Gates: gate 1, 🔐 T020, round-3 decision (cap), 2 merges (run in the user's own terminal).
- Interventions outside gates: grill answers 3, push approvals 3, "merge komutunu ver" 1, implementer card starts 2
  → 9, 4.5 per card (target ≤ 5). The start request came from the parent session and is not counted.

**No single-session baseline** exists for this feature.

## Triage ve feedback akışında üç düzeltme, #34–#36 (closed 2026-11-04; SPEC `docs/delix/SPEC.md`, cards T023–T024)

Source: `STATE.json`, `gh pr view` (createdAt → mergedAt), the session transcripts (`message.usage`, summed per
assistant message, not deduplicated; only the transcript file each implementer session started, because Desktop
reuses worktree directories). Session cost in USD: not measured.

| card | tier | PR | review rounds | PR open → merge | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|
| T023 confirm prompt + exit 8 line | 3 | #49 | 0 | 21 min | 176K / 31.6M / 486K (+ 2 subagents 47K / 1.7M / 242K) | the session also ran its own qa/security pass after the PR and opened a side session for the P2 (RecursionError); both are in these numbers |
| T024 bash_gate cross capture | 3 | #48 | 1 | 60 min | 70K / 11.8M / 320K | round 1: security "unsure" note reproduced by the lead (`^` with zsh `extendedglob`, Low); the fix was prototyped before the round and matched byte for byte |

Lead session (status, project status, triage of #34–#36, start, spec, dispatch, reviews, close; one context window
plus a compaction): output 611K, cache read 100.4M, cache write 1.45M. Subagents (14: scout, architect, qa, security,
security-review): output 664K, cache read 22.5M, cache write 2.68M. Cards PR #47 open → merge: 2 min.

**Gates and interventions** (counted from the lead transcript, from the start request on; the triage consents
`accept #34`–`#36` belong to triage and are not counted):
- `AskUserQuestion` calls: 5 (gate 1, PR shape, 🔐 T023 + T024 in one call, publishing the hole before the fix, the
  `^` fix decision).
- Gates: request approval, gate 1, 🔐 T023, 🔐 T024, the `^` review decision, 3 merges (#47, #49, #48, run in the
  user's terminal) → 8.
- Interventions outside gates: "Evet, tek spec", PR shape, publishing decision, "merge komutunu ver", "İkisini başlat"
  → 5, 2.5 per card (target ≤ 5).

**No single-session baseline** exists for this feature.

## Stop gate güven çapası ve bash_gate düzeltmeleri, spec B #17 (closed 2026-11-04; SPEC `docs/delix/SPEC.md`, cards T026–T028)

Sources:
- `STATE.json`;
- `gh pr view` (createdAt → mergedAt);
- the session transcripts (`message.usage`, summed per assistant message, not deduplicated). Desktop reuses worktree directories, so each card's transcript was picked by the card id in its dispatch text.

Session cost in USD: not measured.

| card | tier | PR | review rounds | PR open → merge | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|
| T026 Stop gate trust anchor | 3 | #57 | 2 | 44 min | 178K / 23.0M / 471K | 2 High findings, both reproduced by the lead on the branch before each round (`diff.external` before confirmation, K217; promisor lazy fetch through an `ext::` helper, K223); both fixes prototyped on a scratch copy first; the rounds went to the same session |
| T027 bash_gate cat heredoc, trust rules | 3 | #56 | 0 | 27 min | 72K / 9.1M / 272K | merged first (K222) |
| T028 docs and site | 2 | #58 | 0 | 15 min | 129K / 28.7M / 409K | 3 Low wording notes go to the follow-up card (K229) |

Lead session, from the start request on (start, spec, grill, dispatch, 4 reviews, close; spans a compaction): output 388K, cache read 91.5M, cache write 1.31M. Subagents (14: architect, security, qa): output 642K, cache read 15.0M, cache write 2.82M.

**Gates and interventions** (counted from the lead transcript, from the start request on):
- `AskUserQuestion` calls: 5 (grill K199–K202, gate 1).
- Gates, 8 in all:
  - request approval;
  - gate 1;
  - 🔐 T026 + T027 cards (one message);
  - 🔐 T027 merge and 🔐 T026 merge;
  - 3 merges (#56, #57, #58), run in the user's terminal.
- Interventions outside gates, 11 in all (3.7 per card; target ≤ 5):
  - grill answers: 4;
  - record push approvals: 3;
  - implementer card starts: 3;
  - "Evet, kapat": 1.

Not counted: the start request ("sıradaki adıma devam et"), as in earlier closes, and the issue close for #34–#36, which belongs to the previous spec.

**No single-session baseline** exists for this feature.

## Spec C: board görünürlüğü (closed 2026-11-12; SPEC `docs/delix/specs/C-board-visibility.md`, cards T029–T041)

Sources:
- `STATE.json`;
- `gh pr view` (createdAt → mergedAt);
- the session transcripts (`message.usage`, summed per assistant message, not deduplicated, as for spec B). Each
  card's transcript was picked by the card id in its dispatch text; the implementer sessions started no subagents.

Session cost in USD: not measured.

| card | tier | PR | fix rounds | PR open → merge | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|
| T031 lead skills write the ledger | 2 | #59 | 0 | 7.6 h | 96K / 9.6M / 385K | wave 7; merged the next morning |
| T029 board.py derive, Git actions | 2 | #60 | 1 | 7.5 h | 266K / 35.1M / 532K | Medium (a CR in a STATE field opened a bash fence), reproduced and prototyped by the lead (K269) |
| T030 delix-board panel | 2 | #62 | 1 | 7.2 h | 491K / 81.5M / 1.4M | Medium (`\s+$` quadratic, ×4 measured), prototyped |
| T033 release 0.6.3 | 3 | #61 | 0 | 28 min | 66K / 13.0M / 277K | 🔐; ships spec B, inside this spec's STATE |
| T036 lead skills: SHA, MERGED, STATE push | 2 | #63 | 0 | 43 min | 70K / 8.2M / 292K | wave 9 (K262) |
| T034 board.py trusted ledger | 2 | #64 | 1 | 90 min | 188K / 30.6M / 515K | wave 9 (K262, K263) |
| T035 panel trusted ledger | 2 | #65 | 1 | 87 min | 324K / 60.4M / 769K | wave 9 (K262, K263) |
| T037 board.py K277 | 2 | #66 | 0 | 44 min | 117K / 20.9M / 400K | wave 11 |
| T038 panel K277 | 2 | #67 | 0 | 47 min | 144K / 21.2M / 459K | wave 11 |
| T039 review §4 MERGED | 2 | #68 | 0 | 35 min | 75K / 16.9M / 281K | wave 11 |
| T040 F010 evidence file | 2 | #70 | 0 | 22 min | 56K / 8.1M / 243K | wave 12 |
| T041 implementer push rule | 3 | #69 | 3 | 122 min | 560K / 95.7M / 905K | 🔐; round 4 over the cap on the user's yes (K283); every Medium reproduced by the lead with real git 2.54 and each fix prototyped first |
| T032 docs and site | 2 | #71 | 0 | 15 min | 164K / 30.5M / 616K | wave 13; Low notes and a reproduced partial-clone lazy fetch go to follow-ups (K284) |

Implementers, 13 sessions: output 2.6M, cache read 431.9M, cache write 7.1M.

Lead sessions (two; the second was started from the first for the follow-up cards, wave 11–13 and this close):
- first lead, whole transcript (2026-11-04T19:23Z to 2026-11-12T18:36Z): output 1.4M, cache read 251.6M, cache write
  6.0M; subagents (25): output 1.9M, cache read 50.8M, cache write 7.5M;
- second lead, to 2026-11-12T20:40Z (spans compactions): output 1.0M, cache read 201.3M, cache write 2.6M; subagents
  (23): output 1.2M, cache read 46.0M, cache write 5.3M.

**Gates and interventions** (counted from both lead transcripts, from the start request on):
- `AskUserQuestion` calls: 8 (first lead 7: grill 4, gate 1, 🔐 T033 with the merge order, the fake-source design;
  second lead 1: F010 design, ruleset bypass, 🔐 T041).
- Gates, 18 in all:
  - gate 1;
  - 🔐 T033 and 🔐 T041 card approvals;
  - Stop gate `trust.py allow` in the user's terminal;
  - T041 past the round cap ("Evet, 4. tur");
  - 13 merges (#59–#71), each run by the user with `--match-head-commit`, 🔐 T033 and T041 among them.
- Interventions outside gates, 32 in all (2.5 per card; target ≤ 5):
  - grill answers: 4;
  - decisions the lead asked for: 4 (merge order, fake source K262, F010 design K278, ruleset);
  - card and session starts: 14 (13 implementer sessions and the second lead);
  - merge notes ("Merge ettim" and the like): 4, and "Evet, önce #61": 1;
  - a merge command run twice (#67, #70; the second run found it merged): 2;
  - user housekeeping in the terminal (`v0.6.3` tag, `git pull --ff-only`): 2;
  - "kontrol": 1.

Not counted: the start request, as in earlier closes.

**No single-session baseline** exists for this feature.

## Spec C takip turu ve 0.7.0 (closed 2026-11-17; SPEC `docs/delix/specs/C-board-visibility.md` rev 12–29, cards T043–T050, T042)

Sources: as for the first Spec C close (`STATE.json`, `gh pr view`, `message.usage` summed per assistant message).
This time entries are deduplicated by their `uuid`, because one card writer's transcript sits in two project folders
(the session changed worktree). Each session was matched to its card by the card id in its dispatch text; no
implementer or card writer session started subagents. The lead counts start after the first close
(2026-11-12T20:40Z), so nothing is counted twice.

Session cost in USD: not measured.

| card | tier | PR | fix rounds | PR open → merge | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|
| T045 review/close: unreviewed merged head | 2 | #72 | 0 | 33 min | 66K / 11.2M / 301K | wave 15 |
| T043 board: queue fields, lazy fetch | 2 | #73 | 0 | 21 min | 270K / 57.8M / 728K | wave 15 |
| T044 bash_gate ref and remote writes | 3 | #74 | 0 | 70 min | 131K / 21.9M / 393K | 🔐; card written by a Sonnet session after the architect call stopped twice in the model's safety filter (K299) |
| T047 bash_gate argv the way bash builds it | 3 | #75 | 3 | 3.8 h | 187K / 47.1M / 563K | 🔐; 4 review rounds, qa REJECT in round 1; the lead reproduced every Medium with real git and found the round 4 regression; `escalated`, the user accepted the head (K305) |
| T048 bash_gate one-pass parser | 3 | #76 | 0 | 11.2 h | 154K / 27.9M / 458K | 🔐; merged the next morning |
| T046 docs and site, delix-board 0.1.6 | 2 | #77 | 2 | 70.9 h | 341K / 83.9M / 1.3M | security FIX in rounds 1 and 2; round 2 found the R-P5 gap that became T049 (K313); the merge waited over the weekend |
| T049 bash_gate: git config read only as a read | 3 | #78 | 0 | 10.2 h | 76K / 17.8M / 370K | 🔐; security's Low (dashed name), reproduced by the lead, became T050 (K318) |
| T050 the dashed config name | 3 | #79 | 0 | 19 min | 76K / 18.3M / 350K | 🔐 |
| T042 release 0.7.0 | 3 | #81 | 0 | 16 min | 315K / 39.3M / 688K | 🔐; one P2 on the Known limits wording (K325) |

Implementers, 9 sessions: output 1.6M, cache read 325.3M, cache write 5.1M.

Card writers, 5 sessions (T044, T047, T048, T049, T042), plus the release session that asked one question and was
archived before writing a card: output 2.7M, cache read 331.5M, cache write 6.5M. The T048 card writer alone used
941K / 132.7M / 1.9M.

Lead sessions:
- first Spec C lead, after the first close (2026-11-13T12:55Z to 2026-11-17T18:14Z; side-session checks): output 90K,
  cache read 31.0M, cache write 2.1M;
- second Spec C lead, after the first close (to 2026-11-13T19:23Z): output 296K, cache read 79.6M, cache write 3.0M;
  subagents: output 100K, cache read 10.9M, cache write 337K;
- follow-up lead (grill, spec rev 12, T043–T047; 2026-11-12T20:52Z to 2026-11-13T19:22Z): output 1.6M, cache read
  314.2M, cache write 8.3M; subagents (20): output 1.7M, cache read 47.1M, cache write 6.7M;
- remaining-work lead (lead from 2026-11-13T18:14Z; T048, T046, T049, T050, T042 and this close; the whole transcript
  from 2026-11-12T20:00Z, which includes 40 minutes of first-round work on T032): output 1.7M, cache read 380.3M,
  cache write 7.1M; subagents (15): output 875K, cache read 32.5M, cache write 5.5M.

**Gates and interventions** (counted after the first close from the four lead transcripts, the release session and the
14 implementer and card writer transcripts; only card writers got user messages):
- `AskUserQuestion` calls: 7 (grill 4, the release version 1, which finished sessions to archive 2).
- Gates, 16 in all:
  - card approval for the dispatch of T043 and T045 ("Evet, dağıt", follow-up lead);
  - 🔐 card approvals: T044 (given in its card writer session), T047, T048 (with option B), T049, T050, T042;
  - 9 merges (#72–#79, #81), each run by the user with `--match-head-commit`.
- Interventions outside gates, 47 in all (5.2 per card; target ≤ 5, missed):
  - grill answers: 4;
  - decisions the lead asked for: 9 (release version, write the follow-up cards, write T044 with Sonnet, T046
    first, T049 after the release and then before it, T050 first, keep a session in the round, and "B" given first
    in the T048 card writer);
  - the T043/T045 dispatch approved a second time in the second lead: 1;
  - session starts the user clicked on a proposal card: 8 (the follow-up lead, the release session, T044 and T047
    implementers, T047, T048 and T049 card writers, the T048 implementer); starts the lead made on the user's own
    words are counted in those words;
  - the lead handover ("bu oturumu lead yapıp …") and "Evet, başlat": 2;
  - merge notes ("Evet, merge ettim"): 3;
  - one merge command run in two more sessions after it was merged (#75): 2;
  - status checks ("kontrol", "sırada ne var ?", "durum ne", `/side-sessions`, "devam"): 13;
  - housekeeping (archive answers, a reply and one request, one worktree removal): 5.

Not counted: the first close's cleanup (8 `git branch -D` / `git worktree remove` runs on 2026-11-12T20:52Z, in the
second lead), and this lead's first 6 messages (2026-11-12T20:00Z to 20:43Z, T032 and the first close).

**No single-session baseline** exists for this feature.

## Spec D: stale card marker, `delix.json` fails closed, real-path rules (closed 2026-11-20; SPEC `docs/delix/specs/D-stale-card-config.md`, cards T056–T058)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id,
then `uuid`). The lead is counted from the request ("Takip spec'i başlat", 2026-11-19T18:32Z) to this close; its
earlier transcript (Spec C follow-up, 0.7.1, 0.7.2) is not counted. Each implementer session was matched to its card
by the card id in its dispatch text; T057 and T058 ran in the same worktree directory, which the app reused. No
implementer session started subagents.

Session cost in USD: not measured.

| card | tier | PR | fix rounds | PR open → merge | implementer session | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|
| T057 docs, skills, site, CHANGELOG `## Unreleased` | 2 | #87 | 0 | 14.0 h | 16 min | 55K / 17.5M / 199K | byte for byte the lead's prototype; merged after T056 |
| T056 hooks: stale marker, `delix.json` fails closed, real path | 3 | #88 | 1 | 13.8 h | 71 min | 101K / 18.6M / 249K | 🔐; F1 Medium regression (deep symlink chain, exit 1) and F2 Low (case in the cwd part) fixed from the lead's prototype; merged the next morning |
| T058 release 0.7.3 | 3 | #89 | 0 | 27 min | 20 min | 34K / 7.9M / 133K | 🔐; six files byte for byte the lead's prototype |

Implementers, 3 sessions: output 190K, cache read 44.0M, cache write 581K.

Lead session (2026-11-19T18:32Z to this close; spec, dispatch, three reviews, one fix round, close): output 360K,
cache read 76.2M, cache write 947K; subagents (11: architect and security spec review, architect job B, qa and
security for T057, T056 rounds 1 and 2 and T058): output 386K, cache read 17.1M, cache write 1.5M.

**Gates and interventions** (counted from the lead transcript and the three implementer transcripts; the implementers
got no user message besides their dispatch):
- `AskUserQuestion` calls: 4 (grill 3: K344, K351, K355; gate 1 with the HTML decision page 1).
- Gates, 8 in all:
  - spec approval (gate 1);
  - 🔐 card approvals: T056, T058;
  - 🔐 merge approvals at gate 2: T056, T058;
  - 3 merges (#88, #87, #89), each run by the user with `--match-head-commit`.
- Interventions outside gates, 9 in all (3.0 per card; target ≤ 5, met):
  - the request ("Takip spec'i başlat"): 1;
  - grill answers: 3;
  - "Dispatch'e geç": 1;
  - session starts the user clicked on a proposal card: 4 (T057, T056 and T058 implementers; the Spec E follow-up
    lead, whose own messages belong to Spec E).

Not counted: "Kalan işler neler?" (2026-11-19T18:31Z, a question about the whole project before the request), and the
Spec E follow-up lead's transcript.

**No single-session baseline** exists for this feature.

## Spec E: the card worktree's `.git` in the write gate, Bash writes outside the worktree (closed 2026-11-20; SPEC `docs/delix/specs/E-gitdir-bash-outside.md`, cards T059–T061)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id,
then `uuid`). The lead is counted from the request (the brief from the Spec D lead, 2026-11-20T09:49Z) to this close.
Each implementer session was matched to its card by the card path in its dispatch text; T060 and T061 ran in the same
worktree directory, which the app reused. No implementer session started subagents.

Session cost in USD: not measured.

| card | tier | PR | fix rounds | PR open → merge | implementer session | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|
| T059 hooks: the write gate denies the worktree's own `.git` | 3 | #91 | 0 | 3.5 h | 26 min | 26K / 6.0M / 132K | 🔐; both files byte for byte the lead's prototype; merged before T060 |
| T060 docs: Bash write limits, REQ-3 text, CHANGELOG `## Unreleased` | 2 | #90 | 1 | 3.6 h | 26 min active (223 min span; 198 min idle before the fix round) | 79K / 23.1M / 422K | security Low (the installed copy was not named) fixed from the lead's prototype in one round (K368) |
| T061 release 0.7.4 | 3 | #92 | 0 | 9 min | 16 min | 54K / 11.0M / 177K | 🔐; six files byte for byte the lead's prototype |

Implementers, 3 sessions: output 160K, cache read 40.1M, cache write 731K.

Lead session (2026-11-20T09:49Z to this close; repro, grill, spec, dispatch, three reviews, one fix round, close):
output 314K, cache read 75.5M, cache write 1.0M; subagents (12: architect 3 for spec review, job B and the drift check;
qa 4 for T059, T060 rounds 1 and 2, T061; security 5 for the spec and the same four reviews): output 321K, cache read
12.9M, cache write 1.5M.

**Gates and interventions** (counted from the lead transcript and the three implementer transcripts; the implementers
got no user message besides their dispatch):
- `AskUserQuestion` calls: 6 (grill 2: K358, K359; gate 1; 🔐 T059; the T060 security Low; 🔐 T061).
- Gates, 8 in all:
  - spec approval (gate 1);
  - 🔐 card approvals: T059, T061;
  - 🔐 merge approvals at gate 2: T059 with T060 (one answer), T061;
  - 3 merges (#91, #90, #92), each run by the user with `--match-head-commit`.
- Interventions outside gates, 13 in all (4.3 per card; target ≤ 5, met):
  - the request (the Spec D lead's brief) and "Kapandı, başla": 2;
  - grill answers: 2;
  - "Kapanınca devam et", "İkisini başlat", "Sen başlat", "kontrol", "Evet, kapanışa geç": 5;
  - the T060 security Low decision ("Şimdi düzelt"): 1;
  - session starts the user clicked on a proposal card: 3 (T059, T060 and T061 implementers).
- Not counted above: 6 post-merge release commands the user ran in the lead session (the `v0.7.4` tag 1,
  `claude plugin marketplace update` 2, `claude plugin update` 3, two of them repeats). With them: 19, 6.3 per card.
  In Spec D the tag ran outside the session, so 13 is the comparable number.

Not counted: the two context summaries and the task notifications (system messages).

**No single-session baseline** exists for this feature.

## Spec F: feedback intake decision record (closed 2026-12-01; SPEC `docs/delix/specs/F-intake-decisions.md`, cards T065–T068)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id,
then `uuid`). The lead ran in three sessions in a row, each started from the one before: the grill, spec and wave 34
(from the Spec D lead's brief, 2026-11-20T21:07Z); wave 35, the seed and its decisions (from 2026-11-21T11:03Z); T068
and this close (from 2026-11-22T14:40Z). Each lead transcript is counted whole; the first two also hold a few turns
after their hand-over (side-session notices, the start of the I002 lead, T064 coordination). The transcripts of the
T065, T066 and T067 implementer sessions are no longer on disk, so their tokens and session lengths are not measured;
their dispatch and PR times come from `STATE.json` and `gh`.

Session cost in USD: not measured.

| card | tier | PR | fix rounds | dispatch → PR open | PR open → merge | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|
| T065 `scripts/intake.py` checker | 2 | #95 | 1 | 23 min | 41 min | not measured | security FIX (Low, raised to P1 by the lead, K433); round 2 CLEAN |
| T066 intake entry points (skills) | 2 | #94 | 0 | 13 min | 51 min | not measured | |
| T067 docs: README, site, CHANGELOG | 2 | #96 | 0 | 12 min | 3.0 h | not measured | seven files byte for byte the lead's prototype |
| T068 release 0.8.0 | 3 | #104 | 0 | 29 min | 23 min | 48K / 12.2M / 172K | 🔐; eight files byte for byte the lead's prototype; session 44 min |

T068 waited 6.9 days between its 🔐 approval (2026-11-24T20:47Z) and the session start (2026-12-01T19:53Z); that wait is
not in the table. Its first full test run overlapped the Stop gate and other sessions' tests, and three timing tests
failed under that load (intake I050).

Implementers, 1 session measured: output 48K, cache read 12.2M, cache write 172K.

Lead sessions, 3: output 551K, cache read 138.5M, cache write 4.05M; subagents (16: architect for the spec reviews, the
cards and the drift check; qa and security for the spec and the four PRs): output 417K, cache read 19.0M, cache write
1.79M.

**Gates and interventions** (counted from the three lead transcripts and the T068 implementer transcript; the T068
implementer got no user message besides its dispatch):
- `AskUserQuestion` calls: 4 (grill 3: K400, K401, K402; gate 1).
- Gates, 6 in all:
  - spec approval (gate 1);
  - 🔐 card approval: T068 ("Evet, T068", with the marketplace sentence);
  - 4 merges (#94, #95, #96, #104), each run by the user with `--match-head-commit`; the #104 merge was also the
    🔐 gate 2 answer.
- Interventions outside gates, 19 in all (4.75 per card; target ≤ 5, met):
  - the request (the Spec D lead's brief): 1;
  - grill answers: 3;
  - "Evet, dispatch" and one status question: 2;
  - the seed decisions the spec asks of the maintainer ("accept I002", "accept I032"): 2;
  - scope and order decisions ("Evet, T068'e ekle" K437, "Evet, T064'ü bekle" K438, "Tamam, T064 birleşince haber
    ver", "Evet, devam ettir"): 4;
  - "Başlattım": 1;
  - session starts the user clicked on a proposal card: 6 (T065, T066, T067 and T068 implementers; the wave 35 lead;
    the T068 lead).
- Not counted: the I002 lead's card (I002 is not Spec F work); the `v0.8.0` tag and plugin update, which had not run
  at this close; context summaries, task notifications and side-session notices (system messages).

**Decision table vs maintainer (K411).** Seed round (2026-11-21): of the two items the maintainer decided, one followed
the table (I032, `accept`) and one did not (I002: table `defer` at one event, maintainer `accept`). From the seed to
this close, 6 consents: 4 followed the table (I032; I034 `duplicate`; I041 `accept`; I002 again at its second event,
when the table also gave `accept`) and 2 did not (I002 at the seed; I035: table `duplicate` through `covered_by`,
maintainer `accept`). Both times the maintainer chose more work than the table; the table never asked for work the
maintainer refused. The thresholds stay as they are (K411).

**No single-session baseline** exists for this feature.

## Spec H: local gate, other sessions' runs and GitHub CI in delix-board (closed 2026-12-02; SPEC `docs/delix/specs/H-board-ci-status.md` rev 4, cards T074–T076, T078)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id,
then `uuid`), subagents from each session's `subagents/` folder. The lead ran in five sessions, each counted whole: the
first lead (request 2026-12-01T18:15Z: grill, spec rev 1–3, T074, both M1 runs, T075 dispatch and merge), the rev 4
lead (grill, spec rev 4, T076, the T075 card lead's start), the T075 card lead (card, 🔐, review), the release lead
(T078, the real-channel checks) and a second release lead that two proposal cards started for the same work and the
maintainer stopped after 6 minutes. The three M1 helper sessions are counted apart. This close session is not in the
lead totals; to this write it used output 81K, cache read 19.5M, cache write 283K, and one architect subagent (the
drift check) output 35K, cache read 3.1M, cache write 178K.

Session cost in USD: not measured.

| card | tier | PR | fix rounds | dispatch → PR open | PR open → merge | implementer session span | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|---|
| T074 local gate line (`gate.ts`) | 2 | #103 | 1 | 36 min | 38 min | 70 min | 96K / 16.9M / 261K | round 1 closed a quadratic header search the lead measured from a security note (K518); the P2 became intake I046 |
| T076 other sessions' runs (`share.ts`) | 2 | #107 | 1 | 19 min | 48 min | 60 min | 94K / 24.5M / 292K | security Low (a store sentence from the card text, wider than the code), fixed doc-only from the lead's prototype |
| T075 GitHub CI line (`ci.ts`) | 3 | #109 | 0 | 24 min | 26 min | 31 min | 75K / 21.0M / 261K | 🔐; 13 of 14 files byte for byte the lead's prototype (the 14th followed a stale prefix in the card, lead error) |
| T078 release delix-board 0.2.0 | 3 | #110 | 0 | 10 min | 32 min | 40 min | 23K / 5.5M / 122K | 🔐; four files byte for byte the lead's prototype; merged before the desktop CI line was seen (K569) |

From the request to the last merge: 24.1 h (2026-12-01T18:15Z to 2026-12-02T18:20Z, a night included). The spans
include the Stop gate's test runs.

Implementers, 4 sessions: output 288K, cache read 67.9M, cache write 937K. M1 helpers, 3 sessions: output 3K, cache
read 1.4M, cache write 296K.

Lead sessions, 5: output 937K, cache read 233.2M, cache write 3.83M; subagents (25: architect 6, qa 6, security 8,
general-purpose 4, claude-code-guide 1): output 910K, cache read 48.4M, cache write 3.69M. The first lead, the rev 4 lead
and the T075 card lead were each compacted twice, the release lead once.

**Gates and interventions** (counted from the five lead transcripts, the three M1 helpers, the four implementers and
this close; the implementers got no user message besides their dispatch):
- `AskUserQuestion` calls: 27 (grill 8; gate 1 ×2; 🔐 ×2; M1 observations 9; scope and order 4; close 2).
- Gates, 8 in all:
  - spec approvals (gate 1): rev 2, rev 4;
  - 🔐 card approvals: T075, T078;
  - 4 merges (#103, #107, #109, #110), each run by the user with `--match-head-commit`; the #109 and #110 merges were
    also the 🔐 gate 2 answers.
- Interventions outside gates, 57 in all (14.25 per card; target ≤ 5, not met):
  - the request and the option choice: 2;
  - grill answers: 8 (rev 1: 4, rev 4: 4);
  - scope, order and fix decisions (K511 CHANGELOG, "T075'e kat", the T076 fix round, wait for #108 twice, K563): 6;
  - intake decisions ("accept I052"; I046 in the T078 🔐 answer): 2;
  - M1, both runs (2 starts, 9 answers, a typed observation, a command in the helper, a helper question, an archive): 15;
  - real-channel steps of the release card ("Açtım", "Görünüyor"): 2;
  - session starts: 5 proposal cards clicked (T074 and T078 implementers, rev 4 lead, release lead, this close) and 5
    typed ("Evet, başlat", "T075 uygulayıcı oturumunu başlat", "T076 oturumunu aç", "T075'i yeni oturumda aç",
    "Başlattım"): 10;
  - the duplicate release lead (its card clicked, its question answered, "Öteki lead sürdürsün"): 3;
  - flow nudges ("kontrol", "T076 bitince incelemeyi başlat", "Kapanış oturumu sürsün"): 3;
  - archive and cleanup requests: 4;
  - this close (archive, I053 and lessons in one answer; I055–I057 in another): 2.
  Without M1 and the real-channel steps (measurements the spec asked for): 40, 10 per card, still above the target.
- Not counted: the #107 merge command run twice more after it had merged, two cleanup commands (T076 worktree and
  branch) and the two post-merge plugin update commands; context summaries, task notifications and side-session notices
  (system messages).

**Decision table vs maintainer (K411).** Eight intake items came from Spec H: I051 and I054 `defer` by the table; I052,
I053, I055, I056 and I057 `accept`, as the table said; I046 `accept` by the maintainer where the table said
`needs-info`. The maintainer again chose more work than the table once and never less.

**No single-session baseline** exists for this feature.

## Spec I: single lead session (closed 2026-12-03; SPEC `docs/delix/specs/I-single-lead.md` rev 3, cards T085–T089)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id,
then `uuid`), subagents from the session's `subagents/` folder. One lead session ran everything (request
2026-12-02T16:43Z: grill, spec, cards, dispatch, reviews, gate 2, this close). It also dispatched and reviewed T090 (not
a Spec I card), which is in the lead totals.

Session cost in USD: not measured.

| card | tier | PR | fix rounds | dispatch → PR open | PR open → merge | implementer session span | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|---|
| T085 `scripts/lead.py` | 2 | #114 | 0 | 26 min | 23 min | 35 min | 70K / 11.6M / 175K | one security Low, not fixed in the card (K418) |
| T086 board Lead line | 2 | #112 | 0 | 21 min | 23 min | 31 min | 29K / 6.9M / 129K | |
| T087 `fix`/`add` label and approval package | 2 | #111 | 0 | 17 min | 23 min | 26 min | 26K / 5.5M / 125K | |
| T088 skill texts: the single-lead flow | 2 | #115 | 0 | 20 min | 13.2 h (night) | 28 min | 48K / 9.8M / 153K | one security Low, not fixed in the card (K418) |
| T089 `/delixcrew:lead`, README, site | 2 | #116 | 0 | 25 min | 13.1 h (night) | 33 min | 38K / 10.4M / 145K | |

From the request to the last merge: 15.3 h (2026-12-02T16:43Z to 2026-12-03T08:02Z, a night included).

Implementers, 5 sessions: output 211K, cache read 44.2M, cache write 727K. T090's implementer, apart: output 40K, cache
read 8.7M, cache write 144K, session span 20 min.

Lead session, to this write: output 348K, cache read 66.8M, cache write 985K, compacted twice; subagents (17: qa 6,
security 6, architect 3, general-purpose 2): output 257K, cache read 12.8M, cache write 1.49M (the drift check of
this close included).

**Gates and interventions** (counted from the lead transcript; the implementers got no user message besides their
dispatch):
- `AskUserQuestion` calls: 1 (gate 1).
- Gates, 7: the spec (gate 1), the cards with the push and the first three sessions (one answer), 5 merges (#111, #112,
  #114, #115, #116), each run by the user with `--match-head-commit`.
- Interventions outside gates, 12 in all (2.4 per card; target ≤ 5, met):
  - the request and the added REQ-8: 2;
  - the understanding check and six grill answers: 7;
  - the REQ-8 approval package, used on its own spec: 1;
  - "Burada devam" after a compaction, and "kontrol" during the GitHub Actions outage: 2.
- Not counted: T090's session start and its merge; context summaries, task notifications and side-session notices.

**Compared with Spec H:** 2.4 interventions per card against 14.25, and one lead session against five. Spec H also had two
measurement runs the spec asked for, so the difference is not only the single lead. No fix round in five cards.

**Measurements of the spec:** M1 measured (accepted twice in the turn after a gate 2 answer); M2 measured (after the
archive the local branch, the remote branch, the transcript and the worktree directory stay; the app gives archived
worktree directories to new sessions); M3 (a pinned lead is kept out of automatic archiving) not measured: only the
app's own tool text says so.

**No single-session baseline** exists for this feature.

## Spec J: terminal and IDE card launch (closed 2026-12-19; SPEC `docs/delix/specs/J-terminal-card-launch.md` rev 7, cards T097, T098, T100; with T101 for I050)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id,
then `uuid`), subagents from each session's `subagents/` folder. Three lead sessions: the spec session (request,
grill, spec, gate 1; 2026-12-18 08:03-09:15Z), the board lead that dispatched and reviewed wave 59 while it also ran
§31 (T096, T099), and the close lead (measurements, wave 60, this close). T101 (intake I050) is not a Spec J card;
it came from the same close and is in the tables.

Session cost in USD: not measured. The M4 measurement's two `claude -p` runs reported 0.02178 USD (API equivalent).

| card | tier | PR | review rounds (fix rounds) | dispatch → PR open | PR open → merge | implementer session span | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|---|
| T097 `scripts/run_card.py` | 2 | #126 | 3 (2) | 20 min | 6.4 h | 6.2 h | 119K / 24.7M / 314K | three security Lows; two fixed in the card (K717, K721), the third accepted at the round cap (K723) and fixed by T100 |
| T098 skills, READMEs, site | 2 | #128 | 2 (1) | 41 min | 6.1 h | 5.6 h | 72K / 17.1M / 267K | one security Low fixed in the card (K720) |
| T100 result read-back | 2 | #129 | 1 (0) | 15 min | 1.3 h | 1.1 h | 33K / 8.3M / 143K | Stop gate run 1 hit its 540 s limit under load, run 2 green |
| T101 timing baseline (I050) | 2 | #130 | 2 (1) | 59 min | 1.6 h | 2.0 h | 45K / 10.7M / 197K | lead P1 from a security note (K741); one qa P2 to intake (I076) |

From the request to the last merge: 29.7 h (2026-12-18T08:03Z to 2026-12-19T13:43Z, a night included).

Implementers, 4 sessions: output 269K, cache read 60.8M, cache write 921K.

Leads:
- spec session: output 95K, cache read 15.9M, cache write 235K; 1 subagent: output 33K, cache read 2.1M, cache write 103K;
- board lead (whole session, §31 included): output 440K, cache read 116.5M, cache write 2.56M; 21 subagents: output
  509K, cache read 42.9M, cache write 3.13M;
- close lead, to this write: output 236K, cache read 57.2M, cache write 755K, compacted once; 9 subagents before the
  drift check: output 245K, cache read 18.9M, cache write 1.46M.
- Measurement runs M2 and M3 (three Haiku lead sessions): under 1K output each.

**Gates and interventions** (counted from the three lead transcripts: every `AskUserQuestion` question and every typed
user message; the board lead's 29 questions split by their text: 14 Spec J, 13 §31, 2 shared):
- Gates, 6: Spec J gate 1; merges #126 and #128; wave 60 gate 1 (with its push, one answer); merges #129 and #130.
  Every merge ran with `--match-head-commit` on the reviewed head.
- Interventions outside gates, 36 in all (9.0 per card; target ≤ 5, not met):
  - push approvals, which this repository asks one by one: 10;
  - session archives: 3;
  - grill answers: 6; approval packages (`add`): 2;
  - security Low and finding decisions: 5 (T097 three times, T098, T101);
  - intake decisions: 2 (I073, I050);
  - close decisions (measurements, M1, follow-up cards, their size and tier, the I050 method): 6;
  - card sessions started by a click: 2.
- Without the push and archive approvals: 23, 5.75 per card.
- Not counted: the two shared board-lead questions and one typed "Başlat" there; three messages in T097's session that
  ask for the Stop gate result (their sender is not recorded there); briefs from one session to another; context
  summaries, task notifications and side-session notices.

**Compared with Spec I:** 9.0 interventions per card against 2.4. Spec I asked one push answer with each gate; here
pushes were asked one by one (10), and three security Lows on T097 took a decision each.

**Measurements of the spec:** M2 and M3 measured (plain terminal CLI wakes the lead when the card ends; closing the
terminal or SIGTERM ends the card run and frees the lock); M4 measured with a side finding (I074); M1 (IDE extension)
not measured, with the maintainer (K724). Linux not measured.

**No single-session baseline** exists for this feature.

## Spec K: session scope in delix-board (closed 2026-12-19; SPEC `docs/delix/specs/K-board-session-scope.md` rev 2, cards T104, T105)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id,
then `uuid`), subagents from the session's `subagents/` folder. One lead session (VS Code extension, terminal path:
request, grill, spec, dispatch, review, both merges, the plugin update and this close). T104 ran as two `claude -p`
runs (`run_card.py`, round 0 ended NEEDS_CONTEXT, then a continuation); T105 (Tier 3) ran in an interactive session
the maintainer opened.

Session cost in USD: T104 4.15 (2.74 + 1.41, the `cost_usd` of the two runs; 46 + 28 turns, 373 s + 613 s);
T105 not measured; lead not measured.

| card | tier | PR | review rounds (fix rounds) | dispatch → PR open | PR open → merge | implementer session span | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|---|
| T104 session scope | 2 | #133 | 1 (0) | 20 min | 23 min | 16 min (two runs) | 44K / 7.1M / 229K | round 0 NEEDS_CONTEXT (K761); the Stop gate skipped the continuation (F087, I094), the lead ran the full suite: 32/32, 422 s |
| T105 delix-board 0.3.0 | 3 🔐 | #134 | 1 (0) | 8 min | 8 min | 22 min | 13K / 2.3M / 83K | diff equal to the lead prototype; Stop gate green |

From the request to the last merge: 2.2 h (2026-12-19T15:49Z to 17:59Z).

Lead, to this write: output 129K, cache read 44.7M, cache write 679K, compacted once; 8 subagents: output 70K, cache
read 5.6M, cache write 543K (drift check included).

**Gates and interventions** (counted from the lead transcript: 12 `AskUserQuestion` questions and 13 typed user
messages, two of them queued while a turn ran):
- Gates, 5: Spec K gate 1; merge #133; T105 card approval with its 🔐 line; the 🔐 security approval at review; merge
  #134. Both merges ran with `--match-head-commit` on the reviewed head.
- Interventions outside gates, 19 in all (9.5 per card; target ≤ 5, not met):
  - push approvals: 6 (5 typed, 1 question);
  - status questions ("ne durumda?"): 4;
  - size and tier, grill answers: 3;
  - card launch decisions (how to open T104, its restart, "I opened T105"): 3;
  - version number: 1; version card request: 1; close request: 1.
- Without the push approvals and status questions: 9, 4.5 per card.
- Not counted: the opening request; the plugin update on the Mac (asked in the same message as a push); two
  browser-tool notices the host injected as user turns.

**Compared with Spec J:** 9.5 interventions per card against 9.0; without pushes and status questions 4.5 against
5.75. Two cards make the per-card numbers coarse.

**No single-session baseline** exists for this feature.

## Spec L: contrarian look, architect job E (closed 2026-12-26; SPEC `docs/delix/specs/L-contrarian-review.md` rev 4, cards T107, T108)

Sources: `STATE.json`, `gh pr view`, and `message.usage` summed once per assistant message (deduplicated by message id),
subagents from the session's `subagents/` folder. One lead session in Claude Desktop (request, grill, spec, dispatch,
both reviews and merges, this close); both cards ran in desktop card sessions. The version card (T109, 0.10.0) ran under
another session and is not counted here.

Session cost in USD: not measured.

| card | tier | PR | review rounds (fix rounds) | dispatch → PR open | PR open → merge | implementer session span | implementer tokens (out / cache read / cache write) | note |
|---|---|---|---|---|---|---|---|---|
| T107 job E, template, call points | 2 | #136 | 1 (0) | 10 min | 20 min | 18 min | 24K / 5.4M / 199K | rewritten to spec rev 4 before dispatch |
| T108 fixes to job E | 2 | #137 | 3 (2) | 9 min | 68 min | 69 min (three rounds) | 31K / 11.0M / 157K | qa ACCEPT in all three rounds; both fix rounds came from security |

From the request to the last merge: 3.7 h (2026-12-20T11:11Z to 14:53Z).

Lead, to this write: output 409K, cache read 77.7M, cache write 1.7M, compacted three times; 14 subagents: output 241K,
cache read 8.7M, cache write 1.4M (drift check included, this closing's job E call not).

**Gates and interventions** (counted from the lead, card and separate contrarian session transcripts):
- Gates, 4: Spec L gate 1 for rev 3 and again for rev 4; merge #136; merge #137. Both merges ran with
  `--match-head-commit` on the reviewed head.
- Interventions outside gates, 18 in all (9.0 per card; target ≤ 5, not met):
  - layers and form, size and tier, grill answers: 5;
  - name: 1; push, lead takeover and dispatch: 1; aligning job E with the premortem form: 1;
  - card sessions started: 2; permission to archive a card session: 1;
  - trying the separate session, opening T108: 2;
  - messages typed in the card and the separate session: 2;
  - close: 3 (the request, `/reload-plugins` after the plugin moved, a status question).
- Not counted: the opening request; two answers about the maintainer's personal layer outside this repository; the
  answers to this closing's own questions.

contrarian: 1 calls, PROCEED 0 · FILL GAPS 1 · STOP 0, filled 3/3

**Compared with Spec K:** 9.0 interventions per card against 9.5. Two cards make the per-card numbers coarse.

**No single-session baseline** exists for this feature.
