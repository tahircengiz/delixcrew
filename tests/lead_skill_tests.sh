#!/usr/bin/env bash
# T089, Spec I REQ-2, REQ-6: the /delixcrew:lead skill (show, takeover, forced takeover only after the user names the
# open cards, pin on exit 0, terminal skip) and its documentation in both READMEs and the four site pages.
# Run: bash tests/lead_skill_tests.sh
# has() matches whitespace-normalised (every run of spaces and newlines counts as one space), so wrapping does not
# matter. Needles are ASCII; a non-ASCII character is written \uXXXX and decoded by Python.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"; FAIL=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; FAIL=1; }
# count FILE NEEDLE: prints how often NEEDLE occurs in FILE (repo-relative), both whitespace-normalised.
count(){ python3 -c 'import re, sys
norm = lambda s: re.sub(r"\s+", " ", s)
with open(sys.argv[1], encoding="utf-8") as f:
    text = norm(f.read())
print(text.count(norm(sys.argv[2].encode("ascii").decode("unicode_escape"))))' "$ROOT/$1" "$2"; }
# has FILE NEEDLE [MIN]: NEEDLE occurs at least MIN (default 1) times; lacks FILE NEEDLE: it does not occur.
has(){ n=$(count "$1" "$2"); [ "${n:-0}" -ge "${3:-1}" ] 2>/dev/null && ok "$1 has ${3:-1}+: $2" \
  || bad "$1 has ${n:-?} (want ${3:-1}+): $2"; }
lacks(){ n=$(count "$1" "$2"); [ "${n:--1}" -eq 0 ] 2>/dev/null && ok "$1 lacks: $2" || bad "$1 has ${n:-?}: $2"; }

L=plugins/delixcrew/skills/lead/SKILL.md
has "$L" 'name: lead'
has "$L" 'scripts/lead.py" show'
has "$L" "scripts/lead.py\" takeover --session <id> --title '<title>'"
has "$L" 'set_pinned("self", true)'
has "$L" '--force --confirm'
has "$L" 'Never run `--force` on your own'
has "$L" 'Lead check: skipped (terminal)'
lacks "$L" 'archive_session'

for R in README.md README.tr.md; do
  has "$R" '`/delixcrew:lead [takeover [--force]]`'
  has "$R" 'Lead check: skipped (terminal)'
done

for U in site/usage.html site/tr/usage.html; do
  has "$U" '<code>/delixcrew:lead</code>'
done

for I in site/index.html site/tr/index.html; do
  has "$I" '/delixcrew:lead takeover'
done

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
