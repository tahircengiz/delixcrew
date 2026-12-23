#!/usr/bin/env bash
# T085 (Spec I REQ-1, REQ-2, section 4): scripts/lead.py check, show and takeover read and write only the top-level
# "lead" field of the main checkout's docs/delix/STATE.json; templates/STATE.json carries lead, session_id and
# archived_at as null. T081, T082, T083 are fixture ids. The file stays ASCII: non-ASCII text is \uXXXX in python.
# Run: bash tests/lead_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; S="$ROOT/plugins/delixcrew/scripts"; FAIL=0
OK="$(python3 -c 'print("\u2714")')"; NO="$(python3 -c 'print("\u2718")')"
ok(){ echo "$OK $1"; }; bad(){ echo "$NO $1"; FAIL=1; }
T="$(mktemp -d)"; R="$T/r"
GC="git -c user.email=t@t -c user.name=t -c commit.gpgsign=false -c core.hooksPath=/dev/null"

# Setup: main checkout $R with a committed fixture STATE, a linked worktree $T/wt, a non-git directory $T/plain
mkdir -p "$R/docs/delix" "$T/plain" || exit 1
git init -q -b main "$R" || exit 1
python3 - "$R/docs/delix/STATE.json" <<'PY' || exit 1
import json, sys
d = {"spec": "docs/delix/SPEC.md", "note": "\u00c7a\u011fr\u0131", "waves": [{"wave": 45, "cards": ["T081", "T082"]}],
     "cards": {"T081": {"status": "open"}, "T082": {"status": "accepted"}}}
with open(sys.argv[1], "wb") as f:
    f.write((json.dumps(d, indent=2) + "\n").encode())
PY
$GC -C "$R" add docs/delix/STATE.json && $GC -C "$R" commit -q -m fixture || exit 1
$GC -C "$R" worktree add -q -b wt "$T/wt" || exit 1
[ -f "$T/wt/docs/delix/STATE.json" ] && ok "setup: main checkout, worktree and plain directory" \
  || bad "setup: the worktree has no STATE.json"

LEAD="$S/lead.py" R="$R" T="$T" TPL="$ROOT/plugins/delixcrew/templates/STATE.json" python3 - <<'PY' || FAIL=1
import json, os, re, subprocess, sys
LEAD = os.environ["LEAD"]; R = os.environ["R"]; T = os.environ["T"]; TPL = os.environ["TPL"]
ST = os.path.join(R, "docs", "delix", "STATE.json")
ST_REAL = os.path.join(os.path.realpath(R), "docs", "delix", "STATE.json")
WT = os.path.join(T, "wt"); WT_ST = os.path.join(WT, "docs", "delix", "STATE.json"); PLAIN = os.path.join(T, "plain")
TITLE = "delixcrew | Lead \u2022 I"
SINCE = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z")
ENV = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
FAILED = []
MAIN = "the lead runs in the main checkout: "
OTHER = ("another session is the lead: %s (local_aaa), since 2026-12-02T10:00:00Z; to move the lead here, run "
         "/delixcrew:lead takeover\n" % TITLE)


def ok(name):
    print("\u2714 " + name)


def bad(name):
    print("\u2718 " + name)
    FAILED.append(name)


def check(cond, name):
    ok(name) if cond else bad(name)


def run(*args, cwd=R, env=None):
    return subprocess.run(["python3", LEAD] + list(args), cwd=cwd, capture_output=True, text=True,
                          env=ENV if env is None else env)


def rd(path=ST):
    with open(path, "rb") as f:
        return f.read()


def raw(b, path=ST):
    with open(path, "wb") as f:
        f.write(b)


def dump(obj):
    return (json.dumps(obj, indent=2) + "\n").encode()


def put(obj, path=ST):
    raw(dump(obj), path)
    return rd(path)


ORIG = rd()
WT_ORIG = rd(WT_ST)
ORIG_OBJ = json.loads(ORIG)
LEADREC = {"session": "local_aaa", "title": TITLE, "since": "2026-12-02T10:00:00Z"}


