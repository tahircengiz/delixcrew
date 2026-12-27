#!/usr/bin/env bash
# T116: every delixcrew version above 0.12.0 says in CHANGELOG.md whether the paid evals ran, in one line of its own.
# The number of releases in a row without evals is counted here, not trusted. CLAUDE.md shows both forms.
# Run: bash tests/changelog_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"

python3 - "$ROOT" <<'EOF'
import datetime, json, os, re, sys

root, failed = sys.argv[1], False
SINCE = (0, 12, 0)  # the last version without the rule
HEAD = re.compile(r"## (0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*) \u2014 ([0-9]{4}-[0-9]{2}-[0-9]{2})")
RAN = re.compile(r"- Evals: ran ([0-9]{4}-[0-9]{2}-[0-9]{2}), ([0-9]{1,3}) of ([0-9]{1,3}) passed\.")
SKIPPED = re.compile(r"- Evals: skipped, ([^\s;][^;]*[^\s;]); ([0-9]{1,3}) in a row\.")


def day(text):
    try:
        return datetime.date(*map(int, text.split("-")))
    except ValueError:
        return None


def problems(text, version):
    """What is wrong with the changelog `text` of a plugin at `version`; an empty list when it follows the rule."""
    out, found = [], []
    for line in text.split("\n"):
        if line.startswith("## "):
            m = HEAD.fullmatch(line)
            if not m or not day(m.group(4)):
                return ["heading is not '## X.Y.Z \u2014 YYYY-MM-DD': " + line]
            found.append((tuple(map(int, m.groups()[:3])), day(m.group(4)), []))
        elif found and re.match(r"[^A-Za-z]*evals?\b[^A-Za-z]*:", line, re.I):
            found[-1][2].append(line)
    if not found or "%d.%d.%d" % found[0][0] != version:
        out.append("the first section is not the plugin's version " + version)
    if any(a[0] <= b[0] for a, b in zip(found, found[1:])):
        out.append("versions are not in falling order, each once")
    row, before, last = 0, None, None  # the day of the version below, the day of the last run
    for v, released, lines in reversed(found):
        since, before = before, released
        if v <= SINCE:
            continue
        name = "%d.%d.%d: " % v
        if len(lines) != 1:
            out.append(name + "%d Evals lines, 1 expected" % len(lines))
            continue
        ran, skipped = RAN.fullmatch(lines[0]), SKIPPED.fullmatch(lines[0])
        if ran:
            row = 0
            when, passed, total = day(ran.group(1)), int(ran.group(2)), int(ran.group(3))
            if not when or when > released or (since and when < since):
                out.append(name + "the evals did not run between the release before and this one")
            elif last and when <= last:
                out.append(name + "the evals did not run again after " + str(last))
            last = when or last
            if not 0 <= passed <= total or total == 0:
                out.append(name + "%d of %d is no result" % (passed, total))
        elif skipped:
            row += 1
            if int(skipped.group(2)) != row:
                out.append(name + "%s in a row, %d counted" % (skipped.group(2), row))
        else:
            out.append(name + "not one of the two forms: " + lines[0])
    return out


def check(good, text):
    global failed
    failed = failed or not good
    print(("ok   " if good else "FAIL ") + text)


def read(name):
    with open(os.path.join(root, name), encoding="utf-8") as f:
        return f.read()


OLD = "# Changelog\n\n## 0.12.0 \u2014 2026-12-26\n\n- **x**: y\n\n## 0.11.1 \u2014 2026-12-26\n\n- z\n"
R, S = "- Evals: ran 2027-01-05, 5 of 6 passed.", "- Evals: skipped, no skill text changed; %d in a row."


def log(*lines):  # 0.13.0, 0.14.0, ... released 2027-01-05, newest first, above the versions without the rule
    new = ["## 0.%d.0 \u2014 2027-01-05\n\n- **a**: b\n%s\n" % (13 + k, line) for k, line in enumerate(lines)]
    return "\n".join(reversed(new)) + "\n" + OLD, "0.%d.0" % (12 + len(lines))


for name, (text, version), want in (
        ("no version above 0.12.0", (OLD, "0.12.0"), None),
        ("ran", log(R), None), ("skipped once", log(S % 1), None), ("three in a row", log(S % 1, S % 2, S % 3), None),
        ("a run starts the count again", log(S % 1, R, S % 1), None),
        ("no line", log("- c"), "0 Evals lines"), ("two lines", log(R + "\n" + S % 1), "2 Evals lines"),
        ("no line in a version between", log(R, "- c", R), "0.14.0: 0 Evals"),
        ("wrong count", log(S % 1, S % 1), "1 in a row, 2 counted"),
        ("count from 2", log(S % 2), "2 in a row, 1 counted"),
        ("count goes on after a run", log(S % 1, R, S % 2), "2 in a row, 1 counted"),
        ("no reason", log("- Evals: skipped; 1 in a row."), "not one of"),
        ("blank reason", log("- Evals: skipped, ; 1 in a row."), "not one of"),
        ("no count", log("- Evals: skipped, no skill text changed."), "not one of"),
        ("no result", log("- Evals: ran 2027-01-05."), "not one of"),
        ("zero cases", log("- Evals: ran 2027-01-05, 0 of 0 passed."), "no result"),
        ("more passed than ran", log("- Evals: ran 2027-01-05, 7 of 6 passed."), "no result"),
        ("no such day", log("- Evals: ran 2027-02-30, 6 of 6 passed."), "did not run between"),
        ("ran after the release", log("- Evals: ran 2027-01-11, 6 of 6 passed."), "did not run between"),
        ("an old run", log("- Evals: ran 2026-11-03, 6 of 6 passed."), "did not run between"),
        ("the run of the version below again", log(R, R), "did not run again"),
        ("another spelling", log("- **Evals:** ran 2027-01-05, 6 of 6 passed."), "not one of"),
        ("wrapped line", log("- Evals: skipped, no skill text\n  changed; 1 in a row."), "not one of"),
        ("version without a section", (OLD, "0.13.0"), "not the plugin's version"),
        ("heading without a date", ("## 0.13.0\n\n" + R + "\n\n" + OLD, "0.13.0"), "heading is not"),
        ("heading with a v", ("## v0.13.0 \u2014 2027-01-05\n\n" + OLD, "0.13.0"), "heading is not"),
        ("same version twice", (log(R)[0].replace("0.12.0", "0.13.0"), "0.13.0"), "falling order")):
    got = problems(text, version)
    check(not got if want is None else any(want in g for g in got),
          "case: %s%s" % (name, " -> " + got[0] if got else ""))

version = json.loads(read("plugins/delixcrew/.claude-plugin/plugin.json"))["version"]
got = problems(read("CHANGELOG.md"), version)
check(not got, "CHANGELOG.md follows the rule at %s%s" % (version, "".join("; " + g for g in got)))

shown = [line for line in read("CLAUDE.md").split("\n") if line.startswith("- Evals: ")]
check(len(shown) == 2 and bool(RAN.fullmatch(shown[0])) and bool(SKIPPED.fullmatch(shown[1])),
      "CLAUDE.md shows the two forms, first ran, then skipped (found: %d)" % len(shown))

print("FAILED" if failed else "ALL PASSED")
sys.exit(1 if failed else 0)
EOF
