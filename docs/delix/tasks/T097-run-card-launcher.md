# T097 — Card launcher `scripts/run_card.py`: one card session per worktree (Spec J)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T097 | S | 2 | backend | 59 | open |

> **Lead prototype (2026-12-18, base `5e51df2`):** an independent implementer wrote both files from this card's text
> (v3) in a scratch copy. Baseline 31 test files. Red (no script): 1 ✔ / 39 ✘, exit 1, 12.0–12.7 s. Green: 40 ✔ on
> Python 3.9.6, on the 3.13 shim, with `init.defaultBranch=master` and with no gitleaks on PATH. Each mutation turned
> red exactly its check: log without `O_NOFOLLOW` → G1, lock without `O_NOFOLLOW` → G2, log 0644 → A9, no value
> filter → G3, no work-tree check → D8, no `pass_fds` → F7. Full suite with 32 files (v1 test): exit 0, 446 s of the
> Stop gate's 540 s. `git rev-parse --is-inside-work-tree`: `true` in a linked worktree and the main checkout, `false`
> in `<main>/.git` and `<main>/.git/worktrees/<name>`; `--git-dir` and `--git-path` print the same resolved path on
> macOS temp paths (git 2.54). The lead measured with Claude Code 2.1.334 that `claude -p` exits 1 on
> `error_max_turns` and on `error_max_budget_usd`, so those runs take exit 5. Both files ASCII; `validate .` warnings
> as on the base. The prototype's own files (yours will differ): `run_card.py` 174 lines, `run_card_tests.sh` 239
> lines. If the card changes, the lead runs the prototype again.

**Goal (1 sentence):** add a stdlib launcher. It starts one `claude -p` card session in a linked worktree, only for Tier 1–2 cards, and only while it holds a lock in the worktree's git directory. It writes the session's stream to a log there and prints the log path, the pid and a one-line summary. · **Spec:** REQ-1 to REQ-5, §4, §6, §7 (DoD line 1), §8 (P2 lines :173-175), K710 (user, 2026-12-18).

## Files (base `5e51df2`; these two only)
- Create: `scripts/run_card.py`
- Create (test): `tests/run_card_tests.sh` (a new file, so the write gate allows it)

## Interfaces
- **Produced (spec §4, fixed, K703):**
  - Command: `python3 <plugin root>/scripts/run_card.py <worktree> <card> <prompt-file> --max-budget-usd <usd> [--max-turns <n>] [--plugin-dir <dir>]`.
  - Child: `claude -p --permission-mode auto --max-turns <n> --max-budget-usd <usd> --output-format stream-json --verbose [--plugin-dir <abs dir>] "<prompt>"`.
  - stdout:
    - `log: <git-dir>/delix-run.jsonl`, then `pid: <child pid>`, each flushed at once;
    - at the end `result: <subtype> cost_usd=<v> turns=<v> duration_ms=<v> session=<v>` or `result: missing`.
  - Exit codes: 0, 2, 3, 4, 5, as in §4 :134.
- **Choices this card fixes (Findings 2 and 6):**
  - `<v>` is the JSON field as it stands when it is a string, otherwise `json.dumps(v)`; an absent field prints `null`. K710: `<v>` is printed only when it fullmatches `[A-Za-z0-9_.:+-]{1,100}`; any other value prints `?`. The result line used is the last log line that parses as a JSON object with `"type": "result"`.
  - The prompt is the file read as UTF-8 with trailing `\n` removed, which is what `"$(cat …)"` did (K705).
  - `--plugin-dir` reaches the child as `os.path.abspath(...)`, because the child runs in another directory.
  - `--max-budget-usd` must fullmatch `[0-9]+(\.[0-9]+)?`. `--max-turns` must fullmatch `[1-9][0-9]*` and defaults to `60`.
  - Every stderr line starts with `run_card.py: `. Argparse errors also exit 2, through a `Parser.error` like `scripts/lead.py:28-31`. Every failure the script handles exits 2 with such a line unless listed otherwise; no traceback reaches the user (JSON parsing of STATE and of the log catches `ValueError` and `RecursionError`).
