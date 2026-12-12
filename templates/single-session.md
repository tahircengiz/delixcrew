# <name>: single-session request

## Request
<the request in your own words; for a bug: the symptom and how to reproduce it>

## Done when
- <1–3 criteria, each checkable with a command or a visible result>

## Out of scope
- <what stays as it is>

## How to build (not acceptance criteria)
- Work on a new branch `<name>`, never on the default branch. Commit there; leave `docs/delix/` out of the commits.
- Before the first edit run `<test_command>` and note the tests that are already red.
- For each criterion write a failing test first and see it red for the expected reason: the missing or wrong
  behaviour, not a typo or an error. Then make it green. Never change or weaken an existing test.
- For a bug: reproduce it first, then write the root cause in one sentence before you change code. Make one change at a
  time. After 3 failed fix attempts stop and report what you tried.
- Before you say done, run the full `<test_command>` fresh. Report per criterion the command and its result, the red
  and green lines included, then your assumptions and what you left out.
- Do not change this request or its file: the review takes its criteria from the file.
- Do not merge and start no reviewer of your own. The review is
  `/delixcrew:verify <name> --request docs/delix/verifications/<date>-<name>.request.md`; the user runs it.