def obj(lead=None, cards=None, at=0):
    """ORIG with "lead" inserted at key position <at> (None: no lead key) and the cards replaced."""
    keys = list(ORIG_OBJ)
    o = {}
    for i, k in enumerate(keys + [None]):
        if lead is not None and i == at:
            o["lead"] = lead[0]
        if k is not None:
            o[k] = ORIG_OBJ[k]
    if cards is not None:
        o["cards"] = cards
    return json.loads(json.dumps(o))


REG = obj(lead=[LEADREC])
OPEN = {"T082": {"status": "fixing"}, "T081": {"status": "in_progress"}, "T083": "x", "T084": {"status": "accepted"}}


def no_lead(o):
    return {k: v for k, v in o.items() if k != "lead"}


def l1():
    raw(ORIG)
    p = run("check", "--session", "local_aaa", "--title", TITLE)
    new = rd(); d = json.loads(new); lead = d.get("lead")
    check(p.returncode == 0 and p.stdout == "registered\n" and p.stderr == "", "L1 register: stdout registered, exit 0")
    check(isinstance(lead, dict) and list(lead) == ["session", "title", "since"] and lead["session"] == "local_aaa"
          and lead["title"] == TITLE, "L1 lead holds session, title, since")
    check(isinstance(lead, dict) and isinstance(lead.get("since"), str) and SINCE.fullmatch(lead["since"]) is not None,
          "L1 since is ISO-8601 Z")
    check(list(d) == ["lead"] + list(ORIG_OBJ), "L1 key order: lead first, then the old keys")
    check(dump(json.loads(new)) == new, "L1 round trip: json.dumps(indent=2) + newline gives the same bytes")
    check(no_lead(d) == ORIG_OBJ and dump(no_lead(d)) == ORIG, "L1 the JSON without lead equals the old JSON")
    check(os.listdir(os.path.dirname(ST)) == ["STATE.json"], "L1 no temporary file is left")


def l1_mode():
    raw(ORIG); os.chmod(ST, 0o640)
    p = run("check", "--session", "local_aaa", "--title", TITLE)
    mode = os.stat(ST).st_mode & 0o7777
    os.chmod(ST, 0o644)
    check(p.returncode == 0 and p.stdout == "registered\n" and mode == 0o640, "L1 the old file mode is kept (0640)")


def l1_write_error():
    if os.geteuid() == 0:
        print("- L1 write error: skipped as root")
        return
    raw(ORIG); d = os.path.dirname(ST); os.chmod(d, 0o555)
    try:
        p = run("check", "--session", "local_aaa", "--title", TITLE)
    finally:
        os.chmod(d, 0o755)
    check(p.returncode == 2 and p.stderr == "lead.py: cannot write STATE.json: " + ST_REAL + "\n" and p.stdout == ""
          and rd() == ORIG and os.listdir(d) == ["STATE.json"], "L1 write error: exit 2, file unchanged, no temp file")


def l2():
    b = put(REG)
    p = run("check", "--session", "local_aaa", "--title", TITLE)
    check(p.returncode == 0 and p.stdout == "ok\n" and p.stderr == "" and rd() == b, "L2 same session: ok, bytes unchanged")
    p = run("check", "--session", "local_aaa", "--title", TITLE, cwd=os.path.join(R, "docs"))
    check(p.returncode == 0 and p.stdout == "ok\n" and rd() == b, "L2 from $R/docs: ok, bytes unchanged")
    p = run("check", "--session", "local_aaa", "--title", "another title")
    check(p.returncode == 0 and p.stdout == "ok\n" and rd() == b, "L2 same session, new title: ok, no write")


def l3():
    b = put(REG)
    p = run("check", "--session", "local_bbb", "--title", "other")
    check(p.returncode == 3 and p.stdout == "" and rd() == b, "L3 other session: exit 3, file unchanged")
    lines = p.stderr.split("\n")
    check(len(lines) == 2 and lines[1] == "" and all(s in lines[0] for s in
          ("local_aaa", TITLE, "2026-12-02T10:00:00Z", "/delixcrew:lead takeover")), "L3 stderr is 1 line with id, title, since, takeover")
    check(p.stderr == OTHER, "L3 stderr text is the card's text")


