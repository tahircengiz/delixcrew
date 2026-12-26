#!/usr/bin/env bash
# Tools other than Write/Edit/Bash in a card worktree: denied unless delix.json allows them by name.
set -u; unset CLAUDE_PROJECT_DIR
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; S="$ROOT/plugins/delixcrew/scripts"; H="$ROOT/plugins/delixcrew/hooks/hooks.json"
T="$(mktemp -d)"; T="$(cd "$T" && pwd -P)"; FAIL=0; E='{}'
ok() { echo "✔ $1"; }; no() { echo "✘ $1: $2"; FAIL=1; }
g() { git -c user.name=t -c user.email=t@example.invalid -c init.defaultBranch=main "$@"; }
g init -q "$T/main"; mkdir -p "$T/main/docs/delix/tasks" "$T/main/web"; echo x > "$T/main/web/a"
echo '# T900' > "$T/main/docs/delix/tasks/T900-x.md"
cfg() { printf '%s\n' "$2" > "$T/$1/docs/delix/delix.json"; }
cfg main '{"protected_paths":["scripts/**"]}'
g -C "$T/main" add -A; g -C "$T/main" commit -qm init; g -C "$T/main" worktree add -q "$T/card" -b claude/card
mkdir "$T/card/.delix"; echo docs/delix/tasks/T900-x.md > "$T/card/.delix/card"
# gate <tool> <cwd> [tool_input]: the scripts that hooks.json selects for a PreToolUse call, as Claude Code picks them
gate() {
  python3 - "$H" "$1" "$2" "${3:-$E}" "${4:-PreToolUse}" <<'PY'
import json, os, re, subprocess, sys
h, tool, cwd, ti, event = sys.argv[1:]
out = []
for e in json.load(open(h))["hooks"].get(event, []):
    m = e["matcher"]
    hit = tool in re.split(r"[|,]", m) if re.fullmatch(r"[\w\- ,|]*", m) else re.search(m, tool)
    for k in e["hooks"] if hit else []:
        env = dict(os.environ, CLAUDE_PLUGIN_ROOT=os.path.dirname(os.path.dirname(h)))
        r = subprocess.run(["/bin/sh", "-c", k["command"]], env=env, capture_output=True, text=True,
                           input=json.dumps(dict(tool_name=tool, cwd=cwd, tool_input=json.loads(ti), hook_event_name=event)))
        out.append("%d %s%s" % (r.returncode, r.stdout, r.stderr) + ("" if k.get("onFailure") == "block" else " OPEN"))
print("\n".join(out) if out else "no hook")
PY
}
deny() { local o; o=$(gate "$2" "$3" "${5:-$E}" "${6:-PreToolUse}"); [[ "$o" == 0*'"deny"'*"$4"* && "$o" != *OPEN* ]] && ok "$1" || no "$1" "$o"; }
allow() { local o; o=$(gate "$2" "$3" "${4:-$E}" "${5:-PreToolUse}"); [[ "$o" == "0 " || "$o" == "no hook" ]] && ok "$1" || no "$1" "$o"; }
C="$T/card"; CANT="cannot check what"
deny  "G1 an MCP tool in a card worktree" mcp__fs__write_file "$C" "$CANT"
deny  "G2 the same below the root" mcp__fs__write_file "$C/web" "$CANT"
deny  "G3 a plugin's MCP tool" mcp__plugin_a_b__run "$C" "$CANT"
deny  "G4 EnterWorktree" EnterWorktree "$C" "$CANT"
deny  "G4b a subagent in its own worktree" Agent "$C" "$CANT" '{"prompt":"x","isolation":"worktree"}'
allow "G4c a subagent in this worktree" Agent "$C" '{"prompt":"x"}'
allow "G4d no card: a subagent in its own worktree" Agent "$T/main" '{"prompt":"x","isolation":"worktree"}'
deny  "G4e Workflow" Workflow "$C" "$CANT"
deny  "G5 PowerShell" PowerShell "$C" "$CANT"
deny  "G6 any tool_input shape" mcp__fs__write_file "$C" "$CANT" '{"file_path":["x"],"command":7}'
for t in mcp__ccd_turn__update_plan mcp__ccd_turn__wrap_up mcp__ccd_pr__get_status; do allow "G7 flow tool $t" $t "$C"; done
deny  "G8 a longer name than a flow tool" mcp__ccd_turn__wrap_up2 "$C" "$CANT"
allow "G9 no card: MCP" mcp__fs__write_file "$T/main"
allow "G10 no card: odd tool_input" mcp__fs__write_file "$T/main" '{"file_path":["x"]}'
for t in EnterWorktree Workflow PowerShell; do allow "G11 no card: $t" $t "$T/main"; done
cfg card '{"allowed_tools":["mcp__browser__*","mcp__db__read"]}'
allow "G12 allowed by a pattern" mcp__browser__click "$C"
allow "G13 allowed by its name" mcp__db__read "$C"
deny  "G14 not listed" mcp__db__write "$C" "$CANT"
deny  "G14b an entry without * is no prefix" mcp__db__read2 "$C" "$CANT"
deny  "G15 letter case counts" mcp__DB__read "$C" "$CANT"
cfg card '{"allowed_tools":["*","EnterWorktree","Agent","Workflow","PowerShell"]}'
for t in EnterWorktree Agent Workflow PowerShell; do
  deny "G16 the list never opens $t" $t "$C" "$CANT" '{"isolation":"worktree"}'; done
