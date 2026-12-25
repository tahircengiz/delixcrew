#!/usr/bin/env bash
# Deterministic tests for board.py. Run: bash tests/board_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; S="$ROOT/plugins/delixcrew/scripts"; FAIL=0
ok(){ echo "✔ $1"; }; bad(){ echo "✘ $1"; FAIL=1; }
T="$(mktemp -d)"; cd "$T" || exit 1

# 1) empty project → no cards, BOARD not written
out=$(python3 "$S/board.py"); echo "$out" | grep -q "No cards" && ok "empty project: No cards" || bad "empty project: expected No cards"
[ ! -e docs/delix/BOARD.md ] && ok "empty project: BOARD not written" || bad "empty project: BOARD must not be written"

# 2) fake project: git repo + STATE + 2 cards + report in a worktree
git init -q -b main . && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
mkdir -p docs/delix/tasks
cat > docs/delix/STATE.json <<'J'
{"spec":"docs/delix/SPEC.md","size":"M","updated":"2026-11-01T10:00:00Z","waves":[["T001","T002"]],
 "cards":{"T001":{"file":"docs/delix/tasks/T001-api.md","role":"backend","tier":2,"status":"in_progress","pr":null,"rounds":0,"cost_usd":null},
          "T002":{"file":"docs/delix/tasks/T002-auth.md","role":"backend","tier":3,"status":"accepted","pr":12,"rounds":2,"cost_usd":1.5}}}
J
printf '# T001 — api\n\n| id | size | tier | role | wave | status |\n|---|---|---|---|---|---|\n| T001 | M | 2 | backend | 1 | open |\n' > docs/delix/tasks/T001-api.md
printf '# T002 — auth\n' > docs/delix/tasks/T002-auth.md
printf '# T003 — card file only\n\n| id | size | tier | role | wave | status |\n|---|---|---|---|---|---|\n| T003 | S | 1 | frontend | 2 | open |\n' > docs/delix/tasks/T003-ui.md
git -c user.email=t@t -c user.name=t add -A && git -c user.email=t@t -c user.name=t commit -q -m cards
git worktree add -q "$T/wt-T001" -b delix-T001 >/dev/null 2>&1
mkdir -p "$T/wt-T001/.delix"; echo "docs/delix/tasks/T001-api.md" > "$T/wt-T001/.delix/card"
printf '# Report — T001\n\n**Status:** NEEDS_CONTEXT\n**PR:** #7 (delix-T001)\n\n## Evidence\n- `pytest -q` → 3 passed\n\n## Concerns / remaining work\n- Keycloak realm name missing from spec\n' > "$T/wt-T001/.delix/report.md"

out=$(python3 "$S/board.py")
[ ! -e docs/delix/BOARD.md ] && ok "default: BOARD not written" || bad "default: BOARD must not be written"
out=$(python3 "$S/board.py" --write)
echo "$out" | grep -q "| 1 | T001 | backend | 2 | in_progress | 0 | #7 | not measured | NEEDS_CONTEXT · Keycloak realm name missing from spec | needs_context |" && ok "T001 row (report, PR, gate)" || { bad "T001 row"; echo "$out"; }
echo "$out" | grep -q "| 1 | T002 | backend | 3 | accepted | 2 | #12 | \$1.50 | - | - |" && ok "T002 row (accepted = merged, no gate)" || { bad "T002 row"; echo "$out"; }
echo "$out" | grep -q "| 2 | T003 | frontend | 1 | open | 0 | - | not measured | - | - |" && ok "T003 from card file only" || { bad "T003 row"; echo "$out"; }
[ -f docs/delix/BOARD.md ] && grep -q "T001" docs/delix/BOARD.md && ok "--write: BOARD.md written" || bad "BOARD.md missing"
python3 "$S/board.py" --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert len(d["cards"])==3 and d["cards"][0]["worktree"], d' && ok "--json output" || bad "--json"

# 3) /delixcrew:verify record (STATE.json.verifications) → "Verifications" table; with and without cards
python3 - <<'PYS'
import json; p="docs/delix/STATE.json"; d=json.load(open(p))
d["verifications"]=[{"name":"a10c-e7","date":"2026-11-02","sha":"abcdef0123","base":"40735be","input":"a10c-e7","tier":"3 🔐","verdict":"FIX 🔐",
 "report":"docs/delix/verifications/2026-11-02-a10c-e7.md","gates":{"gitleaks":"PASS","local":"PASS","remote_unit":"PASS 41/41","full":"not run: no --full"},
 "qa":"ACCEPT_WITH_NOTES","security":"🔐 HUMAN_APPROVAL","cost_usd":1.25}]
