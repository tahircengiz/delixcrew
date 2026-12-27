#!/usr/bin/env bash
# T115: a card's failing test is a commit of its own, before the implementation. implement and the card template say it,
# the report has a line for the red run, the lead writes the commit list and qa reads it.
# Run: bash tests/red_commit_tests.sh
# has() matches whitespace-normalised (every run of spaces and newlines counts as one space), so wrapping does not matter.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; P=plugins/delixcrew; FAIL=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; FAIL=1; }
has(){ if python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    sys.exit(0 if norm(sys.argv[2]) in norm(f.read()) else 1)' "$ROOT/$1" "$2"
  then ok "$1 has: $2"; else bad "$1 lacks: $2"; fi; }
IMPL=$P/skills/implement/SKILL.md; REVIEW=$P/skills/review/SKILL.md; QA=$P/agents/qa.md
ARCH=$P/agents/architect.md; CARD=$P/templates/task-card.md; REPORT=$P/templates/report.md

# implement: the test commit, who skips it, no stop or push on red, fix rounds, no way around a commit hook
has "$IMPL" 'commit these tests alone, before any implementation, as `T<nnn>: test <what>`'
has "$IMPL" '(docs, CI or release only, a refactor, or tests for behaviour that already exists) skips this and writes `none: <why>`'
has "$IMPL" 'Do not end the turn or push while the tests are red, except to stop with `NEEDS_CONTEXT` or `BLOCKED`'
has "$IMPL" 'In a fix round, a finding that needs a new test gets its own test commit before the fix'
has "$IMPL" 'never use `--no-verify`'
has "$IMPL" 'never rewrite commits to make the order look right'

# card, architect and report say the same
has "$CARD" 'see **red**; commit it alone: `T<nnn>: test <what>`'
has "$ARCH" '(failing test → red → test commit → implement → green → commit)'
has "$REPORT" '- Red commit `<sha7>`: `<test command>` → `<failing lines>` (or `none: <why>`)'

# review: the list from the reviewed SHA, the path for qa, when and how the lead sees red, a green run is a finding
has "$REVIEW" "git log --reverse --no-renames --name-status --format='commit %H %s' <default_branch>..<sha> > .delix/commits.txt"
has "$REVIEW" 'Also the path of `.delix/commits.txt` when step 1 wrote it'
has "$REVIEW" 'only for the tests this round added (none added: skip)'
has "$REVIEW" '`git archive <base>` and over it `git archive <sha> <test files and their fixtures>`'
has "$REVIEW" 'All green: the tests do not prove the change'

# qa: reads the list, a wrong order alone is P2, weakening stays P0, still read-only
has "$QA" 'tools: Read, Grep, Glob'
has "$QA" 'the commit list `.delix/commits.txt`'
has "$QA" '**Red commit** (only when the lead names `.delix/commits.txt`)'
has "$QA" 'is **P2**, never more for the order alone'
has "$QA" 'weakened there is item 2, **P0**'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
