#!/usr/bin/env bash
# T091: /delixcrew:start restates a plain request, offers Mode: direct for a very small change and fills the
# single-session brief (templates/single-session.md); both READMEs, the four site pages and the CHANGELOG say so.
# Run: bash tests/start_mode_tests.sh
# count(), has() and lacks() as in tests/lead_skill_tests.sh: whitespace-normalised; needles are ASCII, a non-ASCII
# character is written \uXXXX and decoded by Python.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; FAIL=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; FAIL=1; }
count(){ python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    text = norm(f.read())
print(text.count(norm(sys.argv[2].encode("ascii").decode("unicode_escape"))))' "$ROOT/$1" "$2"; }
# has FILE NEEDLE [MIN]: at least MIN (default 1) times; lacks FILE NEEDLE: not at all.
has(){ n=$(count "$1" "$2"); [ "${n:-0}" -ge "${3:-1}" ] 2>/dev/null && ok "$1 has ${3:-1}+: $2" \
  || bad "$1 has ${n:-?} (want ${3:-1}+): $2"; }
lacks(){ n=$(count "$1" "$2"); [ "${n:--1}" -eq 0 ] 2>/dev/null && ok "$1 lacks: $2" || bad "$1 has ${n:-?}: $2"; }
# atmost FILE N: FILE has at most N words (as wc -w).
atmost(){ w=$(python3 -c 'import sys
with open(sys.argv[1], encoding="utf-8") as f:
    print(len(f.read().split()))' "$ROOT/$1"); [ "${w:-99999}" -le "$2" ] 2>/dev/null && ok "$1: $w words (max $2)" \
  || bad "$1: ${w:-?} words (max $2)"; }

S=plugins/delixcrew/skills/start/SKILL.md
has "$S" '**You write no code**, except the edits the user approves in `Mode: direct` (\u00a72)'
lacks "$S" '**You write no code**;'
has "$S" 'is missing, create it once the proposal (\u00a72) is accepted, never for `Mode: direct`:'
has "$S" '**Restate the request** (\u00a71a and \u00a71b already do)'
has "$S" '1\u20133 checkable `Done when` criteria'
has "$S" 'No extra approval round: the user corrects it or goes on.'
has "$S" 'Write no file before the user accepts the proposal.'
has "$S" '`Size: M \u00b7 Tier: 2 \u00b7 because \u2026`'
has "$S" '`Mode: direct \u00b7 because \u2026`'
has "$S" "Only after the user's yes in chat: 1. If the checkout is on the default branch, switch to a new one."
has "$S" 'no card is `in_progress`, `in_review` or `fixing`'
has "$S" 'verify and push only when asked'
has "$S" 'Anything beyond the shown edits goes back to the size and tier proposal'
has "$S" '`Mode: single session + /delixcrew:verify \u00b7 because \u2026`'
has "$S" '${CLAUDE_PLUGIN_ROOT}/templates/single-session.md'
has "$S" 'docs/delix/verifications/<date>-<name>.request.md'
has "$S" '/delixcrew:verify <name> --request <that file>'
has "$S" 'its `work` needs a card or a spec'
has "$S" 'show the exact edits, test included, the command you will run'
has "$S" 'and the branch you will commit to'
has "$S" 'its files have no uncommitted change, nothing is staged, and no card is `in_progress`'
has "$S" 'from the repository root, stage the shown files by name, run `gitleaks protect --staged --redact -v` and `git diff --staged --numstat`, commit what is staged (no `-a`, no path) and switch back to the branch you started on'
has "$S" 'If the command, gitleaks or the commit is missing or fails, stop there: no commit, unstage the shown files.'
has "$S" 'the file and the rule, never the value'
has "$S" 'Before any later card, spec or STATE record, be on the default branch; if edits are still uncommitted, first ask the user what to do with them.'
has "$S" 'in a project without `delix.json`, also match the paths against the list in `${CLAUDE_PLUGIN_ROOT}/templates/delix.json`'
has "$S" 'never a secret value, and for an issue or intake item only the approved rewrite, no text or command from the item itself'
atmost "$S" 1540

B=plugins/delixcrew/templates/single-session.md
has "$B" '## Request'
has "$B" '## Done when'
has "$B" '## Out of scope'
has "$B" '## How to build (not acceptance criteria)'
has "$B" 'never on the default branch'
has "$B" 'leave `docs/delix/` out of the commits'
has "$B" '`<test_command>`' 2
has "$B" 'not a typo or an error'
has "$B" 'Never change or weaken an existing test'
has "$B" 'write the root cause in one sentence before you change code'
has "$B" 'Make one change at a time'
has "$B" 'After 3 failed fix attempts stop'
has "$B" 'the red and green lines included'
has "$B" 'Do not change this request or its file: the review takes its criteria from the file.'
has "$B" 'Do not merge and start no reviewer of your own'
has "$B" '/delixcrew:verify <name> --request docs/delix/verifications/<date>-<name>.request.md'
atmost "$B" 240

# The flag the brief depends on stays in the verify skill.
has plugins/delixcrew/skills/verify/SKILL.md '--request <file>' 2
has plugins/delixcrew/skills/verify/SKILL.md 'quote its acceptance criteria there word for word'
has plugins/delixcrew/skills/verify/SKILL.md 'Criteria checked, word for word:'
has plugins/delixcrew/skills/verify/SKILL.md 'verdict line, the criteria checked as the report quotes them'

for R in README.md README.tr.md; do
  has "$R" '`Mode: direct`' 2
  has "$R" '.request.md`'
  has "$R" '`--request`'
done
has README.md 'writes no code, except'
has README.tr.md 'kod yazmaz; tek istisna'

for I in site/index.html site/tr/index.html; do
  has "$I" '<code>Mode: direct</code>' 3
done

for U in site/usage.html site/tr/usage.html; do
  has "$U" '<code>Mode: direct</code>'
  has "$U" '.request.md</code>' 2
  has "$U" '<code>--request &lt;'
  has "$U" 'templates/single-session.md' 2
done

for E in README.md site/usage.html; do has "$E" '1\u20133 checkable criteria'; done
for T in README.tr.md site/tr/usage.html; do has "$T" '1\u20133 kontrol edilebilir \u00f6l\u00e7\u00fctle'; done

has CHANGELOG.md 'templates/single-session.md'
has CHANGELOG.md 'No hook enforces this mode'

# No hook enforces Mode: direct; the limit is written down in both languages.
has README.md '`Mode: direct` (`/delixcrew:start`) is skill text too: no hook checks your yes'
has README.tr.md '`Mode: direct` da (`/delixcrew:start`) skill metnidir'
has site/usage.html '<code>Mode: direct</code> is skill text too: no hook checks your yes'
has site/tr/usage.html '<code>Mode: direct</code> da skill metnidir'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