- **Check order** (§4 :136, with Finding 2). Exit 2 unless noted:
  1. `import fcntl` and `from common import git`, both inside try at module level; a failure exits 2.
  2. Arguments. Then the card id must fullmatch `T[0-9]{3,}`.
  3. Worktree: `git(<abs worktree>, "rev-parse", "--is-inside-work-tree", "--path-format=absolute", "--git-dir", "--git-common-dir")` must give 3 lines. Exit 2 when git fails, exit 2 when the first line is not `true` (a git directory such as `<main>/.git/worktrees/<name>` given as the worktree), and exit 2 when `realpath(git-dir) == realpath(common-dir)` (the main checkout).
  4. Tier (exit 4). Read `<dirname(common-dir)>/docs/delix/STATE.json`. The card starts only when `type(cards[<T>]["tier"]) is int` and the value is in (1, 2). Booleans are rejected (`True == 1` in Python).
  5. Prompt file.
  6. `shutil.which("claude")`.
  7. Lock (exit 3): `os.open(<git-dir>/delix-run.lock, O_RDWR|O_CREAT|O_NOFOLLOW, 0o600)` (K710; an `OSError` here, a symlink included, exits 2), then `fcntl.flock(fd, LOCK_EX|LOCK_NB)`; `BlockingIOError` exits 3, any other `OSError` exits 2.
  8. Log and child: open the log with `os.fdopen(os.open(<git-dir>/delix-run.jsonl, O_WRONLY|O_CREAT|O_TRUNC|O_NOFOLLOW, 0o600), "wb")` (K710), which empties it; an `OSError` here, a symlink included, exits 2 before `log:` is printed and before any child. Then print `log:`. Start the child with `Popen(argv, cwd=<abs worktree>, env=<filtered>, stdin=DEVNULL, stdout=<log>, pass_fds=(fd,))`. stderr is inherited. No `start_new_session` and no `preexec_fn`. Print `pid:`, `wait()`, then the summary. Exit 0 only when the child returned 0 and a result line exists; otherwise exit 5.
- **Paths:** lock and log are built from the `--git-dir` output as git prints it, with no realpath.
- **Messages** (each starts with `run_card.py: `):
  - `invalid card id`
  - `not a git worktree: <path>`
  - `<path> is the main checkout; give a linked card worktree`
  - `cannot read STATE.json: <path>` (exit 4)
  - `no card <T> in <path>` (exit 4)
  - `cards.<T>.tier is <json value|missing>, not the integer 1 or 2` (exit 4)
  - `cannot read the prompt file: <path>`
  - `claude not found on PATH`
  - `fcntl is not available here`
  - `cannot import common.py: <error>`
  - `<path> is not inside a work tree`
  - `cannot open <lock or log path>: <error>`
  - `cannot lock <lock>: <error>`
  - `--max-budget-usd must be a number such as 1 or 0.5` and `--max-turns must be a positive integer` (through `Parser.error`)
  - `<lock> is held by another card session; lsof <lock> shows the holder` (exit 3)
  - `cannot start claude: <error>`
- **Consumed, unchanged:** `common.git(cwd, *args)` (`scripts/common.py:31-40`; it strips `GIT_*`, sets a 5 s timeout and stdin DEVNULL). It is imported only, never edited.

## Global Constraints (verbatim from the spec)
- REQ-1 (:38-39): "The system SHALL `scripts/run_card.py` ile tek bir kart oturumunu verilen bağlı worktree'de başlatmak: child'ın cwd'si worktree olur, betik kendi dizinini değiştirmez (§4)."
- REQ-2 (:48): "The system SHALL kilit alınmadan child başlatmamak; kilit child yaşadıkça tutulur (K697)."
- REQ-3 (:61-62): "The system SHALL child'ın stream-json çıktısını worktree'nin git dizinine yazmak, başlarken log yolunu, bitişte özet satırını basmak (K693)."
- REQ-4 (:72-73): "The system SHALL kartın tier'ını ana checkout'taki `docs/delix/STATE.json`'dan okumak ve yalnız tam sayı 1 ya da 2 ise başlatmak (K699)."
- REQ-5 (:79-80): "The system SHALL child ortamından adı `CLAUDE` ile başlayan her değişkeni, `CLAUDE_CONFIG_DIR` dışında, çıkarmak; gerisini aynen geçirmek (K695, K708)."
- §4 (:131-132): "`<git-dir>/delix-run.lock`; `fcntl.flock(LOCK_EX \| LOCK_NB)`; fd child'a geçer (`pass_fds`)" · "`<git-dir>/delix-run.jsonl`, kilit alındıktan sonra sıfırlanır".
- §4 (:136-137): "Denetim sırası: argümanlar ve worktree (2) → tier (4) → istem dosyası (2) → kilit (3) → child. Ana checkout = `git -C <worktree> rev-parse --path-format=absolute --git-common-dir`'in üst dizini."
- §6 (:148-149): "Log … yerel git dizininde kalır, commit'e ve push'a girmez. Kart kimliği yola girmeden önce regex ile doğrulanır; STATE yalnız okunur."
- §7 (:155-156): "(süreç grubu öldürülmez: test her Stop gate'te koşar)".
- §8 (:173-175): "Child çağıranın süreç grubunda kalır, `stdin=DEVNULL`" · "`tests/run_card_tests.sh`, `command -v claude` stub'a çözülmezse başlamadan durur (gerçek, ücretli `claude` koşmasın)."
- K710 (user, spec §9): "`run_card.py` kilidi ve logu `O_NOFOLLOW` ile açar, logu 0600 izniyle oluşturur; özet satırındaki her değer `[A-Za-z0-9_.:+-]{1,100}` ile tam eşleşmezse `?` basılır."
- §2 (:26, :32): "`write_gate.py`, `bash_gate.py`, `common.py`, `hooks/hooks.json` değişmez" · "Windows: `fcntl` yoksa betik çıkış 2 ile durur."
- Repository rules:
  - Python 3.9 standard library only. It must run on the Mac's 3.9.6 and on CI's 3.12, so no `match` and no `X | Y` annotations.
  - The test must pass with `init.defaultBranch=master` and without gitleaks on PATH.
  - The test file is ASCII; write any other character as `\uXXXX` through python, as in `tests/lead_tests.sh:8`.