cfg card '{"allowed_tools":["mcp__[z-a]*","mcp__?__b"]}'
deny  "G20 only a last * is special" mcp__a__b "$C" "$CANT"
o=$(printf '{"cwd":"%s","tool_input":{"file_path":"%s"}}' "$T/main" "$T/q/F001.json" | DELIXCREW_FEEDBACK_DIR="$T/q" python3 "$S/write_gate.py")
[[ "$o" == *"feedback is sent only"* ]] && ok "G21 no tool name: the older rules still run" || no "G21 no tool name" "$o"
# raw <cwd>: the write hook with stdin as it is, for input that is not a well-formed call
raw() { (cd "$1" && python3 "$S/write_gate.py" 2>/dev/null); echo "rc=$?"; }
deep() { python3 -c 'import sys; n=300000; print("{\"tool_name\":\"mcp__a__b\",\"cwd\":\"%s\",\"tool_input\":{\"x\":%s1%s}}" % (sys.argv[1], "["*n, "]"*n))' "$1"; }
for d in "$C" "$T/main"; do
  for k in "not JSON" "no tool name" "nested too deep"; do
    case $k in not*) o=$(echo 'not json' | raw "$d");; no\ *) o=$(printf '{"cwd":"%s"}' "$d" | raw "$d");; *) o=$(deep "$d" | raw "$d");; esac
    if [[ "$d" == "$C" ]]; then [[ "$o" == *'"deny"'*"could not read"*rc=0 ]]; else [[ "$o" == rc=0 ]]; fi \
      && ok "G22 $k in ${d##*/}" || no "G22 $k in ${d##*/}" "$o"
  done
done
for j in '"tool_name":["x"]' '"tool_name":"Agent","tool_input":"x"'; do
  o=$(printf '{"cwd":"%s",%s}' "$C" "$j" | raw "$C")  # an exception: exit 1, which onFailure turns into a block
  [[ "$o" == rc=1 || "$o" == *'"deny"'* ]] && ok "G23 not allowed: $j" || no "G23 $j" "$o"; done
mkdir "$T/bin"; printf '#!/bin/sh\nexec sleep 30\n' > "$T/bin/git"; chmod +x "$T/bin/git"
o=$(PATH="$T/bin:$PATH" gate mcp__a__b "$C"); [[ "$o" == 0*'"deny"'* ]] && ok "G24 git without an answer" || no "G24 git" "$o"
for v in '"mcp__a__b"' null '[1]'; do cfg card "{\"allowed_tools\":$v}"
  deny "G17 allowed_tools $v" mcp__a__b "$C" "delix.json is missing"
  deny "G18 Bash with allowed_tools $v" Bash "$C" "delix.json is missing" '{"command":"ls"}'; done
