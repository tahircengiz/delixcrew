#!/usr/bin/env bash
# A project's own verify-app skill: when the implementer follows it, what the card says about it (App flow), what qa
# looks for in .delix/evidence/app.md, how it differs from /delixcrew:verify, and that no hook runs it.
# Run: bash tests/verify_app_tests.sh
# has() matches whitespace-normalised (every run of spaces and newlines counts as one space), so wrapping does not matter.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; P=plugins/delixcrew; FAIL=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; FAIL=1; }
has(){ if python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    sys.exit(0 if norm(sys.argv[2]) in norm(f.read()) else 1)' "$ROOT/$1" "$2"
  then ok "$1 has: $2"; else bad "$1 lacks: $2"; fi; }
IMPL=$P/skills/implement/SKILL.md; ARCH=$P/agents/architect.md; QA=$P/agents/qa.md; CARD=$P/templates/task-card.md
REVIEW=$P/skills/review/SKILL.md; VERIFY=$P/skills/verify/SKILL.md

# one condition, the same words for the implementer, the card author and qa
for F in "$IMPL" "$ARCH" "$QA"; do has "$F" 'changes running behaviour or the `verify-app` skill itself (docs, tests or CI alone do not count)'; done
for F in "$IMPL" "$ARCH" "$REVIEW"; do has "$F" '`.claude/skills/verify-app/SKILL.md`'; done
for F in "$IMPL" "$ARCH" "$QA" "$CARD"; do has "$F" '**App flow'; done
for F in "$IMPL" "$QA"; do has "$F" '(no flow or `none` there: for the'; done
for F in "$IMPL" "$QA" "$REVIEW"; do has "$F" '`.delix/evidence/app.md`'; done

# implement: skipped without the skill, today's screenshot rule stays, limits of a try, an untried step is not a pass
has "$IMPL" 'Otherwise skip this step'
has "$IMPL" 'For ui-ux / template changes a screenshot or Playwright evidence is mandatory (`.delix/evidence/`).'
has "$IMPL" 'Run its commands as written, only on 127.0.0.1 and with synthetic data'
has "$IMPL" 'may hold a live address: do not start the app'
has "$IMPL" 'One try at a time'
has "$IMPL" '`git status --short`'
has "$IMPL" '`not tried: <why>`'
has "$IMPL" 'never as passed'
# the times come from the clock: the first real card wrote a guessed duration, almost twice the measured one
has "$IMPL" 'the output of `date` from just before the app starts and from just after it is shut down (never an estimated duration)'

# card: a flow or a reason
has "$CARD" '`none: <why>`'
has "$ARCH" '`none: <why>`'
has "$ARCH" 'a double click (count the records), a session that expires before the save and the screen before and after a reload'

# qa: reads the evidence, stays read-only, writes a finding when it is missing or does not cover the flow
has "$QA" 'tools: Read, Grep, Glob'
has "$QA" 'you do not run the app'
has "$QA" 'A missing file or step, or a result other than the card expects, is **P1**'
has "$QA" '`not tried: <why>` is never a pass'
# a copy in another worktree is not this card's evidence: qa once found one through an absolute path in a test output
has "$QA" 'Read it only at the path the lead gave: when it is not there, it is missing. Do not look for a copy in another folder or worktree, or at an absolute path that other evidence names'
has "$REVIEW" 'even when the file is missing'

has "$VERIFY" 'the project'"'"'s own `verify-app` skill'

# no hook opens the app: a browser at every stop is slow and a passing fault would lock the session
if grep -rqF 'verify-app' "$ROOT/$P/hooks" "$ROOT/$P/scripts"; then bad "hooks or scripts name verify-app"
else ok "hooks and scripts do not name verify-app"; fi

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