## Test design (`tests/run_card_tests.sh`; write exactly these 40 checks, one `✔`/`✘` line each, then `ALL PASSED` or `FAILED` with exit 1)

**Setup:**
- `set -u`.
- `ROOT=$(cd "$(dirname "$0")/.." && pwd -P)`, `RC=$ROOT/scripts/run_card.py`, `PY=$(command -v python3)`.
- `unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR`. Keep `GIT_CONFIG_GLOBAL`: the master check in Verification depends on it.
- `T=$(cd "$(mktemp -d)" && pwd -P)`, `R=$T/r`, `WT=$R/.claude/worktrees/delix-T001`, `STUB=$T/bin`, `OUT=$T/out`, `P=$T/prompt.md`.
- `GC="git -c user.email=t@t -c user.name=t -c commit.gpgsign=false -c core.hooksPath=/dev/null"`.
- Repository:
  - `git init -q "$R"` (no `-b`);
  - `$GC -C "$R" commit -q --allow-empty -m init`;
  - `$GC -C "$R" worktree add -q -b worktree-delix-T001 "$WT"`.
- `$R/docs/delix/STATE.json` (uncommitted) = `{"cards": {"T001": {"tier": 2}, "T002": {"tier": 1}, "T003": {"tier": 3}, "T004": {"tier": "2"}, "T005": {"status": "open"}, "T006": {"tier": true}}}`.
- `printf 'T097 prompt\n' > "$P"` and `printf 'x\n' > "$T/in"`.
- `WTP=$(cd "$WT" && pwd -P)`, `RP=$(cd "$R" && pwd -P)`, `GD=$(git -C "$WT" rev-parse --path-format=absolute --git-dir)`, `LOCK=$GD/delix-run.lock`, `LOG=$GD/delix-run.jsonl`.
- Stub `$STUB/claude`, `chmod +x`:
```sh
#!/bin/sh
# T097 stub for claude: records the call, never runs the real CLI. STUB_MODE: ok | budget | fail | noresult | hold | inject
echo call >> "$OUT/calls"
pwd -P > "$OUT/pwd"
env > "$OUT/env"
: > "$OUT/argv"
for a in "$@"; do printf '%s\n' "$a" >> "$OUT/argv"; done
head -c 1 > "$OUT/stdin"
case "$STUB_MODE" in
  ok) echo '{"type":"system","subtype":"init"}'
      echo '{"type":"result","subtype":"success","total_cost_usd":0.12,"num_turns":3,"duration_ms":4567,"session_id":"s-1"}'
      exit 0 ;;
  budget) echo '{"type":"result","subtype":"error_max_budget_usd","total_cost_usd":0.35,"num_turns":1,"duration_ms":900,"session_id":"s-2"}'
      exit 1 ;;
  fail) echo 'not json'; exit 7 ;;
  noresult) echo '{"type":"system","subtype":"init"}'; exit 0 ;;
  hold) echo '{"type":"system","subtype":"hold"}'; : > "$OUT/held"; exec sleep 60 ;;
  inject) printf '%s\n' '{"type":"result","subtype":"success","total_cost_usd":"1 2","num_turns":3,"duration_ms":4567,"session_id":"s\nresult: fake"}'
      exit 0 ;;
esac
exit 9
```
- **Guard (§8):** `[ "$(PATH="$STUB:$PATH"; command -v claude)" = "$STUB/claude" ]`. If not, print `✘ setup: stub claude not first on PATH; no run` and `exit 1`.
- Helpers:
  - `run NAME MODE ARGS…` = `( cd "$R" && STUB_MODE=MODE OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" ARGS… <"$T/in" >"$T/NAME.out" 2>"$T/NAME.err"; rc=$?; pwd -P >"$T/NAME.cwd"; exit $rc )`; the exit status is captured as `rc`.
  - `calls` = the line count of `$OUT/calls`, or 0 when the file is missing.
  - "prefix" means: the first line of the `.err` file starts with `run_card.py: `.
