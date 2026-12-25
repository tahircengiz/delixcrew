#!/usr/bin/env bash
# Path patterns of the write gate and the Bash gate: brackets, a leading ./ or /, a name without a folder in the card's
# Files list, and paths with parentheses there. Run: bash tests/path_match_tests.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; S="$ROOT/plugins/delixcrew/scripts"; FAIL=0
T="$(cd "$(mktemp -d)" && pwd -P)"
repo(){ # dir, protected_paths (JSON), approved (yes/no), Files lines → a card worktree root with existing files
  mkdir -p "$1" && git -C "$1" init -q && git -C "$1" symbolic-ref HEAD refs/heads/card/T001
  python3 - "$@" <<'PY'
import json, os, sys
root, protected, approved, files = sys.argv[1:5]
def put(p, t):
    p = os.path.join(root, p)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(t)
put("docs/delix/delix.json", json.dumps({"test_command": "true", "protected_paths": json.loads(protected),
                                         "test_paths": ["tests/**"]}))
put("docs/delix/tasks/T001-x.md", "# T001\n" + ("**🔐 Approved:** 2026-12-25 me\n" if approved == "yes" else "")
    + "\n## Files\n" + files + "\n\n## Don'ts\n")
for p in ("app/[id]/auth.ts", "app/[user-id]/auth.ts", "app/i/auth.ts", "app/v1/a.ts", "app/v3/a.ts", "infra/a",
          "infra/package.json", "infra/other.json", "infr/a", "ci/a", "web/ci/a", "web/package.json", "package.json", "tests/package.json",
          "tests/plain.test.ts", "tests/[id].test.ts", "tests/i.test.ts", "tests/(g)/a.test.ts", "tests/noted.test.ts",
          "tests/seen.test.ts", "tests/sub/a.test.ts", "web/.env.local", "src/free.ts"):
    put(p, "x\n")
PY
  git -C "$1" add -A && git -C "$1" -c user.name=t -c user.email=t@t commit -qm i
  mkdir "$1/.delix" && printf 'docs/delix/tasks/T001-x.md' > "$1/.delix/card"; }
gate(){ # script, repo, tool, value → hook output, then its exit code
  python3 -c 'import json,sys; k={"Bash":"command"}.get(sys.argv[2],"file_path"); print(json.dumps({"tool_name":sys.argv[2],"cwd":sys.argv[1],"tool_input":{k:sys.argv[3]}}))' "$2" "$3" "$4" \
    | python3 "$S/$1" 2>&1; echo "rc=$?"; }
check(){ # name, wanted (deny/allow), output
  got=other
  case "$3" in *'"permissionDecision": "deny"'*rc=0) got=deny;; rc=0) got=allow;; esac
  if [ "$got" = "$2" ]; then echo "✔ $1"; else echo "✘ $1 (expected $2): $(printf '%s\n' "$3" | tail -n 2 | cut -c1-200 | tr '\n' ' ')"; FAIL=1; fi; }
edit(){ check "$1" "$2" "$(gate write_gate.py "$3" Edit "$4")"; }
sh_(){ check "$1" "$2" "$(gate bash_gate.py "$3" Bash "$4")"; }

# 1: a bracket in a protected pattern is the character itself, and still a character class too
A="$T/a"; repo "$A" '["app/[id]/auth.*","app/v[12]/**","app/[[]id]/v[12].ts","infra/**",".env*"]' no ''
edit "1a [id] pattern protects the [id] folder"             deny  "$A" "app/[id]/auth.ts"
sh_  "1b the same for a Bash redirect"                      deny  "$A" "echo x > 'app/[id]/auth.ts'"
edit "1e a character class still works"                     deny  "$A" "app/v1/a.ts"
edit "1k [[] is one bracket next to a character class"      deny  "$A" "app/[id]/v1.ts"
edit "1f a file outside the class is free"                  allow "$A" "app/v3/a.ts"
edit "1g .env* still looks at the file name"                deny  "$A" "web/.env.local"
sh_  "1h .env* in Bash still looks at the file name"        deny  "$A" "echo x > web/.env.local"
edit "1i an ordinary file is free"                          allow "$A" "src/free.ts"
R="$T/r"; repo "$R" '["app/[user-id]/*.ts","infra/**"]' no ''  # r-i runs backwards: older Python cannot compile it
edit "1c a range that runs backwards protects its folder"   deny  "$R" "app/[user-id]/auth.ts"
edit "1d the patterns after that range still count"         deny  "$R" "infra/a"
edit "1j an ordinary file next to that range is free"       allow "$R" "src/free.ts"

# 2: a name without a folder in Files is the file at the root only
B="$T/b"; repo "$B" '["infra/**","infr/**","package.json","src/**"]' yes '- Modify: `package.json`, `*.json`, `infra/a`, `infr*`, `src`'
edit "2a the listed root file is open"                      allow "$B" "package.json"
edit "2b the same name in a protected folder is closed"     deny  "$B" "infra/package.json"
edit "2c the same name among the tests is closed"           deny  "$B" "tests/package.json"
edit "2d a glob without a folder stays at the root"         deny  "$B" "infra/other.json"
edit "2e a listed path with a folder is open"               allow "$B" "infra/a"
edit "2f a glob without a folder opens no folder"           deny  "$B" "infr/a"
edit "2g a listed folder name still opens the folder"       allow "$B" "src/free.ts"

# 8: brackets and parentheses in a path of the Files list
C="$T/c"; repo "$C" '[]' no '- Test: `tests/plain.test.ts`, `tests/[id].test.ts:3-9`
- Test: `tests/(g)/a.test.ts` (new cases, see `tests/seen.test.ts`), `tests/noted.test.ts` (note)
- Test: `./tests/sub/**`'
edit "8a a plain listed test is open"                       allow "$C" "tests/plain.test.ts"
edit "8b a listed test with [id] is open"                   allow "$C" "tests/[id].test.ts"
edit "8c [id] in Files is not a character class"            deny  "$C" "tests/i.test.ts"
edit "8d a listed test in a (group) folder is open"         allow "$C" "tests/(g)/a.test.ts"
edit "8e a path inside a note is still not listed"          deny  "$C" "tests/seen.test.ts"
edit "8f a path after a note is listed"                     allow "$C" "tests/noted.test.ts"
edit "8g a listed folder with ./ in front is open"          allow "$C" "tests/sub/a.test.ts"

# 9: ./ and / in front of a protected pattern mean the worktree root
D="$T/d"; repo "$D" '["./infra/**","/ci/**","/package.json"]' no ''
edit "9a ./infra/** protects infra"                         deny  "$D" "infra/a"
edit "9b /ci/** protects ci"                                deny  "$D" "ci/a"
sh_  "9c ./infra/** for a Bash redirect"                    deny  "$D" "echo x > infra/a"
edit "9d /ci/** is the root folder only"                    allow "$D" "web/ci/a"
edit "9e /package.json protects the root file"              deny  "$D" "package.json"
edit "9f /package.json is the root file only"               allow "$D" "web/package.json"

[ $FAIL -eq 0 ] && echo "ALL PASSED" || { echo "FAILED"; exit 1; }