cfg card "{"; deny "G19b delix.json that is not JSON" mcp__a__b "$C" "delix.json is missing"
rm "$C/docs/delix/delix.json"; deny "G19 no delix.json" mcp__a__b "$C" "delix.json is missing"
cfg card '{"protected_paths":["scripts/**"]}'
I='{"command":"echo x > scripts/a.py"}'
deny  "S1 a skill's injected command, protected path" Bash "$C" "protected path" "$I" PreSkillShellCommand
allow "S2 a skill's harmless injected command" Bash "$C" '{"command":"git status --short"}' PreSkillShellCommand
allow "S3 no card: injected command" Bash "$T/main" "$I" PreSkillShellCommand
deny  "S4 no card: the rules for every session" Bash "$T/main" "feedback is sent only" '{"command":"python3 feedback.py send F001"}' PreSkillShellCommand
# away <tool> <cwd> <project dir> [agent id] [tool_input]: a call of a session that stands in <project dir>
away() {
  python3 -c 'import json,sys; t,c,a,i=sys.argv[1:]; d=dict(tool_name=t,cwd=c,tool_input=json.loads(i)); d.update({"agent_id":a} if a else {}); print(json.dumps(d))' \
    "$1" "$2" "${4:-}" "${5:-$E}" | CLAUDE_PROJECT_DIR="$3" python3 "$S/$([[ $1 == Bash ]] && echo bash || echo write)_gate.py" 2>/dev/null; echo "rc=$?"; }
adeny() { [[ "$2" == *'"deny"'*"card's worktree"*rc=0 ]] && ok "$1" || no "$1" "$2"; }
apass() { [[ "$2" == rc=0 ]] && ok "$1" || no "$1" "$2"; }
cfg card '{"protected_paths":["scripts/**"],"allowed_tools":["mcp__db__read"]}'
g -C "$T/main" worktree add -q "$T/other" -b agent; O="$T/other"; W="{\"file_path\":\"$O/new.py\",\"content\":\"x\"}"
adeny "A1 a card session's subagent in another worktree: Write" "$(away Write "$O" "$C" a1 "$W")"
adeny "A2 the same: Bash" "$(away Bash "$O" "$C" a1 '{"command":"ls"}')"
adeny "A3 the same: an allowed MCP tool" "$(away mcp__db__read "$O" "$C" a1)"
adeny "A4 the same: Agent" "$(away Agent "$O" "$C" a1)"
adeny "A5 the session started below the root" "$(away Bash "$O" "$C/web" a1 '{"command":"ls"}')"
adeny "A6 in the main checkout" "$(away Bash "$T/main" "$C" a1 '{"command":"ls"}')"
adeny "A7 a call that cannot be read" "$(cd "$O" && { echo 'not json' | CLAUDE_PROJECT_DIR="$C" python3 "$S/write_gate.py" 2>/dev/null; echo "rc=$?"; })"
adeny "A7b the same: Bash" "$(cd "$O" && { echo 'not json' | CLAUDE_PROJECT_DIR="$C" python3 "$S/bash_gate.py" 2>/dev/null; echo "rc=$?"; })"
apass "A8 a subagent in the card's worktree" "$(away Bash "$C" "$C" a1 '{"command":"ls"}')"
apass "A9 the session has no card" "$(away Write "$O" "$T/main" a1 "$W")"
apass "A10 no project directory" "$(away Bash "$O" "" a1 '{"command":"ls"}')"
apass "A11 not a subagent" "$(away Bash "$O" "$C" "" '{"command":"ls"}')"
o=$(PATH="$T/bin:$PATH" away Write "$O" "$C" a1 "$W"); [[ "$o" == *'"deny"'*"git did not answer"* ]] && ok "A12 git without an answer" || no "A12 git" "$o"
mkdir "$O/.delix"; echo docs/delix/tasks/T900-x.md > "$O/.delix/card"
adeny "A13 in another card's worktree" "$(away Bash "$O" "$C" a1 '{"command":"ls"}')"
apass "A14 another card's own subagent" "$(away Bash "$O" "$O" a1 '{"command":"ls"}')"
mkdir "$T/empty"
for m in EnterWorktree PreSkill; do
  c=$(python3 -c 'import json,sys; h=json.load(open(sys.argv[1]))["hooks"]; print([e for k in h for e in h[k] if sys.argv[2] in k + e.get("matcher","")][0]["hooks"][0]["command"])' "$H" $m 2>/dev/null)
  err=$(env -i PATH="$T/empty" CLAUDE_PLUGIN_ROOT="$ROOT" /bin/sh -c "${c:-exit 0}" </dev/null 2>&1); rc=$?
  [[ $rc -eq 2 && "$err" == "delixcrew: python3 not found"* ]] && ok "N1 no python3: $m blocks" || no "N1 no python3: $m" "rc=$rc $err"
done
exit $FAIL