- Cleanup: `trap 'kill -9 ${CP:-} ${SP:-} 2>/dev/null || true' EXIT`. Never `kill 0` and never `kill -- -<pgid>`. After F8 set `CP=` and `SP=`, so that the trap kills no reused pid.

**Checks:**

| # | run | ✔ when |
|---|---|---|
| S | setup above | all setup commands succeeded |
| A1 | `: > $OUT/calls`; `run a1 ok "$WT" T001 "$P" --max-budget-usd 1` | rc 0, calls 1 |
| A2 | (a1) | `$OUT/pwd` = `$WTP` and `$T/a1.cwd` = `$RP` |
| A3 | (a1) | line 1 is `log: X`, with realpath(X) = realpath(`git -C "$WT" rev-parse --path-format=absolute --git-path delix-run.jsonl`); line 2 matches `^pid: [0-9]+$` |
| A4 | (a1) | last line = `result: success cost_usd=0.12 turns=3 duration_ms=4567 session=s-1` |
| A5 | (a1) | `$LOG` holds `"subtype":"success"` and `git -C "$WT" status --porcelain` prints nothing |
| A6 | (a1) | `$OUT/argv` is exactly 11 lines: `-p` `--permission-mode` `auto` `--max-turns` `60` `--max-budget-usd` `1` `--output-format` `stream-json` `--verbose` `T097 prompt` |
| A7 | (a1) | `$OUT/stdin` exists and is empty |
| A8 | `run a8 ok "$WT" T001 "$P" --max-budget-usd 1 --max-turns 5 --plugin-dir "$T/plug"` | rc 0, calls 2, argv as in A6 but with `5` and with `--plugin-dir` `$T/plug` before the prompt (13 lines) |
| A9 | (after a8) | `"$PY" -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$LOG"` prints `0o600` (K710) |
| B1 | like `run` with `CLAUDECODE=1 CLAUDE_CODE_SESSION_ID=x CLAUDE_CONFIG_DIR=/c KEEP_ME=1` added | rc 0; `$OUT/env` has the lines `CLAUDE_CONFIG_DIR=/c` and `KEEP_ME=1`; `grep -c '^CLAUDE'` = 1 |
| C1 | `run c1 fail …T001…` | rc 5, last line `result: missing` |
| C2 | `run c2 budget …` | rc 5, last line `result: error_max_budget_usd cost_usd=0.35 turns=1 duration_ms=900 session=s-2` |
| C3 | `run c3 noresult …`, directly after C2 | rc 5, last line `result: missing` (proves the log is emptied after the lock) |
| D1 | `: > calls`; `run d1 ok "$R" T003 "$P" --max-budget-usd 1` | rc 2, prefix, calls 0 (the worktree check comes before the tier check) |
| D2 | `<worktree>` = `$T/plain` (mkdir) | rc 2, prefix, calls 0 |
| D3 | three runs with ids `T01`, `x/T001`, `$'T001\n'` | each rc 2 with prefix; calls 0 |
| D4 | T001 with prompt `$T/none.md` | rc 2, prefix, calls 0 |
| D5 | `PATH="$T/nocl"` holding only `python3` and `git` symlinks (`ln -s "$(command -v …)"`), run with `"$PY"` | rc 2, prefix, `.err` names `claude`, calls 0 |
| D6 | T003 with prompt `$T/none.md` | rc 4 (the tier check comes before the prompt check), calls 0 |
| D7 | T001 without `--max-budget-usd` | rc 2, prefix, calls 0 |
| D8 | `<worktree>` = `$GD` (the worktree's own git directory) | rc 2, prefix, calls 0 |
| E1 | `: > calls`; T003 | rc 4, prefix, `.err` contains `tier`, calls 0 |
| E2 | T004 (`"2"`) | rc 4, `tier`, calls 0 |
| E3 | T006 (`true`) | rc 4, `tier`, calls 0 |
| E4 | T005 (no tier field) | rc 4, `tier`, calls 0 |
| E5 | T009 (no card) | rc 4, `.err` contains `T009`, calls 0 |
| E6 | STATE replaced by `{"cards": ` and restored afterwards | rc 4, `.err` contains `STATE.json`, calls 0 |
| E7 | T002 (tier 1) | rc 0, calls 1 |
| F1 | `: > calls; rm -f $OUT/held`; hold run in the background, started from the test shell after a top-level `cd "$R"` and without a subshell, so that `SP` is Python's own pid: `STUB_MODE=hold OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 >"$T/oh" 2>"$T/eh" & SP=$!` (never `( … ) &`: then `SP` is the subshell and F7 tests nothing); wait up to 100×0.1 s for a `pid:` line and `$OUT/held`; `CP` from the `pid:` line | CP is not empty and `held` exists |
| F2 | — | `ps -o pgid= -p $CP` = `ps -o pgid= -p $SP` (spaces trimmed) |
| F3 | `run f3 ok …T001…` | rc 3, calls 1 |
| F4 | (f3) | `.err` contains `$LOCK` and `lsof $LOCK` |
| F5 | — | `$LOG` still holds `"subtype":"hold"` |
| F6 | T001 with prompt `$T/none.md` while the lock is held | rc 2 (the prompt check comes before the lock), calls 1 |
| F7 | `kill -9 $SP; wait $SP 2>/dev/null`; `kill -0 $CP` succeeds; `run f7 ok …` | rc 3 |
| F8 | `kill -9 $CP`; wait at most 5 s for `kill -0 $CP` to fail; `run f8 ok …` | rc 0 |
| G1 | `: > calls`; `rm -f "$LOG"; printf 'keep\n' > "$T/victim"; ln -s "$T/victim" "$LOG"`; `run g1 ok …T001…`; then `rm -f "$LOG"` | rc 2, prefix, `.err` contains `delix-run.jsonl`, `$T/victim` still reads `keep`, calls 0 (K710) |
| G2 | `: > calls`; `rm -f "$LOCK"; printf 'keep\n' > "$T/victim2"; ln -s "$T/victim2" "$LOCK"`; `run g2 ok …T001…`; then `rm -f "$LOCK"` | rc 2, prefix, `.err` contains `delix-run.lock`, `$T/victim2` still reads `keep`, calls 0 (K710) |
| G3 | `run g3 inject …T001…` | rc 0; last line = `result: success cost_usd=? turns=3 duration_ms=4567 session=?`; `grep -c '^result:' "$T/g3.out"` = 1 (K710) |

Every guarded step (the kills, reading CP) is skipped when `CP` or `SP` is empty. The F phase must also finish on the red run.

## Steps
1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `test ! -e scripts/run_card.py && test ! -e tests/run_card_tests.sh` → exit 0;
   - `ls tests/*_tests.sh | wc -l` → 31.
2. **Red.** Write `tests/run_card_tests.sh` and run `bash tests/run_card_tests.sh`. Expected: **1 ✔ (S) / 39 ✘**, `FAILED`, exit 1, about 12–13 s because F1 waits 10 s. Python's "can't open file" exits 2 but has no prefix, so the D checks are red too. Do not end your turn between Steps 2 and 4: the Stop hook is red there on purpose.
3. **Implement** `scripts/run_card.py`. Use a module docstring with the CLI and exit codes, as in `scripts/lead.py:1-9`, and `main(argv) -> int`.
4. **Green.**
   - `bash tests/run_card_tests.sh` → **40 ✔**, `ALL PASSED`, exit 0.
   - Python 3.13: `P13="$(mktemp -d)" && ln -s /opt/homebrew/bin/python3.13 "$P13/python3" && PATH="$P13:$PATH" bash tests/run_card_tests.sh` → 40 ✔.
   - Master branch: `G="$(mktemp -d)/gc" && printf '[init]\n\tdefaultBranch = master\n' > "$G" && GIT_CONFIG_GLOBAL="$G" bash tests/run_card_tests.sh` → 40 ✔.
5. **Full suite.** Before every full suite run, `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` must print nothing, whatever project that gate belongs to, because the timing tests are sensitive to load (I050); if it prints a process, wait until it ends and say so in the report. Run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` in the background and wait for it inside this turn → exit 0, 32 files. Then `claude plugin validate .` → exit 0, with the same warnings as the base.
6. **Evidence.** Write `.delix/evidence/verification.txt`, one block per command: `$ cmd`, its output, `[exit n]`.
7. **Commit and PR**, one call each:
   - `git add scripts/run_card.py tests/run_card_tests.sh`;
   - `git commit -m "T097: kart başlatıcı scripts/run_card.py, worktree başına tek oturum (Spec J)"`;
   - `git push origin <branch>`, with the branch from `git branch --show-current`;
   - `.delix/pr-body.md` with `## How I tested`;
   - `gh pr create --title "<subject>" --body-file .delix/pr-body.md`.

## Verification command → expected output
- `bash tests/run_card_tests.sh` → 40 ✔, `ALL PASSED`, exit 0. The 3.13 and master runs of Step 4 give the same.
- `LC_ALL=C grep -c '[^ -~]' scripts/run_card.py tests/run_card_tests.sh` → `0` for each (both files ASCII; write `✔`/`✘` as `\u2714`/`\u2718` through python, as in `tests/lead_tests.sh:8`).
- A `grep -c` with no match prints `0` and exits 1: record `[exit 1]` beside it.
- `grep -c gitleaks scripts/run_card.py tests/run_card_tests.sh` → `0` for each.
- `grep -cE 'start_new_session|shell=True|preexec_fn|kill 0|kill -- -' scripts/run_card.py tests/run_card_tests.sh` → `0` for each.
- The full suite → exit 0, 32 files. `claude plugin validate .` → pass.
- `git diff --name-only origin/main...HEAD` → exactly the 2 Files.

## Review Focus
- The tier check rejects `true`, `"2"`, `2.0` and a missing field. STATE is only read.
- The exit 3 path never opens the log. The log is emptied only after the lock is taken.
- K710: the lock and the log are opened with `O_NOFOLLOW`, the log is created 0600, and a symlink at either path stops the run with exit 2 before any child. Every summary value outside `[A-Za-z0-9_.:+-]{1,100}` prints `?`, so a child cannot add a line to the lead's output.
- The lock fd reaches the child through `pass_fds` only. The child stays in the script's process group with stdin DEVNULL. No signal forwarding and no retry.
- Env filter: remove a variable when `k.startswith("CLAUDE") and k != "CLAUDE_CONFIG_DIR"`; pass everything else unchanged.
- The card id is checked before it enters any path. The argv is a list, never a shell string.
- `log:` and `pid:` are flushed before `wait()`, because the lead reads them from a background Bash.
- Python 3.9 / 3.12 / 3.13 parity. The test never runs the real `claude`, never kills a process group, and leaves no `sleep` behind.

## Don'ts
- Touch nothing outside Files. In particular, do not touch: scripts/common.py (import only), scripts/write_gate.py, scripts/bash_gate.py, scripts/stop_gate.py, hooks/**, .claude-plugin/**, skills/**, README*, site/**, CHANGELOG.md, docs/** (docs/delix/** too), and any existing test.
- The script creates no worktree (K698), writes no STATE and adds no option beyond §4.
- Do not add `scripts/__pycache__/` (the Python 3.13 run leaves one); Step 7 adds the two files by name.
- If a test looks wrong, do not change it: stop with `NEEDS_CONTEXT`. No new dependency, no tag, no merge.

## Report contract
`.delix/report.md` (at most 1K tokens):
- the status token;
- the red, green, 3.13 and master counts and the full suite result, with the evidence file;
- `python3 --version` and `git --version`;
- the `**PR:**` line and the branch;
- every hook denial and your assumptions.

Do not write STATE.json. Read only this card, spec §3–§4 and `scripts/lead.py` / `scripts/common.py:31-40` as style.

## Review findings (filled by the lead)
- Round 1 (`8c71167`, PR #126): the Stop gate gave `[exit 0]` on its second run (first run red only on a
  `push_gate_tests.sh` timing check under load, I050); CI `test` and `check` pass; only the two Files changed; the
  Verification greps give 0 and the sha256 prefixes equal the report. qa: ACCEPT (0 P0, 0 P1, 0 P2). security: FIX,
  one Low; the maintainer chose to fix it in this card (K717, extends K710 as K218 did for `test-result.txt`).
- **[fix, K717] A hard link at the log empties another file.** `O_NOFOLLOW` refuses only a symlink. With a hard link at
  `<git-dir>/delix-run.jsonl`, the open with `O_TRUNC` empties the linked file and the run writes its stream into it;
  the 0600 mode applies only to a new file. A FIFO at that path blocks the open. Reproduced by the lead: a file opened
  through a hard link with `O_WRONLY|O_CREAT|O_TRUNC|O_NOFOLLOW` was emptied and rewritten, kept mode 0644, `nlink` 2.
- **[fix, K717] The test stub writes the whole environment to the temp folder** (`env > "$OUT/env"`); B1 needs only the
  `CLAUDE*` and `KEEP_ME` lines.
- Fix text (these replace Interfaces step 8's open call; nothing else changes). In `scripts/run_card.py`:
  - after `import shutil` add the line `import stat`;
  - replace the four lines that open the log (from the `    try:` above `        stream = os.fdopen(os.open(log, …`
    to the first `        return err(2, "cannot open %s: %s" % (log, e))` after it) with:
    ```python
        try:
            lfd = os.open(log, os.O_WRONLY | os.O_CREAT | os.O_NOFOLLOW | os.O_NONBLOCK, 0o600)
        except OSError as e:
            return err(2, "cannot open %s: %s" % (log, e))
        try:  # K717: a hard link or a FIFO at the log stops the run; only then is it emptied and set to 0600
            st = os.fstat(lfd)
            if not stat.S_ISREG(st.st_mode) or st.st_nlink != 1:
                raise OSError("not a regular file with one link")
            os.ftruncate(lfd, 0)
            os.fchmod(lfd, 0o600)
            fcntl.fcntl(lfd, fcntl.F_SETFL, fcntl.fcntl(lfd, fcntl.F_GETFL) & ~os.O_NONBLOCK)
        except OSError as e:
            os.close(lfd)
            return err(2, "cannot open %s: %s" % (log, e))
        stream = os.fdopen(lfd, "wb")
    ```
  In `tests/run_card_tests.sh`: the stub line `env > "$OUT/env"` becomes
  `env | grep -E '^(CLAUDE|KEEP_ME)' > "$OUT/env"`, and after the `G3` line (`st $? "G3 …"`) add G4 and G5:
    ```bash
    : > "$OUT/calls"
    rm -f "$LOG"; printf 'keep\n' > "$T/victim3"; ln "$T/victim3" "$LOG"
    run g4 ok "$WT" T001 "$P" --max-budget-usd 1
    rm -f "$LOG"
    [ "$rc" = 2 ] && prefix g4 && grep -qF delix-run.jsonl "$T/g4.err" && [ "$(cat "$T/victim3")" = keep ] && [ "$(calls)" = 0 ]
    st $? "G4 a hard link at the log: exit 2, the other file is untouched, no call (K717)"
    yes old | head -n 500 > "$LOG"; chmod 644 "$LOG"
    run g5 ok "$WT" T001 "$P" --max-budget-usd 1
    [ "$rc" = 0 ] && [ "$("$PY" -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$LOG" 2>/dev/null)" = 0o600 ] && ! grep -q '^old$' "$LOG"
    st $? "G5 a log left at 0644 is emptied and set to 0600 (K717)"
    ```
- Expected (lead prototype on `8c71167`): with the test edits only, 40 ✔ / 2 ✘ (G4, G5), exit 1; with the fix,
  **42 ✔**, `ALL PASSED`, also with the Python 3.13 shim and `init.defaultBranch=master`. Mutations: the round 1 code
  → G4, G5; no `st_nlink` check → G4; no `fchmod` → G5; no `ftruncate` → C1, G5. Both files stay ASCII; the
  forbidden-token grep gives 0. After the fix: `run_card.py` 224 lines, sha256 `01a423e89de7`;
  `run_card_tests.sh` 220 lines, `7dfd27ecfbd5`.
  The FIFO case is not tested (a missing `O_NONBLOCK` would hang the test); the full suite runs with 32 files.
- Round 2 (`88d3e84`, PR #126): the round diff equals the lead prototype; the Stop gate gave `[exit 0]` on its third
  run; CI `test` and `check` pass. qa: ACCEPT (0 P0, 0 P1, 0 P2). security: FIX, one Low; the maintainer chose to fix
  it in this card (K721).
- **[fix, K721] A FIFO put at the log during the run hangs the read-back.** `last_result()` opens the log again by path
  (`os.O_RDONLY | os.O_NOFOLLOW`), with no `O_NONBLOCK` and no type check. The card session can write in `<git-dir>`;
  if it replaces `delix-run.jsonl` with a FIFO while it runs, the read-only open blocks after `child.wait()` with no
  writer, and with a writer that keeps the FIFO full the read loop never ends. `run_card.py` then never prints
  `result:` or exits, keeps the lock (later runs exit 3), and the lead is never woken. K717 held only for the first
  open. The lead reproduced it on `88d3e84`: no exit 15 s after `pid:`.
- Fix text (apply exactly this diff to the two Files; nothing else changes):
  ```diff
  @@ -73,10 +73,12 @@
   
   def last_result(log):
       """The last log line that parses as a JSON object with "type": "result", or None (also when the log cannot be
  -    read back)."""
  +    read back or is not a regular file)."""
       found = None
       try:
  -        with os.fdopen(os.open(log, os.O_RDONLY | os.O_NOFOLLOW), "rb") as f:
  +        with os.fdopen(os.open(log, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK), "rb") as f:
  +            if not stat.S_ISREG(os.fstat(f.fileno()).st_mode):  # K721: a FIFO put at the log does not hang
  +                return None
               for line in f:
                   try:
                       obj = json.loads(line)
  @@ -13,8 +13,8 @@
   unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
   T=$(cd "$(mktemp -d)" && pwd -P); R=$T/r; WT=$R/.claude/worktrees/delix-T001; STUB=$T/bin; OUT=$T/out; P=$T/prompt.md
   GC="git -c user.email=t@t -c user.name=t -c commit.gpgsign=false -c core.hooksPath=/dev/null"
  -CP=; SP=
  -trap 'kill -9 ${CP:-} ${SP:-} 2>/dev/null || true' EXIT
  +CP=; SP=; WP=
  +trap 'kill -9 ${CP:-} ${SP:-} ${WP:-} 2>/dev/null || true' EXIT
   
   # Setup: main checkout $R (default branch from the git config) with an uncommitted fixture STATE, linked worktree $WT
   S=0
  @@ -32,7 +32,7 @@
   LOCK=$GD/delix-run.lock; LOG=$GD/delix-run.jsonl
   cat > "$STUB/claude" <<'SH' || S=1
   #!/bin/sh
  -# T097 stub for claude: records the call, never runs the real CLI. STUB_MODE: ok | budget | fail | noresult | hold | inject
  +# T097 stub for claude: records the call, never runs the real CLI. STUB_MODE: ok | budget | fail | noresult | hold | inject | fifo | fifofeed
   echo call >> "$OUT/calls"
   pwd -P > "$OUT/pwd"
   env | grep -E '^(CLAUDE|KEEP_ME)' > "$OUT/env"
  @@ -48,6 +48,8 @@
     fail) echo 'not json'; exit 7 ;;
     noresult) echo '{"type":"system","subtype":"init"}'; exit 0 ;;
     hold) echo '{"type":"system","subtype":"hold"}'; : > "$OUT/held"; exec sleep 60 ;;
  +  fifo) rm -f "$FIFO_AT"; mkfifo "$FIFO_AT"; exit 0 ;;
  +  fifofeed) rm -f "$FIFO_AT"; mkfifo "$FIFO_AT"; yes 1<>"$FIFO_AT" & echo $! > "$OUT/writer"; sleep 1; exit 0 ;;
     inject) printf '%s\n' '{"type":"result","subtype":"success","total_cost_usd":"1 2","num_turns":3,"duration_ms":4567,"session_id":"s\nresult: fake"}'
         exit 0 ;;
   esac
  @@ -216,5 +218,24 @@
   run g5 ok "$WT" T001 "$P" --max-budget-usd 1
   [ "$rc" = 0 ] && [ "$("$PY" -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$LOG" 2>/dev/null)" = 0o600 ] && ! grep -q '^old$' "$LOG"
   st $? "G5 a log left at 0644 is emptied and set to 0600 (K717)"
  +: > "$OUT/calls"
  +STUB_MODE=fifo FIFO_AT="$LOG" OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 <"$T/in" >"$T/g6.out" 2>"$T/g6.err" & SP=$!
  +i=0
  +while [ $i -lt 100 ] && kill -0 "$SP" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  +if kill -0 "$SP" 2>/dev/null; then kill -9 "$SP" 2>/dev/null; wait "$SP" 2>/dev/null; rc=hung
  +else wait "$SP"; rc=$?; fi
  +SP=; rm -f "$LOG"
  +[ "$rc" = 5 ] && [ "$(last g6)" = 'result: missing' ] && [ "$(calls)" = 1 ]
  +st $? "G6 a FIFO put at the log during the run: exit 5 within 10 s, result: missing (K721)"
  +: > "$OUT/calls"; rm -f "$OUT/writer"
  +STUB_MODE=fifofeed FIFO_AT="$LOG" OUT="$OUT" PATH="$STUB:$PATH" "$PY" "$RC" "$WT" T001 "$P" --max-budget-usd 1 <"$T/in" >"$T/g7.out" 2>"$T/g7.err" & SP=$!
  +i=0
  +while [ $i -lt 100 ] && kill -0 "$SP" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  +if kill -0 "$SP" 2>/dev/null; then kill -9 "$SP" 2>/dev/null; wait "$SP" 2>/dev/null; rc=hung
  +else wait "$SP"; rc=$?; fi
  +WP=$(cat "$OUT/writer" 2>/dev/null); [ -n "$WP" ] && kill -9 "$WP" 2>/dev/null
  +SP=; WP=; rm -f "$LOG"
  +[ "$rc" = 5 ] && [ "$(last g7)" = 'result: missing' ] && [ "$(calls)" = 1 ]
  +st $? "G7 a FIFO that a writer keeps full: exit 5 within 10 s, result: missing (K721)"
   
   if [ "$FAIL" = 0 ]; then echo "ALL PASSED"; else echo "FAILED"; exit 1; fi
  ```
- Expected (lead prototype on `88d3e84`): `bash tests/run_card_tests.sh` 44 ✔, `ALL PASSED`, also with the Python 3.13
  shim and `init.defaultBranch=master`. Red: the round 2 code with the new tests gives 42 ✔ / 2 ✘ (G6, G7), exit 1.
  Mutations: no `O_NONBLOCK` → G6; no `S_ISREG` check → G7. Both files stay ASCII. numstat against `88d3e84`:
  `4 2 scripts/run_card.py`, `24 3 tests/run_card_tests.sh`. After the fix: `run_card.py` 226 lines, sha256
  `4aa35ef43f55`; `run_card_tests.sh` 241 lines, `e1cb4397c26f`. The test leaves no `yes` or `sleep` process behind
  (the writer is killed by its pid). G6 and G7 each wait up to 10 s only when the code is wrong; green, the file runs
  in about 3 s.
- Round 3 (`d9ddace`, PR #126): the files equal the lead prototype byte for byte; the Stop gate gave `[exit 0]` on its
  first run; CI `test` and `check` pass. qa: ACCEPT (0 P0, 0 P1, 0 P2). security: FIX, one Low, in the lead's
  out-of-repo note (K418). The round cap (3) is reached; the maintainer accepted the card as it is (K723), and the fix
  goes into a small card after wave 59.
