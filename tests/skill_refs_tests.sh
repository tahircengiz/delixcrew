#!/usr/bin/env bash
# T120: a skill that sends its reader to another plugin file names the section, not a line number, and the section is
# there. Checks the two references that pointed to the wrong place (I041, I099).
# Run: bash tests/skill_refs_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
python3 - "$ROOT/plugins/delixcrew" <<'EOF'
import os, re, sys

root, failed = sys.argv[1], False


def read(name):
    with open(os.path.join(root, name), encoding="utf-8") as f:
        return f.read()


def flat(text):  # every run of spaces and newlines is one space, so wrapping does not matter
    return re.sub(r"\s+", " ", text)


def section(text, start):  # from the line that starts with `start` to the next heading of the same level
    m = re.search(r"^" + re.escape(start) + r".*?(?=^## |\Z)", text, re.M | re.S)
    return m.group() if m else ""


def check(good, text):
    global failed
    failed = failed or not good
    print(("ok   " if good else "FAIL ") + text)


review, intake = flat(read("skills/review/SKILL.md")), flat(read("skills/intake/SKILL.md"))
check("use the **Remote isolated unit test** recipe of `/delixcrew:verify` §1" in review,
      "review names the verify section that holds the remote test recipe")
check("\n3. **Remote isolated unit test**" in section(read("skills/verify/SKILL.md"), "## 1. "),
      "verify §1 holds the Remote isolated unit test recipe")
check("a principle in `agents/architect.md` (job D, **Feature**) fails" in intake,
      "intake names the architect section that holds the principles")
check("\n- **Feature:** does it fit the delix principles" in section(read("agents/architect.md"), "## D) "),
      "architect job D, Feature holds the principles")

print("FAILED" if failed else "ALL PASSED")
sys.exit(1 if failed else 0)
EOF