def l4():
    p = run("check", "--session", "local_bbb", "--title", "x", cwd=WT)
    check(p.returncode == 5 and p.stdout == "" and p.stderr == MAIN + os.path.realpath(R) + "\n" and rd(WT_ST) == WT_ORIG,
          "L4 worktree: exit 5, names the main checkout, worktree STATE unchanged")
    raw(ORIG)
    p = run("check", "--session", "local_bbb", "--title", "x", "--state", ST, cwd=WT)
    check(p.returncode == 5 and p.stderr.startswith(MAIN) and rd() == ORIG, "L4 worktree with --state: exit 5, file unchanged")
    p = run("check", "--session", "local_bbb", "--title", "x", "--state", ST, cwd=PLAIN)
    check(p.returncode == 5 and p.stderr == MAIN + "not a git repository: " + os.path.realpath(PLAIN) + "\n"
          and rd() == ORIG, "L4 plain directory with --state: exit 5, not a git repository")
    env = dict(ENV); env["GIT_DIR"] = os.path.join(R, ".git")
    p = run("check", "--session", "local_bbb", "--title", "x", "--state", ST, cwd=PLAIN, env=env)
    check(p.returncode == 5 and p.stderr.startswith(MAIN + "not a git repository: ") and rd() == ORIG,
          "L4 GIT_DIR in the environment does not reach git: exit 5")
    p = run("check", "--session", "local_bbb", "--title", "x", "--state", ST, cwd=os.path.join(R, ".git"))
    check(p.returncode == 5 and p.stderr.startswith(MAIN) and rd() == ORIG, "L4 inside .git: exit 5")
    p = run("show", cwd=WT)
    check(p.returncode == 5 and p.stdout == "" and p.stderr.startswith(MAIN), "L4 show in the worktree: exit 5")
    p = run("takeover", "--session", "local_bbb", "--title", "x", "--state", ST, cwd=WT)
    check(p.returncode == 5 and p.stderr.startswith(MAIN) and rd() == ORIG, "L4 takeover in the worktree: exit 5")


def l5():
    raw(ORIG)
    for s in ["", "a b", "x" * 81, "abc\n", "a/b", "\u00e7"]:
        p = run("check", "--session", s, "--title", "t")
        check(p.returncode == 2 and p.stdout == "" and p.stderr == "lead.py: invalid --session\n" and rd() == ORIG,
              "L5 session %s: exit 2, file unchanged" % ascii(s))
    p = run("takeover", "--session", "a b", "--title", "t")
    check(p.returncode == 2 and p.stderr == "lead.py: invalid --session\n" and rd() == ORIG, "L5 takeover session 'a b': exit 2")
    for t in ["a\nb", "a\u0007b", "a\u2028b", "a\u0085b", "x" * 121, "a\u2029b", "a\tb", "a\rb"]:
        p = run("check", "--session", "local_aaa", "--title", t)
        check(p.returncode == 2 and p.stdout == "" and p.stderr == "lead.py: invalid --title\n" and rd() == ORIG,
              "L5 title %s: exit 2, file unchanged" % ascii(t if len(t) < 20 else "x*%d" % len(t)))
    for args in (["--confirm", "T081"], ["--force", "--confirm", "T81"], ["--force", "--confirm", "T081;x"],
                 ["--force", "--confirm", ""], ["--force", "--confirm", "T081,"]):
        p = run("takeover", "--session", "local_ccc", "--title", "t", *args)
        check(p.returncode == 2 and p.stdout == "" and p.stderr == "lead.py: invalid --confirm\n" and rd() == ORIG,
              "L5 %s: exit 2, file unchanged" % ascii(" ".join(args)))
    missing = os.path.join(T, "missing.json")
    p = run("check", "--session", "local_aaa", "--title", "t", "--state", missing)
    check(p.returncode == 2 and p.stderr == "lead.py: cannot read STATE.json: " + missing + "\n"
          and not os.path.exists(missing), "L5 STATE missing: exit 2, nothing created")
    for b in [b"{", b"[]\n", b'{"cards": []}\n', b'{"cards": null}\n', b"\xff\n"]:
        raw(b)
        p = run("check", "--session", "local_aaa", "--title", "t")
        check(p.returncode == 2 and p.stderr == "lead.py: cannot read STATE.json: " + ST_REAL + "\n" and rd() == b,
              "L5 STATE %s: exit 2, file unchanged" % ascii(b))
    bad_leads = ["x", {"session": "a b", "title": "t", "since": "s"}, {"session": "local_aaa", "title": "a\nb", "since": "s"},
                 {"session": "local_aaa", "title": "t"}, {"session": "local_aaa", "title": "t", "since": 5}, []]
    for lead in bad_leads:
        b = put(obj(lead=[lead]))
        for cmd in (["check", "--session", "local_aaa", "--title", "t"], ["show"],
                    ["takeover", "--session", "local_ccc", "--title", "t"]):
            p = run(*cmd)
            check(p.returncode == 2 and p.stdout == "" and p.stderr == "lead.py: the lead record in STATE.json is malformed\n"
                  and rd() == b, "L5 lead %s, %s: exit 2, file unchanged" % (ascii(lead), cmd[0]))
    raw(ORIG)
    for args in ([], ["check", "--title", "t"], ["show", "--session", "x"], ["bogus"],
                 ["check", "--session", "local_aaa", "--title", "t", "--force"]):
        p = run(*args)
        lines = p.stderr.split("\n")
        check(p.returncode == 2 and len(lines) == 2 and lines[0].startswith("lead.py: ") and rd() == ORIG,
              "L5 argparse error %s: one stderr line, exit 2" % ascii(" ".join(args)))
    for s, t in (("s" * 80, "x" * 120), ("local_aaa", "\u00e7" * 120), ("A-z_9", "")):
        raw(ORIG)
        p = run("check", "--session", s, "--title", t)
        lead = json.loads(rd()).get("lead") or {}
        check(p.returncode == 0 and p.stdout == "registered\n" and lead.get("session") == s and lead.get("title") == t,
              "L5 boundary session len %d, title len %d: registered" % (len(s), len(t)))