json.dump(d,open(p,"w"),ensure_ascii=False)
PYS
out=$(python3 "$S/board.py")
echo "$out" | grep -qF "| 2026-11-02 | a10c-e7 | abcdef0 | 3 🔐 | PASS | PASS | PASS 41/41 | not run: no --full | ACCEPT_WITH_NOTES | 🔐 HUMAN_APPROVAL | FIX 🔐 | \$1.25 | \`docs/delix/verifications/2026-11-02-a10c-e7.md\` |" && ok "verification row (project with cards)" || { bad "verification row"; echo "$out"; }
echo "$out" | grep -qF "Pending fixes:** a10c-e7" && ok "verifications: pending fixes" || bad "verifications: pending fixes"
python3 "$S/board.py" --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["verifications"][0]["name"]=="a10c-e7", d' && ok "--json verifications" || bad "--json verifications"
python3 - <<'PYS'
import json; p="docs/delix/STATE.json"; d=json.load(open(p)); d["cards"]={}; json.dump(d,open(p,"w"),ensure_ascii=False)
PYS
rm -f docs/delix/tasks/*.md
out=$(python3 "$S/board.py")
echo "$out" | grep -q "No cards" && echo "$out" | grep -qF "| 2026-11-02 | a10c-e7 |" && ok "verifications: visible without cards too" || { bad "verifications without cards"; echo "$out"; }

# 3b) resolution closes a FIX record; in_review with a PR waits for the merge
python3 - <<'PYS'
import json; p="docs/delix/STATE.json"; d=json.load(open(p))
d["verifications"].append(dict(d["verifications"][0], name="old-fix", resolution="merged 5ea299f"))
d["cards"]={"T006":{"role":"backend","tier":2,"status":"in_review","pr":21}}
json.dump(d,open(p,"w"),ensure_ascii=False)
PYS
out=$(python3 "$S/board.py")
echo "$out" | grep -qF "| FIX 🔐 · merged 5ea299f |" && echo "$out" | grep -qF "Pending fixes:** a10c-e7 ·" && ok "verifications: resolution shown, not pending" || { bad "verification resolution"; echo "$out"; }
echo "$out" | grep -qF "| T006 | backend | 2 | in_review | 0 | #21 | not measured | - | merge |" && ok "in_review + PR: merge gate" || { bad "in_review merge gate"; echo "$out"; }

# 4) object-shaped waves ([{wave, cards, note}]) → the wave number comes from the "wave" field
python3 - <<'PYS'
import json; p="docs/delix/STATE.json"; d=json.load(open(p)); d["verifications"]=[]
d["waves"]=[{"wave":3,"cards":["T004"],"note":"db"},{"wave":5,"cards":["T005"],"note":""}]
d["cards"]={"T004":{"role":"devops","tier":3,"status":"open"},"T005":{"role":"docs","tier":1,"status":"open"}}
json.dump(d,open(p,"w"),ensure_ascii=False)
PYS
out=$(python3 "$S/board.py")
echo "$out" | grep -qF "| 3 | T004 | devops | 3 | open |" && echo "$out" | grep -qF "| 5 | T005 | docs | 1 | open |" && ok "object waves: wave field" || { bad "object waves"; echo "$out"; }

# 5) Spec C REQ-6 (K252): derive(raw) == fixture expected; TS copy byte-equal; REQ-4 forbidden tokens
J="$ROOT/tests/fixtures/board_parity.json"; P="$ROOT/plugins/delix-board/tests/board_parity.ts"
python3 - "$S" "$J" <<'PYS' && ok "parity: derive(raw) == expected" || bad "parity: derive(raw) != expected"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
f = json.load(open(sys.argv[2], encoding="utf-8"))
got = board.derive(f["raw"])
for k in ("agents", "leads", "queue", "actions", "fetched_at"):
    assert got[k] == f["expected"][k], (k, json.dumps(got[k], ensure_ascii=False))
PYS
[ "$(head -c 22 "$P")" = "export const PARITY = " ] && tail -c +23 "$P" | cmp -s - "$J" && ok "parity: TS copy is byte-equal" || bad "parity: board_parity.ts is not prefix + tests/fixtures/board_parity.json"
python3 - "$S" "$J" <<'PYS' && ok "REQ-4: no forbidden token, no main or self path" || bad "REQ-4: forbidden token in a command"
import json, re, sys
sys.path.insert(0, sys.argv[1])
import board
raw = json.load(open(sys.argv[2], encoding="utf-8"))["raw"]
assert all(re.fullmatch(r"[0-9a-f]{40}", l.split("\t")[1]) for l in raw["for_each_ref"].splitlines()), "fixture sha"
main = raw["worktree_list"].splitlines()[0][len("worktree "):]
banned = {"--force", "-f", "--force-with-lease", "--mirror", "reset", "clean", main, raw["self"]}
for a in board.derive(raw)["actions"]:
    toks = (a["command"] or "").split()
    assert not banned & set(toks), a
    assert not (a["kind"] == "push" and toks[-1:] == [raw["default_branch"]]), a
PYS

# 6) Spec C on a real repository: roles, upstream, push commands; main checkout and self get none (REQ-1, REQ-4)
G="$(mktemp -d)"; gc(){ git -c user.email=t@t -c user.name=t "$@"; }
git init -q --bare "$G/origin.git"; git init -q -b main "$G/r"
mkdir -p "$G/r/docs/delix"; printf '{"spec":"docs/delix/SPEC.md","cards":{}}\n' > "$G/r/docs/delix/STATE.json"
gc -C "$G/r" add -A && gc -C "$G/r" commit -q -m init && git -C "$G/r" remote add origin "$G/origin.git" && git -C "$G/r" push -q -u origin main 2>/dev/null
echo ".delix/" >> "$G/r/.git/info/exclude"
git -C "$G/r" worktree add -q -b claude/impl "$G/impl" >/dev/null 2>&1; mkdir -p "$G/impl/.delix"; echo "docs/delix/tasks/T029-x.md" > "$G/impl/.delix/card"
gc -C "$G/impl" commit -q --allow-empty -m a && git -C "$G/impl" push -q -u origin claude/impl 2>/dev/null
gc -C "$G/impl" commit -q --allow-empty -m b && gc -C "$G/impl" commit -q --allow-empty -m c
git -C "$G/r" worktree add -q -b claude/lead "$G/lead" >/dev/null 2>&1; printf '{"spec":"docs/delix/SPEC.md","cards":{},"updated":"x"}\n' > "$G/lead/docs/delix/STATE.json"
git -C "$G/r" worktree add -q -b x-fix "$G/xfix" >/dev/null 2>&1
(cd "$G/lead" && python3 "$S/board.py" --json) > "$G/out.json"
python3 - "$G" <<'PYS' && ok "real repo: roles, 2 ahead, push commands; main and self excluded" || { bad "real repo"; cat "$G/out.json"; }
import json, os, sys
G = sys.argv[1]; d = json.load(open(os.path.join(G, "out.json"), encoding="utf-8"))
real = lambda p: os.path.realpath(os.path.join(G, p))
rows = {a["path"]: a for a in d["agents"]}
assert rows[real("impl")]["role"] == "implementer T029" and rows[real("impl")]["upstream"] == "2 ahead", rows
assert rows[real("lead")]["role"] == "lead" and rows[real("xfix")]["role"] == "other", rows
cmds = [a["command"] for a in d["actions"] if a["command"]]
assert "git -C %s push -u origin claude/impl" % real("impl") in cmds, cmds
assert "git -C %s push -u origin x-fix" % real("xfix") in cmds, cmds
assert not [c for c in cmds if real("r") in c.split() or real("lead") in c.split()], cmds
PYS
md="$(cd "$G/lead" && python3 "$S/board.py")"
echo "$md" | grep -qxF '```bash' && echo "$md" | grep -qxF "git -C $(cd "$G/impl" && pwd -P) push -u origin claude/impl" && ok "real repo: one-line bash block" || { bad "real repo: bash block"; echo "$md"; }
rm -rf "$G"

# T029 fix round 1) a control or separator character in a STATE field stays inside its line (no CR-opened fence)
python3 - <<'PYS'
import json; p="docs/delix/STATE.json"; d=json.load(open(p))
f=lambda t: "x\r```bash\rtouch PWNED-%s\r```\u2028\u0085" % t
d["spec"]=f("spec"); d["cards"]={"T009":{"role":f("role"),"tier":2,"status":f("status"),"pr":3}}
d["verifications"]=[{"name":f("vname"),"date":"2026-11-02","verdict":f("vverdict")}]
json.dump(d,open(p,"w"))
PYS
python3 "$S/board.py" | python3 -c 'import sys,unicodedata as u; t=sys.stdin.buffer.read().decode(); bad=[hex(ord(c)) for c in t if c!="\n" and (u.category(c)[0]=="C" or u.category(c) in ("Zl","Zp"))]; assert not bad, bad; assert "PWNED-role" in t and any(l.startswith("\U0001F510 = Tier 3") for l in t.split("\n")) and not [l for l in t.split("\n") if l.strip().startswith("touch PWNED")], "fence"' && ok "control characters stay inside one line" || bad "control characters in board output"

# T034 6) a card key that starts with 4 spaces does not open an indented code block in a "- " list line
python3 - <<'PYS'
import json; p="docs/delix/STATE.json"; d=json.load(open(p))
d["cards"]={"    touch X":{"tier":2,"status":"escalated"}}; d["verifications"]=[]
json.dump(d,open(p,"w"))
PYS
python3 "$S/board.py" | python3 -c 'import re,sys; t=sys.stdin.read().split("\n"); assert [l for l in t if "touch X" in l and l.startswith("- ")], t; assert not [l for l in t if re.match(r"- {4,}", l)], [l for l in t if re.match(r"- {4,}", l)]' && ok "T034: no list line starts with '-' and 4 spaces" || bad "T034: a list line starts with '-' and 4 spaces"

# T034 8) a report PR of 5000 digits does not crash under Python 3.11+ (int digit limit)
python3 - <<'PYS'
import json; p="docs/delix/STATE.json"; d=json.load(open(p))
d["cards"]={"T001":{"tier":2,"status":"in_progress"}}
json.dump(d,open(p,"w"))
PYS
python3 -c 'print("# Report - T001\n\n**Status:** DONE\n**PR:** #" + "9" * 5000)' > "$T/wt-T001/.delix/report.md"
python3 "$S/board.py" >/dev/null && python3 "$S/board.py" --json >/dev/null && ok "T034: 5000-digit report PR, exit 0 ($(python3 --version))" || bad "T034: 5000-digit report PR crashed ($(python3 --version))"

# T034 on a real repository: fsmonitor (K263), line break in a worktree path, branch `reset`, trusted ledger (K262), safe reads
H="$(mktemp -d)"; H="$(cd "$H" && pwd -P)"
git init -q --bare "$H/origin.git"; git init -q -b main "$H/r"
mkdir -p "$H/r/docs/delix"; printf '{"spec":"docs/delix/SPEC.md","cards":{}}\n' > "$H/r/docs/delix/STATE.json"
gc -C "$H/r" add -A && gc -C "$H/r" commit -q -m init && git -C "$H/r" remote add origin "$H/origin.git" && git -C "$H/r" push -q -u origin main 2>/dev/null
git -C "$H/r" remote set-head origin main
echo ".delix/" >> "$H/r/.git/info/exclude"
# T034 3) a core.fsmonitor script in the shared config never runs
printf '#!/bin/sh\ntouch "%s/fsmonitor-ran"\nexit 1\n' "$H" > "$H/fsmonitor.sh"; chmod +x "$H/fsmonitor.sh"
git -C "$H/r" config core.fsmonitor "$H/fsmonitor.sh"
(cd "$H/r" && python3 "$S/board.py" --json) > /dev/null
git -C "$H/r" config --unset core.fsmonitor
[ ! -e "$H/fsmonitor-ran" ] && ok "T034: core.fsmonitor script does not run" || bad "T034: core.fsmonitor script ran"
# T034 4) a worktree whose path contains a line break makes the whole list invalid
NL="$H/a
b"
git -C "$H/r" worktree add -q -b claude/nl "$NL" >/dev/null 2>&1
(cd "$H/r" && python3 "$S/board.py" --json) > "$H/out4.json"
python3 - "$H/out4.json" <<'PYS' && ok "T034: line break in a worktree path: no agents, no actions" || { bad "T034: line break in a worktree path"; cat "$H/out4.json"; }
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["agents"] == [] and d["actions"] == [], (d["agents"], d["actions"])
PYS
git -C "$H/r" worktree remove --force "$NL"
# T034 7) a branch named `reset` gets no command
git -C "$H/r" worktree add -q -b reset "$H/rst" >/dev/null 2>&1
(cd "$H/r" && python3 "$S/board.py" --json) > "$H/out7.json"
python3 - "$H" <<'PYS' && ok "T034: branch reset: no push command, unsafe name note" || { bad "T034: branch reset"; cat "$H/out7.json"; }
import json, os, sys
H = sys.argv[1]; d = json.load(open(os.path.join(H, "out7.json"), encoding="utf-8"))
mine = [a for a in d["actions"] if a["target"] == os.path.join(H, "rst")]
assert mine == [{"kind": "push", "target": os.path.join(H, "rst"), "card": None, "command": None,
                 "note": "unsafe name: run by hand"}], d["actions"]
assert not [a for a in d["actions"] if "reset" in (a["command"] or "").split()], d["actions"]
PYS
# T034 1) K262: a forged STATE in a card-less worktree gives no merge until origin/main's STATE shows the same card, PR and SHA
git -C "$H/r" worktree add -q -b claude/impl "$H/impl" >/dev/null 2>&1
gc -C "$H/impl" commit -q --allow-empty -m a && git -C "$H/impl" push -q -u origin claude/impl 2>/dev/null
TIP="$(git -C "$H/impl" rev-parse HEAD)"
git -C "$H/r" worktree add -q -b claude/f "$H/f" >/dev/null 2>&1
printf '{"spec":"docs/delix/SPEC.md","cards":{"T001":{"tier":1,"status":"in_review","pr":7,"agents":[{"role":"implementer","by":"claude/f","round":0,"sha":null,"verdict":null,"at":"2026-11-11T08:00:00Z","branch":"claude/impl","session":null},{"role":"qa","by":"claude/f","round":1,"sha":"%s","verdict":"ACCEPT","at":"2026-11-11T09:00:00Z"}]}}}\n' "$TIP" > "$H/f/docs/delix/STATE.json"
(cd "$H/f" && python3 "$S/board.py" --json) > "$H/out1a.json"
# T034 fix round 1) K276: a card-less worktree that names its own branch as default_branch and pushes a forged STATE there gets no merge
printf '{"default_branch":"claude/f"}\n' > "$H/f/docs/delix/delix.json"
gc -C "$H/f" add -A && gc -C "$H/f" commit -q -m forged && git -C "$H/f" push -q -u origin claude/f 2>/dev/null
(cd "$H/f" && python3 "$S/board.py" --json) > "$H/out1c.json"
python3 - "$H/out1c.json" <<'PYS' && ok "T034 K276: default_branch in the worktree does not pick the trusted ref" || { bad "T034 K276: trusted ref taken from the worktree"; cat "$H/out1c.json"; }
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["queue"]["ready"] == [], d["queue"]
assert not [x for x in d["actions"] if x["kind"] == "merge"], d["actions"]
PYS
# T034 fix round 1) K275: diff.external with diff.trustExitCode never runs on the STATE diff call
printf '#!/bin/sh\ntouch "%s/extdiff-ran"\nexit 1\n' "$H" > "$H/extdiff.sh"; chmod +x "$H/extdiff.sh"
git -C "$H/r" config diff.external "$H/extdiff.sh"; git -C "$H/r" config diff.trustExitCode true
(cd "$H/r" && python3 "$S/board.py" --json) > /dev/null
git -C "$H/r" config --unset diff.external; git -C "$H/r" config --unset diff.trustExitCode
[ ! -e "$H/extdiff-ran" ] && ok "T034 K275: external diff helper does not run" || bad "T034 K275: external diff helper ran"
git -C "$H/f" rm -q docs/delix/delix.json && gc -C "$H/f" commit -q -m "drop delix.json"
# T037 A1) K277 call 6: log.showSignature + gpg.program in the shared config never run a signature program
printf '\n' >> "$H/f/docs/delix/STATE.json" && git -C "$H/f" add docs/delix/STATE.json
SIG="$(printf 'tree %s\nparent %s\nauthor t <t@t> 1762000000 +0000\ncommitter t <t@t> 1762000000 +0000\ngpgsig -----BEGIN PGP SIGNATURE-----\n \n x\n -----END PGP SIGNATURE-----\n\nsigned\n' "$(git -C "$H/f" write-tree)" "$(git -C "$H/f" rev-parse HEAD)" | git -C "$H/f" hash-object -t commit -w --stdin)"
git -C "$H/f" update-ref HEAD "$SIG"
printf '#!/bin/sh\ntouch "%s/gpg-ran"\nexit 1\n' "$H" > "$H/gpg.sh"; chmod +x "$H/gpg.sh"
git -C "$H/r" config gpg.program "$H/gpg.sh"; git -C "$H/r" config log.showSignature true
(cd "$H/f" && python3 "$S/board.py" --json) > /dev/null
git -C "$H/r" config --unset gpg.program; git -C "$H/r" config --unset log.showSignature
[ ! -e "$H/gpg-ran" ] && ok "T037 K277: log.showSignature runs no gpg.program on call 6" || bad "T037 K277: gpg.program ran on call 6"
# T037 A2) K277 call 7: a refs/replace object in the shared .git does not change the trusted STATE
ORIG="$(git -C "$H/r" rev-parse refs/remotes/origin/main)"
git -C "$H/r" replace "$ORIG" "$(git -C "$H/f" rev-parse HEAD)"
(cd "$H/f" && python3 "$S/board.py" --json) > "$H/outA2.json"
git -C "$H/r" replace -d "$ORIG" > /dev/null
python3 - "$H/outA2.json" <<'PYS' && ok "T037 K277: a replace ref does not make a card ready on call 7" || { bad "T037 K277: a replace ref made a card ready"; cat "$H/outA2.json"; }
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["queue"]["ready"] == [], d["queue"]
assert not [x for x in d["actions"] if x["kind"] == "merge"], d["actions"]
PYS
cp "$H/f/docs/delix/STATE.json" "$H/r/docs/delix/STATE.json" && gc -C "$H/r" commit -q -am forged && git -C "$H/r" push -q origin main 2>/dev/null
(cd "$H/f" && python3 "$S/board.py" --json) > "$H/out1b.json"
python3 - "$H" "$TIP" <<'PYS' && ok "T034 K262: forged STATE gives no merge; the same record on origin/main does" || { bad "T034 K262: trusted ledger"; cat "$H/out1a.json" "$H/out1b.json"; }
import json, os, sys
H, tip = sys.argv[1], sys.argv[2]
a = json.load(open(os.path.join(H, "out1a.json"), encoding="utf-8"))
b = json.load(open(os.path.join(H, "out1b.json"), encoding="utf-8"))
assert a["queue"]["ready"] == [], a["queue"]
assert not [x for x in a["actions"] if x["kind"] == "merge"], a["actions"]
assert {"card": "T001", "verification": None, "reason": "review not on origin/main", "opened_by": "claude/f", "last_round": ["qa r1 @%s ACCEPT · by claude/f" % tip[:7]]} in a["queue"]["waiting"], a["queue"]
assert b["queue"]["ready"] == [{"card": "T001", "pr": 7, "sha": tip, "opened_by": "claude/f", "last_round": ["qa r1 @%s ACCEPT · by claude/f" % tip[:7]]}], b["queue"]
assert "gh pr merge 7 --squash --match-head-commit %s" % tip in [x["command"] for x in b["actions"]], b["actions"]
PYS
# T037 B) K277 R8'': without refs/remotes/origin/HEAD, a branch named refs/remotes/origin/HEAD is not trusted
git -C "$H/r" remote set-head origin -d
git -C "$H/r" update-ref refs/heads/refs/remotes/origin/HEAD "$(git -C "$H/r" rev-parse refs/remotes/origin/main)"
(cd "$H/f" && python3 "$S/board.py" --json) > "$H/outB.json"
git -C "$H/r" update-ref -d refs/heads/refs/remotes/origin/HEAD; git -C "$H/r" remote set-head origin main
python3 - "$H/outB.json" <<'PYS' && ok "T037 K277 R8'': no origin/HEAD in call 3 gives no merge" || { bad "T037 K277 R8'': a card became ready without origin/HEAD"; cat "$H/outB.json"; }
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["queue"]["ready"] == [], d["queue"]
assert not [x for x in d["actions"] if x["kind"] == "merge"], d["actions"]
assert [x for x in d["queue"]["waiting"] if (x["card"], x["verification"], x["reason"], x["opened_by"]) == ("T001", None, "review not on origin/main", "claude/f")], d["queue"]
PYS
# T034 5) the spec is read only as a regular file inside the worktree and up to 1 MiB; a FIFO card file is never opened
t5(){ python3 - "$S" "$H/f" <<'PYS'
import json, subprocess, sys
cp = subprocess.run([sys.executable, sys.argv[1] + "/board.py", "--json"], cwd=sys.argv[2],
                    capture_output=True, text=True, timeout=20)
d = json.loads(cp.stdout)
assert [l["spec_title"] for l in d["leads"] if l["source"]] == [None], d["leads"]
PYS
}
printf '# OUTSIDE\n' > "$H/outside.md"; ln -s "$H/outside.md" "$H/f/docs/delix/SPEC.md"
t5 && ok "T034: spec symlinked outside the worktree is not read" || bad "T034: spec symlinked outside the worktree was read"
rm -f "$H/f/docs/delix/SPEC.md"
python3 - "$H/f/docs/delix/STATE.json" <<'PYS'
import json, sys; p = sys.argv[1]; d = json.load(open(p))
d["cards"]["T002"] = {"tier": 3, "status": "open", "file": "docs/delix/fifo-card.md"}
json.dump(d, open(p, "w"))
PYS
mkfifo "$H/f/docs/delix/fifo-card.md"
t5 && ok "T034: a FIFO card file is not opened (run ends within 20 s)" || bad "T034: a FIFO card file blocked the run"
rm -f "$H/f/docs/delix/fifo-card.md"
python3 -c 'import sys; open(sys.argv[1], "w").write("# BIG\n" + "x" * (2 * 1048576) + "\n")' "$H/f/docs/delix/SPEC.md"
t5 && ok "T034: a 2 MiB spec is not read" || bad "T034: a 2 MiB spec was read"
# T037 C) K277 S1: collect() reads another worktree's .delix files only through _read_in (no link, no FIFO)
mkdir -p "$H/impl/.delix"; printf 'docs/delix/tasks/T001-x.md\n' > "$H/impl/.delix/card"
tc(){ python3 - "$S" "$H/r" "$1" <<'PYS'
import json, subprocess, sys
cp = subprocess.run([sys.executable, sys.argv[1] + "/board.py", "--json"], cwd=sys.argv[2],
                    capture_output=True, text=True, timeout=20)
assert cp.returncode == 0, cp.stderr
d = json.loads(cp.stdout)
if sys.argv[3] == "link":
    rows = [c for c in d["cards"] if c["id"] == "T001"]
    assert len(rows) == 1 and rows[0]["report_status"] is None, d["cards"]
PYS
}
printf '# Report - T001\n\n**Status:** BLOCKED\n' > "$H/outside-report.md"; ln -s "$H/outside-report.md" "$H/impl/.delix/report.md"
tc link && ok "T037 K277: a report.md symlinked outside the worktree is not read" || bad "T037 K277: a report.md symlinked outside the worktree was read"
rm -f "$H/impl/.delix/report.md"; mkfifo "$H/impl/.delix/report.md"
tc fifo && ok "T037 K277: a FIFO report.md is not opened (run ends within 20 s)" || bad "T037 K277: a FIFO report.md blocked the run"
rm -f "$H/impl/.delix/report.md" "$H/impl/.delix/card"; mkfifo "$H/impl/.delix/card"
tc fifo && ok "T037 K277: a FIFO .delix/card is not opened (run ends within 20 s)" || bad "T037 K277: a FIFO .delix/card blocked the run"
rm -rf "$H"

# T034 2) pure: an origin/main STATE without cards removes Ready, the merge and the merged-based actions (R8', R10')
python3 - "$S" "$J" <<'PYS' && ok "T034: derive with an empty trusted STATE: no Ready, no merge, no merged-based cleanup" || bad "T034: derive with an empty trusted STATE"
import copy, json, sys
sys.path.insert(0, sys.argv[1])
import board
f = json.load(open(sys.argv[2], encoding="utf-8"))
raw = copy.deepcopy(f["raw"]); raw["trusted_state"] = '{"cards":{}}'
got = board.derive(raw)
assert got["actions"] == f["expected"]["actions"][0:6], json.dumps(got["actions"], ensure_ascii=False)
assert got["queue"]["ready"] == [], got["queue"]
want = [dict(x, reason="review not on origin/main") if (x["card"], x["reason"]) == ("T029", "ready to merge") else x
        for x in f["expected"]["queue"]["waiting"]]
assert got["queue"]["waiting"] == want, got["queue"]["waiting"]
ready = {l["path"]: l["ready"] for l in got["leads"]}
assert ready["/r/.claude/worktrees/lead-b"] == 0 and ready["/r/.claude/worktrees/lead-c"] == 0, got["leads"]
PYS

# T034 fix round 1) pure: a trusted card without pr takes no PR from the local report (R8', REQ-6 parity with the panel)
python3 - "$S" "$J" <<'PYS' && ok "T034: a trusted card without pr is not Ready from the local report" || bad "T034: a trusted card without pr became Ready from the local report"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
raw = json.load(open(sys.argv[2], encoding="utf-8"))["raw"]
t = json.loads(raw["trusted_state"]); t["cards"]["T029"].pop("pr")
raw["trusted_state"] = json.dumps(t)
d = board.derive(raw)
assert d["queue"]["ready"] == [], d["queue"]["ready"]
assert not [a for a in d["actions"] if a["kind"] == "merge"], d["actions"]
assert {"card": "T029", "verification": None, "reason": "review not on origin/main", "opened_by": "claude/lead-c", "last_round": ["qa r2 @d2d2d2d ACCEPT · by claude/lead-c", "security r2 @d2d2d2d CLEAN · by claude/lead-c"]} in d["queue"]["waiting"], d["queue"]["waiting"]
PYS

# T037 D1, D2) pure R8'': call 3 without refs/remotes/origin/HEAD (line removed, or only a branch of that name) trusts nothing
td(){ python3 - "$S" "$J" "$1" <<'PYS'
import copy, json, sys
sys.path.insert(0, sys.argv[1])
import board
f = json.load(open(sys.argv[2], encoding="utf-8"))
raw = copy.deepcopy(f["raw"])
lines = raw["for_each_ref"].split("\n")
hit = [i for i, l in enumerate(lines) if l.startswith("refs/remotes/origin/HEAD\t")]
assert len(hit) == 1, hit
if sys.argv[3] == "removed":
    del lines[hit[0]]
else:
    lines[hit[0]] = "refs/heads/" + lines[hit[0]]
raw["for_each_ref"] = "\n".join(lines)
got = board.derive(raw)
assert got["actions"] == f["expected"]["actions"][0:6], json.dumps(got["actions"], ensure_ascii=False)
assert got["queue"]["ready"] == [], got["queue"]
want = [dict(x, reason="review not on origin/main") if (x["card"], x["reason"]) == ("T029", "ready to merge") else x
        for x in f["expected"]["queue"]["waiting"]]
assert got["queue"]["waiting"] == want, got["queue"]["waiting"]
ready = {l["path"]: l["ready"] for l in got["leads"]}
assert ready["/r/.claude/worktrees/lead-b"] == 0 and ready["/r/.claude/worktrees/lead-c"] == 0, got["leads"]
PYS
}
td removed && ok "T037 R8'': derive without the origin/HEAD line: no Ready, no merge" || bad "T037 R8'': derive without the origin/HEAD line"
td renamed && ok "T037 R8'': derive with only refs/heads/refs/remotes/origin/HEAD: no Ready, no merge" || bad "T037 R8'': derive with only a branch named origin/HEAD"

# T037 D3) S1 _read_in: a regular file of at most 1 MiB, reached without a link, read without blocking; no fd left open
python3 - "$S" <<'PYS' && ok "T037 S1: _read_in rules (CRLF, 1 MiB, FIFO, links, bad paths, bad UTF-8, missing)" || bad "T037 S1: _read_in rules"
import os, shutil, signal, sys, tempfile
sys.path.insert(0, sys.argv[1])
import board
signal.alarm(10)
d = tempfile.mkdtemp()
try:
    def w(rel, data):
        with open(os.path.join(d, rel), "wb") as f:
            f.write(data)
    os.mkdir(os.path.join(d, "sub"))
    w("crlf.txt", b"a\r\nb"); w("cr.txt", b"a\rb"); w("max.txt", b"a" * 1048576); w("big.txt", b"a" * 1048577)
    w("bad.txt", b"\xff"); w("f.txt", b"hello"); w("sub/f.txt", b"in sub")
    os.mkfifo(os.path.join(d, "fifo"))
    os.symlink("f.txt", os.path.join(d, "link"))
    os.symlink("sub", os.path.join(d, "ld"))
    fds = len(os.listdir("/dev/fd"))
    assert board._read_in(d, "crlf.txt") == "a\nb"
    assert board._read_in(d, "cr.txt") == "a\nb"
    assert board._read_in(d, "f.txt") == "hello"
    assert board._read_in(d, "sub/f.txt") == "in sub"
    assert board._read_in(d, "max.txt") == "a" * 1048576
    assert board._read_in(d, "big.txt") is None
    assert board._read_in(d, "fifo") is None
    assert board._read_in(d, "link") is None
    assert board._read_in(d, "ld/f.txt") is None
    for rel in ("../x", "/etc/hosts", "a//b", "./f", "", "a\0b", "sub/", None):
        assert board._read_in(d, rel) is None, rel
    assert board._read_in(d, "bad.txt") is None
    assert board._read_in(d, "missing.txt") is None
    assert board._read_in(d, "sub/missing.txt") is None
    assert len(os.listdir("/dev/fd")) == fds, "an fd was left open"
finally:
    shutil.rmtree(d)
PYS

# T043 B1) K293/K294 raw input: default_branch takes the REQ-4 pattern or main; call 5 skips every .delix/card form; calls 4-6 carry --no-lazy-fetch
R="$(mktemp -d)"; R="$(cd "$R" && pwd -P)"
git init -q -b main "$R/r"
mkdir -p "$R/r/docs/delix"; printf '{"spec":"docs/delix/SPEC.md","cards":{}}\n' > "$R/r/docs/delix/STATE.json"
gc -C "$R/r" add -A && gc -C "$R/r" commit -q -m init
echo ".delix/" >> "$R/r/.git/info/exclude"
for n in plain idless link dangling dir fifo unreadable; do git -C "$R/r" worktree add -q -b "w-$n" "$R/$n" >/dev/null 2>&1; done
for n in idless link dangling dir fifo unreadable; do mkdir -p "$R/$n/.delix"; done
printf 'no card id\n' > "$R/idless/.delix/card"
printf 'docs/delix/tasks/T001-x.md\n' > "$R/target"; ln -s "$R/target" "$R/link/.delix/card"
ln -s "$R/missing" "$R/dangling/.delix/card"
mkdir "$R/dir/.delix/card"
mkfifo "$R/fifo/.delix/card"
printf 'x\n' > "$R/unreadable/.delix/card"; chmod 000 "$R/unreadable/.delix/card"
python3 - "$S" "$R" <<'PYS' && ok "T043 K293/K294: default_branch pattern, call 5 only without .delix/card in any form, --no-lazy-fetch on calls 4-6" || bad "T043 K293/K294: raw input rules"
import json, os, signal, sys
sys.path.insert(0, sys.argv[1])
import board
signal.alarm(60)
R = sys.argv[2]
K263 = ["git", "--no-optional-locks", "-c", "core.fsmonitor=false"]
STATE = ["--", "docs/delix/STATE.json"]
calls = []
real = board.subprocess.run
def run(argv, *a, **kw):
    calls.append((list(argv), kw.get("cwd")))
    return real(argv, *a, **kw)
board.subprocess.run = run
for value, want in (("-x", "main"), ("a b", "main"), ("a//b", "main"), ("a/", "main"), ("", "main"), (7, "main"),
                    ("trunk", "trunk"), ("release/1.2", "release/1.2")):
    with open(os.path.join(R, "r", "docs", "delix", "delix.json"), "w") as f:
        json.dump({"default_branch": value}, f)
    del calls[:]
    raw = board.git_raw(os.path.join(R, "r"))
    assert raw["default_branch"] == want, (value, raw["default_branch"])
    diffs = [(a, c) for a, c in calls if "diff" in a]
    assert sorted(c for a, c in diffs) == [os.path.join(R, "plain"), os.path.join(R, "r")], (value, diffs)
    status = [a for a, c in calls if "status" in a]
    assert len(status) == 8 and all(a == K263 + ["--no-lazy-fetch", "status", "--porcelain"] for a in status), (value, status)
    want_diff = K263 + ["--no-lazy-fetch", "diff", "--no-ext-diff", "--quiet", "origin/%s...HEAD" % want] + STATE
    assert all(a == want_diff for a, c in diffs), (value, diffs)
    logs = [a for a, c in calls if "log" in a]
    want_log = K263 + ["--no-lazy-fetch", "log", "-1", "--no-show-signature", "--format=%ct"] + STATE
    assert logs and all(a == want_log for a in logs), (value, logs)
    assert not [a for a, c in calls if {"rev-parse", "worktree", "for-each-ref"} & set(a) and "--no-lazy-fetch" in a], calls
PYS
chmod 600 "$R/unreadable/.delix/card"; rm -rf "$R"

# T043 B2) REQ-2, K291: a ready card with no worktree carries opened_by and its last round in the queue and the Markdown
python3 - "$S" "$J" <<'PYS' && ok "T043 REQ-2: a worktree-less ready card shows opened_by and both last-round records" || bad "T043 REQ-2: worktree-less ready card"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
f = json.load(open(sys.argv[2], encoding="utf-8"))
raw = json.loads(json.dumps(f["raw"]).replace("ACCEPT_WITH_NOTES", "ACCEPT"))
raw["source"] = "/r/.claude/worktrees/lead-b"
lines = ["qa r1 @2828282 ACCEPT · by claude/lead-b", "security r1 @2828282 \U0001F510 HUMAN_APPROVAL · by claude/lead-b"]
d = board.derive(raw)
assert d["queue"]["ready"] == [{"card": "T028", "pr": 58, "sha": "28" * 20, "opened_by": "claude/lead-b", "last_round": lines}], d["queue"]
assert {"card": "T028", "verification": None, "reason": "ready to merge", "opened_by": "claude/lead-b", "last_round": lines} in d["queue"]["waiting"], d["queue"]
md = board.git_sections(dict(d, project="/r"))
assert "- T028 · PR #58 · reviewed 2828282 · opened by claude/lead-b · last round " + "; ".join(lines) in md, md
assert "- T028 · ready to merge · opened by claude/lead-b · last round " + "; ".join(lines) in md, md
PYS

# T043 B3) K291 Markdown from the fixture as is: queue lines carry opened by and last round; a verification line does not
python3 - "$S" "$J" <<'PYS' && ok "T043 K291: Waiting on you and Ready to merge lines carry opened by and last round" || bad "T043 K291: queue Markdown lines"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
f = json.load(open(sys.argv[2], encoding="utf-8"))
md = board.git_sections(dict(board.derive(f["raw"]), project="/r"))
tail = " · opened by claude/lead-c · last round qa r2 @d2d2d2d ACCEPT · by claude/lead-c; security r2 @d2d2d2d CLEAN · by claude/lead-c"
for line in ("- T029 · ready to merge" + tail, "- T029 · PR #60 · reviewed d2d2d2d" + tail,
             "- T036 · no review record · opened by — · last round —", "- v-fix (verification) · verification FIX"):
    assert line in md, (line, md)
PYS

# T051 A) K297: on the 7-day idle path an escalated card's worktree gets no remove_worktree and the card stays under Waiting on you; an in_review one still gets it
python3 - "$S" "$J" <<'PYS' && ok "T051 K297: an idle escalated worktree gets no remove_worktree, an idle in_review one does" || bad "T051 K297: escalated worktree on the idle path"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
raw = json.load(open(sys.argv[2], encoding="utf-8"))["raw"]
raw["now"] += 30 * 86400
W = "/r/.claude/worktrees/"
rm = lambda d: {a["target"] for a in d["actions"] if a["kind"] == "remove_worktree"}
assert {W + "impl-30", W + "impl-39"} <= rm(board.derive(raw)), rm(board.derive(raw))
st = json.loads(raw["trusted_state"]); st["cards"]["T039"]["status"] = "escalated"; raw["trusted_state"] = json.dumps(st)
d = board.derive(raw)
assert W + "impl-30" in rm(d) and W + "impl-39" not in rm(d), rm(d)
lead = raw["worktrees"][W + "lead-c"]["files"]  # the lead's own STATE carries the same status (Waiting on you reads it)
st = json.loads(lead["docs/delix/STATE.json"]); st["cards"]["T039"]["status"] = "escalated"; lead["docs/delix/STATE.json"] = json.dumps(st)
d = board.derive(raw)
assert W + "impl-39" not in rm(d), rm(d)
assert any(e["card"] == "T039" and e["reason"] == "escalated" for e in d["queue"]["waiting"]), d["queue"]["waiting"]
PYS

# T051 B) K310: a tier 3 open card counts as approved only with write_gate's dated line, in the header before the first "\n## "
python3 - "$S" "$J" <<'PYS' && ok "T051 K310: only a dated Approved line in the header clears tier 3 approval" || bad "T051 K310: Approved line form"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
raw = json.load(open(sys.argv[2], encoding="utf-8"))["raw"]
files = raw["worktrees"]["/r/.claude/worktrees/lead-c"]["files"]
L = "# T038 - ci\n\n**\U0001F510 Approved:** "
def waits(text):
    files["docs/delix/tasks/T038-ci.md"] = text
    return any(e["card"] == "T038" and e["reason"] == "tier 3 approval" for e in board.derive(raw)["queue"]["waiting"])
assert not waits(L + "2026-11-04 user\n") and not waits(L + "2026-11-04 \u00c7a\u011fr\u0131\n## Scope\n")
for text in (L + "user\n", L + "2026-11-04\n", L + "2026-11-04 \n", L + "2026-11-04 \u3000user\n", L + "2026-11-04 \ufeffuser\n",
             L + "2026-11-04 \x1cuser\n", L + "\u0662\u0660\u0662\u0666-11-04 user\n",
             "# T038 - ci\n\n## Scope\n**\U0001F510 Approved:** 2026-11-04 user\n",
             "# T038 - ci\nx\r**\U0001F510 Approved:** 2026-11-04 user\n", "# T038 - ci\nx\u2028**\U0001F510 Approved:** 2026-11-04 user\n"):
    assert waits(text), repr(text)
PYS

# T051 C) K293: board.py takes the panel's rule; a .delix that cannot be listed but is a directory holds a card (call 5 skipped)
R="$(mktemp -d)"; R="$(cd "$R" && pwd -P)"
git init -q -b main "$R/r"
mkdir -p "$R/r/docs/delix"; printf '{"spec":"docs/delix/SPEC.md","cards":{}}\n' > "$R/r/docs/delix/STATE.json"
gc -C "$R/r" add -A && gc -C "$R/r" commit -q -m init
echo ".delix/" >> "$R/r/.git/info/exclude"
for n in none empty execonly file; do git -C "$R/r" worktree add -q -b "w-$n" "$R/$n" >/dev/null 2>&1; done
mkdir "$R/empty/.delix" "$R/execonly/.delix"; printf 'x\n' > "$R/file/.delix"; chmod 100 "$R/execonly/.delix"
python3 - "$S" "$R" <<'PYS' && ok "T051 K293: an exec-only .delix holds a card, an empty or file .delix none; call 5 follows" || bad "T051 K293: .delix listing rule"
import os, signal, sys
sys.path.insert(0, sys.argv[1])
import board
signal.alarm(60)
R = sys.argv[2]
root = os.geteuid() == 0  # root lists an exec-only directory
want = {"none": False, "empty": False, "execonly": not root, "file": False}
assert {n: board._card_present(os.path.join(R, n)) for n in want} == want
calls = []
real = board.subprocess.run
def run(argv, *a, **kw):
    calls.append((list(argv), kw.get("cwd")))
    return real(argv, *a, **kw)
board.subprocess.run = run
board.git_raw(os.path.join(R, "r"))
diffs = sorted(c for a, c in calls if "diff" in a)
assert diffs == sorted(os.path.join(R, n) for n in ["r"] + [n for n, v in want.items() if not v]), diffs
PYS
chmod 700 "$R/execonly/.delix"; rm -rf "$R"

# T086 B1) REQ-7: the registered lead opens "## Leads"; the fixture's lead-b and lead-c give the other-checkout warning
python3 - "$S" "$J" <<'PYS' && ok "T086 B1: Lead line and the 2-checkout warning" || bad "T086 B1: Lead line, warning"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
f = json.load(open(sys.argv[2], encoding="utf-8"))
lead = {"session": "local_abc", "title": "delixcrew | Lead \u2022 I", "since": "2026-12-02T10:00:00Z"}
md = board.git_sections(dict(board.derive(f["raw"]), project="/r", lead=lead))
i = md.index("## Leads")
assert md[i + 1] == "Lead: delixcrew / Lead \u2022 I \u00b7 local_abc \u00b7 since 2026-12-02T10:00:00Z  ", md[i + 1]
want = ("\u26a0 2 lead checkout(s) other than the main checkout carry open cards; "
        "the registered lead is delixcrew / Lead \u2022 I  ")
assert md[i + 2] == want, md[i + 2]
PYS

# T086 B2) REQ-7: without a lead record the line after "## Leads" is "Lead: not registered"
python3 - "$S" "$J" <<'PYS' && ok "T086 B2: no lead gives Lead: not registered" || bad "T086 B2: not registered"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
f = json.load(open(sys.argv[2], encoding="utf-8"))
md = board.git_sections(dict(board.derive(f["raw"]), project="/r"))
assert md[md.index("## Leads") + 1] == "Lead: not registered  ", md
PYS

# T086 B3) K593: only a non-main, not stale lead row with open cards counts toward the warning
python3 - "$S" <<'PYS' && ok "T086 B3: only non-main, not stale, open rows warn" || bad "T086 B3: warning count"
import sys
sys.path.insert(0, sys.argv[1])
import board
def row(path, main, stale, n):
    return {"path": path, "branch": "b", "main": main, "source": main, "spec_title": "s", "open": n, "waiting": 0,
            "ready": 0, "changed_at": None, "stale": stale}
rows = [row("/r", True, False, 5), row("/r/a", False, True, 3), row("/r/b", False, False, 0)]
lead = {"session": "s", "title": "t", "since": "x"}
md = board.git_sections({"project": "/r", "leads": rows, "lead": lead})
assert not [l for l in md if "lead checkout(s)" in l], md
rows[2]["open"] = 1
md = board.git_sections({"project": "/r", "leads": rows, "lead": lead})
assert [l for l in md if "lead checkout(s)" in l] == [
    "\u26a0 1 lead checkout(s) other than the main checkout carry open cards; the registered lead is t  "], md
PYS

# T086 B4) REQ-7 escaping: "|" and the line break go through cell(), the backtick through code()
python3 - "$S" <<'PYS' && ok "T086 B4: title with |, line break, backtick escaped" || bad "T086 B4: title escaping"
import sys
sys.path.insert(0, sys.argv[1])
import board
md = board.git_sections({"project": "/r", "lead": {"title": "a|b\nc`d", "session": "s", "since": "x"}})
assert md[md.index("## Leads") + 1] == "Lead: a/b cd \u00b7 s \u00b7 since x  ", md
PYS

# T086 B5) a malformed lead never raises: a non-dict is "not registered", a missing or non-str field is "?"
python3 - "$S" <<'PYS' && ok "T086 B5: non-dict lead, missing or non-str fields" || bad "T086 B5: malformed lead"
import sys
sys.path.insert(0, sys.argv[1])
import board
def first(lead):
    md = board.git_sections({"project": "/r", "lead": lead})
    return md[md.index("## Leads") + 1]
assert first("x") == "Lead: not registered  ", first("x")
nt = {"session": "s", "since": "x"}
assert first(nt) == "Lead: ? \u00b7 s \u00b7 since x  ", first(nt)
odd = {"title": ["t"], "session": {"a": 1}, "since": 3}
assert first(odd) == "Lead: ? \u00b7 ? \u00b7 since ?  ", first(odd)
PYS

# T086 B6) end to end: test 2's project (no lead) and a new project whose STATE carries a lead, with and without cards
B="$(mktemp -d)"; B="$(cd "$B" && pwd -P)"
git init -q -b main "$B" && mkdir -p "$B/docs/delix"
printf '%s\n' '{"spec": "docs/delix/SPEC.md", "lead": {"session": "local_b6", "title": "delixcrew | Lead",' \
  '"since": "2026-12-02T09:00:00Z"}, "cards": {}}' > "$B/docs/delix/STATE.json"
gc -C "$B" add -A && gc -C "$B" commit -q -m init
python3 - "$S" "$T" "$B" <<'PYS' && ok "T086 B6: Lead line on both collect() paths, --json" || bad "T086 B6"
import json, os, subprocess, sys
S, T, B = sys.argv[1:4]
run = lambda *a: subprocess.run([sys.executable, os.path.join(S, "board.py"), "--project"] + list(a),
                                stdout=subprocess.PIPE, universal_newlines=True, check=True).stdout
assert "\nLead: not registered  \n" in run(T), run(T)
line = "\nLead: delixcrew / Lead \u00b7 local_b6 \u00b7 since 2026-12-02T09:00:00Z  \n"
assert line in run(B), run(B)
lead = {"session": "local_b6", "title": "delixcrew | Lead", "since": "2026-12-02T09:00:00Z"}
assert json.loads(run(B, "--json"))["lead"] == lead
p = os.path.join(B, "docs", "delix", "STATE.json")
with open(p) as fh:
    d = json.load(fh)
d["cards"] = {"T001": {"role": "backend", "tier": 1, "status": "open"}}
with open(p, "w") as fh:
    json.dump(d, fh)
assert line in run(B) and json.loads(run(B, "--json"))["lead"] == lead, run(B)
PYS
rm -rf "$B"

# T086 B7) K599: no registered lead and a non-main, not stale lead row with open cards
python3 - "$S" <<'PYS' && ok "T086 B7: warning ends with no lead is registered" || bad "T086 B7: no lead"
import sys
sys.path.insert(0, sys.argv[1])
import board
rows = [{"path": "/r/x", "branch": "b", "main": False, "source": False, "spec_title": None, "open": 1, "waiting": 0,
         "ready": 0, "changed_at": None, "stale": False}]
md = board.git_sections({"project": "/r", "leads": rows})
i = md.index("## Leads")
want = ["Lead: not registered  ",
        "\u26a0 1 lead checkout(s) other than the main checkout carry open cards; no lead is registered  "]
assert md[i + 1:i + 3] == want, md
PYS

# Scan 10) a tier that is no integer: the text "1"-"3" is its number, else the card file's row, else the card waits
python3 - "$S" "$J" <<'PYS' && ok "scan 10: tier cases of the parity fixture" || bad "scan 10: tier cases"
import json, sys
sys.path.insert(0, sys.argv[1])
import board
F = "docs/delix/tasks/T001-x.md"
SHA = "a" * 40
def world(card, text=None, marker=None):
    st = json.dumps({"cards": {"T001": card}})
    files = {board.STATE_REL: st}
    if text is not None:
        files[F] = text
    if marker is not None:
        files[".delix/card"] = marker
    return board.derive({"default_branch": "main", "now": 1, "self": "/r", "source": "/r", "trusted_state": st,
                         "worktree_list": "worktree /r\nHEAD %s\nbranch refs/heads/main\n" % SHA,
                         "for_each_ref": "\n".join("%s\t%s\t\t\t1" % (r, SHA) for r in
                                                   ("refs/remotes/origin/HEAD", "refs/remotes/origin/card/t1")),
                         "worktrees": {"/r": {"status": "", "files": files}}})
fixture = json.load(open(sys.argv[2], encoding="utf-8"))
wrong = []
for c in fixture["tier_cases"]:
    card = dict({"status": "open"}, **({"file": F} if c["file"] else {}))
    if c["tier"] is not None:
        card["tier"] = c["tier"]
    got = "tier 3 approval" in [x["reason"] for x in world(card, c["text"])["queue"]["waiting"]]
    if got != c["waits"]:
        wrong.append(c["name"])
# the card file never lowers the review: without a STATE tier a merge still needs the security record
review = {"status": "in_review", "pr": 7, "file": F, "agents": [
    {"role": "implementer", "branch": "card/t1"}, {"role": "qa", "round": 1, "sha": SHA, "verdict": "ACCEPT"}]}
row = next(c["text"] for c in fixture["tier_cases"] if c["name"] == "unreadable text, card file 1")
if world(review, row)["queue"]["ready"] or not world(dict(review, tier=1), row)["queue"]["ready"]:
    wrong.append("security record")
assert not wrong, wrong
PYS

# Scan 10) end to end: git_raw reads the card file of an open card without a tier, and the table shows the same gate
X="$(mktemp -d)"; X="$(cd "$X" && pwd -P)"; git init -q -b main "$X"; mkdir -p "$X/docs/delix/tasks"
python3 - "$X" <<'PYS'
import json, os, sys
d = os.path.join(sys.argv[1], "docs", "delix")
cards, agents = {}, [{"role": "implementer", "by": "s"}]
for cid, tier in (("T001", "3"), ("T002", "2"), ("T003", None)):  # T02<n>: no file field
    cards[cid] = {"status": "open", "file": "docs/delix/tasks/%s-x.md" % cid, "agents": agents}
    cards["T01" + cid[-1]] = {"status": "open", "file": "docs/delix/tasks/T01%s-x.md" % cid[-1]}  # no ledger
    cards["T02" + cid[-1]] = {"status": "open", "agents": agents}
    for c in (cid, "T01" + cid[-1], "T02" + cid[-1]):
        with open(os.path.join(d, "tasks", c + "-x.md"), "w") as f:
            f.write("# %s - x\n" % c + ("" if tier is None else "\n| id | size | tier | role | wave | status |\n"
                    "|---|---|---|---|---|---|\n| %s | S | %s | docs | 1 | open |\n" % (c, tier)))
for cid, body in (("T031", "| T002 | S | 1 | docs | 1 | open |"),  # another card's row; own row in a later section
                  ("T032", "## Notes\n| T032 | S | 1 | docs | 1 | open |")):
    cards[cid] = {"status": "open"}
    with open(os.path.join(d, "tasks", cid + "-x.md"), "w") as f:
        f.write("# %s - x\n\n%s\n" % (cid, body))
json.dump({"cards": cards}, open(os.path.join(d, "STATE.json"), "w"))
PYS
python3 "$S/board.py" --project "$X" --json | python3 -c '
import json, sys
d = json.load(sys.stdin)
want = {"T031": True, "T032": True, "T001": True, "T002": False, "T003": True, "T011": True, "T012": False, "T013": True,
        "T021": True, "T022": False, "T023": True}
assert {c["id"]: "\U0001F510" in c["gates"] for c in d["cards"]} == want, d["cards"]
assert {x["card"] for x in d["queue"]["waiting"]} == {k for k, v in want.items() if v}, d["queue"]["waiting"]
' && ok "scan 10: card table and Waiting on you agree without a STATE tier" || bad "scan 10: end to end"

# Scan 13) an odd STATE.json or card file gives one warning line, never a traceback; the rest of the board is drawn
python3 - "$S" <<'PYS' && ok "scan 13: odd STATE and card files warn, exit 0" || bad "scan 13: odd input"
import json, os, subprocess, sys, tempfile
ROW = b"\n| id | size | tier | role | wave | status |\n|---|---|---|---|---|---|\n| T009 | S | 2 | docs | 1 | open |\n"
good = {"T002": {"status": "open", "tier": 2, "role": "docs"}}
def run(state, card=None):
    p = tempfile.mkdtemp()
    os.makedirs(p + "/docs/delix/tasks")
    with open(p + "/docs/delix/STATE.json", "wb") as f:
        f.write(state if isinstance(state, bytes) else json.dumps(state).encode())
    with open(p + "/docs/delix/tasks/T009-ok.md", "wb") as f:
        f.write(b"# T009 - ok\n" + ROW)
    if card is not None:
        with open(p + "/docs/delix/tasks/T001-x.md", "wb") as f:
            f.write(card)
    return subprocess.run([sys.executable, sys.argv[1] + "/board.py", "--project", p], capture_output=True, encoding="utf-8")
wrong = []
def check(name, r, says, *rows):
    err = r.stderr.splitlines()
    if r.returncode or len(err) != 1 or not err[0].startswith("warning: ") or says not in err[0] \
            or any("| %s |" % x not in r.stdout for x in ("T009",) + rows):
        wrong.append((name, r.returncode, r.stderr[-200:]))
check("top-level list", run([1]), "STATE.json")
check("STATE not UTF-8", run(b'{"spec": "\xfe"}'), "STATE.json")
check("STATE nested too deep", run(b"[" * 200000), "STATE.json")
check("cards is a list", run({"cards": ["T001"]}), "cards")
check("a card is a string", run({"cards": dict(good, T001="open")}), "T001", "T002")
check("a status is a list", run({"cards": dict(good, T001={"status": ["open"]})}), "T001", "T001", "T002")
check("waves is a number", run({"cards": good, "waves": 3}), "waves", "T002")
check("a wave is a number", run({"cards": good, "waves": [3, ["T002"]]}), "waves", "T002")
check("verifications is a number", run({"cards": good, "verifications": 3}), "verifications", "T002")
check("card file not UTF-8", run({"cards": good}, b"# T001 \xfe\n"), "T001-x.md", "T001", "T002")
r = run({"cards": good, "waves": [["T002", ["T009"]]], "verifications": [{"name": "v", "gates": ["x"]}]})
if r.returncode or r.stderr:
    wrong.append(("control", r.returncode, r.stderr[-200:]))
assert not wrong, "\n".join(map(str, wrong))
PYS

# Scan 16) a card id is T and three or more digits, as in run_card.py, wherever one is read
python3 - "$S" "$J" "$X" <<'PYS' && ok "scan 16: T1000 is read whole (board, lead, intake)" || bad "scan 16: four-digit card id"
import json, os, subprocess, sys
sys.path.insert(0, sys.argv[1])
import board, intake, lead, run_card
wrong = [c for c in json.load(open(sys.argv[2], encoding="utf-8"))["id_cases"]
         if board._card_id({"files": {".delix/card": c["marker"]}}) != c["card"]]
for name, res, texts in (("run_card", [run_card.CARD], ["%s"]), ("lead", [lead.CONFIRM], ["%s"]),
                         ("intake ref", intake.REF_RES, ["%s.R1", "%s.R1.2"]), ("intake covered", intake.COVERED_RES, ["%s"]),
                         ("intake work", intake.WORK_RES, ["%s"])):
    for cid, want in (("T001", True), ("T1000", True), ("T12", False)):
        for t in texts:
            if any(r.fullmatch(t % cid) for r in res) != want:
                wrong.append((name, t % cid))
X = sys.argv[3]
g = lambda *a: subprocess.run(["git", "-C", X, "-c", "user.email=t@t", "-c", "user.name=t"] + list(a), check=True, capture_output=True)
with open(X + "/docs/delix/STATE.json", "w") as f:
    json.dump({"cards": {"T100": {"status": "accepted", "tier": 1}, "T1000": {"status": "open", "tier": 1}}}, f)
with open(X + "/docs/delix/tasks/T1000-long.md", "w") as f:
    f.write("# T1000 - long\n")
g("add", "-A"); g("commit", "-q", "-m", "x")
g("worktree", "add", "-q", X + "/w1", "-b", "delix-T1000")  # no .delix/card: the branch name gives the card
rows = {c["id"]: c for c in board.collect(X)["cards"]}
if rows["T1000"]["file"] != "docs/delix/tasks/T1000-long.md" or not rows["T1000"]["worktree"] or rows["T100"]["worktree"]:
    wrong.append(("collect", rows["T1000"], rows["T100"]["worktree"]))
os.makedirs(X + "/w1/.delix")
with open(X + "/w1/.delix/card", "w") as f:
    f.write("docs/delix/tasks/T1000-long.md\n")
rows = {c["id"]: c for c in board.collect(X)["cards"]}
if not rows["T1000"]["worktree"] or rows["T100"]["worktree"]:
    wrong.append("collect marker")
assert not wrong, wrong
PYS
rm -rf "$X"

cd /; rm -rf "$T"; [ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
