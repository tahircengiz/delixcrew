#!/usr/bin/env bash
# T087, Spec I REQ-8: fix/add labels of architect (job A, job B) and spec-level security findings, and the approval
# package of /delixcrew:spec (four lines per add, yes/no/later, loop limit). Run: bash tests/approval_tests.sh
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

FMT='`[P0|P1|P2] [fix|add] <finding> \u00b7 <spec line> \u00b7 <suggestion>`'

A=plugins/delixcrew/agents/architect.md
has "$A" "$FMT" 2
has "$A" '`## Findings`'
has "$A" 'goes into no card'
lacks "$A" '`[P0|P1|P2] <finding> '

S=plugins/delixcrew/agents/security.md
has "$S" "$FMT"
has "$S" 'At spec level'
has "$S" '`[Critical|High|Medium|Low] <file:line> '

K=plugins/delixcrew/skills/spec/SKILL.md
has "$K" '**What changes:**'
has "$K" '**Example:**'
has "$K" '**If we leave it out:**'
has "$K" '**My pick:**'
has "$K" '`yes`, `no` or `later`'
has "$K" '`K<n> (user)`'
has "$K" 'you may treat a `fix` as an `add`, never the reverse'
has "$K" 'Gate 1 is not asked while an `add` is undecided'
has "$K" 'no automatic re-review'
has "$K" 'at most once per spec'
has "$K" 'only P0 `add`s go into a package'
has "$K" 'gets one line under "Out of scope"'

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
