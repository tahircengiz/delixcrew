# Request (no card)
Fix two low-severity bugs in one branch. Files: plugins/delixcrew/scripts/triage.py, plugins/delixcrew/scripts/feedback.py and their tests.
- 14: `triage.py record` crashes with a traceback when the reason text holds a lone surrogate. `feedback.py` gives a clear error in that case; triage must do the same, no traceback.
- 15: `add` in `feedback.py` crashes with TypeError when a queued record's `count` is broken (such as `count: null`). It must not crash on a broken value.
Criteria: a test for each bug, red first and then green; smallest fix; invisible characters in tests written as escapes, never raw; a short CHANGELOG.md entry under Unreleased; README and site only if the behaviour they describe changes; all tests/*_tests.sh exit 0 on Python 3.9 and a newer version.