def l6():
    raw(ORIG)
    p = run("show")
    check(p.returncode == 0 and p.stdout == "none\n" and p.stderr == "" and rd() == ORIG, "L6 show without lead: none")
    b = put(obj(lead=[None], at=2))
    p = run("show")
    check(p.returncode == 0 and p.stdout == "none\n" and rd() == b, "L6 show with lead null: none")
    b = put(REG)
    p = run("show")
    lines = p.stdout.split("\n")
    check(p.returncode == 0 and len(lines) == 2 and json.loads(lines[0]).get("session") == "local_aaa"
          and p.stdout == json.dumps(LEADREC) + "\n" and rd() == b, "L6 show after registration: one JSON line")
    p = run("show", "--state", ST)
    check(p.returncode == 0 and p.stdout == json.dumps(LEADREC) + "\n", "L6 show with --state")


def l7():
    lead = dict(LEADREC); lead["auto_open"] = {"session": "local_aaa", "wave": 46}
    before = obj(lead=[lead], at=2)
    put(before)
    p = run("takeover", "--session", "local_ccc", "--title", "new")
    new = rd(); d = json.loads(new); nl = d.get("lead") or {}
    check(p.returncode == 0 and p.stdout == "previous lead: " + TITLE + " (local_aaa)\n" and p.stderr == "",
          "L7 quiet takeover: exit 0, stdout names the previous lead")
    check(list(nl) == ["session", "title", "since"] and nl["session"] == "local_ccc" and nl["title"] == "new"
          and SINCE.fullmatch(nl["since"]) is not None, "L7 lead is 3 keys with local_ccc, auto_open dropped")
    check(list(d) == list(before) and dump(json.loads(new)) == new and no_lead(d) == no_lead(before),
          "L7 key order unchanged, round trip equal, the rest unchanged")


def l8():
    for cards in (OPEN, {"T082": {"status": "in_review"}, "T081": {"status": "in_review"}, "T084": {"status": "open"}}):
        b = put(obj(lead=[LEADREC], cards=cards))
        p = run("takeover", "--session", "local_ccc", "--title", "new")
        check(p.returncode == 4 and p.stdout == "" and p.stderr == "open card sessions: T081, T082\n" and rd() == b,
              "L8 open cards (%s): exit 4, file unchanged" % cards["T081"]["status"])


