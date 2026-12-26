#!/usr/bin/env bash
# STATUS.md is a short page about now; everything older stays in STATUS-history.md, whose line numbers other
# documents cite. Checks the size, the delixcrew version, the next K number and that the history file is there.
# Run: bash tests/status_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"

python3 - "$ROOT" <<'EOF'
import json, os, re, sys

root, limit, failed = sys.argv[1], 8192, False


def check(good, text):
    global failed
    failed = failed or not good
    print(("ok   " if good else "FAIL ") + text)


def read(name):
    try:
        with open(os.path.join(root, name), "rb") as f:
            return f.read()
    except OSError:
        return None


page, history = read("STATUS.md"), read("STATUS-history.md")
check(history is not None, "STATUS-history.md exists")
check(page is not None, "STATUS.md exists")
size = len(page or b"")
check(0 < size <= limit, "STATUS.md is %d bytes (1 to %d)" % (size, limit))

text, old = (page or b"").decode("utf-8"), (history or b"").decode("utf-8")
want = json.loads(read("plugins/delixcrew/.claude-plugin/plugin.json").decode("utf-8"))["version"]
found = re.findall(r"^- \*\*delixcrew:\*\* (\S+)", text, re.M)
check(found == [want], "STATUS.md gives delixcrew %s once (found: %s)" % (want, ", ".join(found) or "none"))

lines = [l for l in text.splitlines() if re.search(r"s\u0131radaki k numaras\u0131", l, re.I)]
check(len(lines) == 1, "STATUS.md has one next K number line (found: %d)" % len(lines))
number = re.search(r"\bK(\d+)\b", lines[0]) if len(lines) == 1 else None
top = max([int(n) for n in re.findall(r"\*\*K(\d+)\*\*", text + "\n" + old)] or [0])
check(number is not None and int(number.group(1)) > top,
      "the next K number is above K%d, the highest one taken (found: %s)" % (top, number.group(0) if number else "none"))

sys.exit(1 if failed else 0)
EOF