def l9():
    put(obj(lead=[LEADREC], cards=OPEN))
    p = run("takeover", "--session", "local_ccc", "--title", "new", "--force", "--confirm", "T082,T081")
    lines = p.stdout.split("\n")
    d = json.loads(rd())
    check(p.returncode == 0 and len(lines) == 3 and lines[0] == "previous lead: " + TITLE + " (local_aaa)"
          and lines[1] == "finish notes of T081, T082 go to the previous lead; follow these cards with /delixcrew:status",
          "L9 forced takeover: exit 0, line 2 names T081, T082 and /delixcrew:status")
    check((d.get("lead") or {}).get("session") == "local_ccc" and d["cards"] == OPEN, "L9 lead written, cards unchanged")
    put(obj(lead=[LEADREC], cards=OPEN))
    p = run("takeover", "--session", "local_ccc", "--title", "new", "--force", "--confirm", "T081,T082,T081")
    check(p.returncode == 0 and (json.loads(rd()).get("lead") or {}).get("session") == "local_ccc",
          "L9 --confirm is compared as a set: a repeated id passes")


def l10():
    b = put(obj(lead=[LEADREC], cards=OPEN))
    for args in (["--force", "--confirm", "T081"], ["--force", "--confirm", "T081,T082,T083"], ["--force"]):
        p = run("takeover", "--session", "local_ccc", "--title", "new", *args)
        check(p.returncode == 4 and p.stdout == "" and p.stderr == "open card sessions: T081, T082\n" and rd() == b,
              "L10 %s: exit 4 with the real list, file unchanged" % " ".join(args))
    b = put(REG)
    p = run("takeover", "--session", "local_ccc", "--title", "new", "--force", "--confirm", "T081")
    check(p.returncode == 4 and p.stderr == "open card sessions: none\n" and rd() == b, "L10 no open card: open card sessions: none")


def l11():
    b = put(obj(lead=[LEADREC], cards=OPEN))
    p = run("takeover", "--session", "local_aaa", "--title", "other")
    check(p.returncode == 0 and p.stdout == "ok\n" and p.stderr == "" and rd() == b, "L11 the lead takes over itself: ok, unchanged")
    p = run("takeover", "--session", "local_aaa", "--title", "other", "--force", "--confirm", "T081")
    check(p.returncode == 0 and p.stdout == "ok\n" and rd() == b, "L11 with --force: ok, unchanged")


def l12():
    before = obj(lead=[None], at=4)
    put(before)
    p = run("takeover", "--session", "local_ccc", "--title", "new")
    d = json.loads(rd())
    check(p.returncode == 0 and p.stdout == "previous lead: none\n" and (d.get("lead") or {}).get("session") == "local_ccc"
          and list(d) == list(before), "L12 lead null: previous lead: none, replaced in place")
    raw(ORIG)
    p = run("takeover", "--session", "local_ccc", "--title", "new")
    d = json.loads(rd())
    check(p.returncode == 0 and p.stdout == "previous lead: none\n" and list(d) == ["lead"] + list(ORIG_OBJ),
          "L12 lead absent: previous lead: none, lead is the first key")


def l13():
    with open(TPL, "rb") as f:
        d = json.loads(f.read())
    t1 = d.get("cards", {}).get("T001", {})
    check("lead" in d and d["lead"] is None and "$comment_lead" in d, "L13 template: lead is null")
    check("session_id" in t1 and t1["session_id"] is None and "archived_at" in t1 and t1["archived_at"] is None,
          "L13 template: T001 session_id and archived_at are null")


for fn in (l1, l1_mode, l1_write_error, l2, l3, l4, l5, l6, l7, l8, l9, l10, l11, l12, l13):
    try:
        fn()
    except Exception as e:
        bad("%s raised %s" % (fn.__name__, ascii(e)))
sys.exit(1 if FAILED else 0)
PY

cd /; rm -rf "$T"; [ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
