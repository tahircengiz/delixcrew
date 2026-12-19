# T101 — Hook timing checks: a baseline multiple and up to 3 attempts (I050)

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T101 | S | 2 | devops | 60 | open |

**Goal (1 sentence):** the hook-gate timing checks in tests/ compare against a multiple of a baseline measured in the
same attempt, never below today's limit, and a failing case is measured again (at most 3 attempts in all), so a loaded
machine no longer turns them red while superlinear growth still does. · **Spec:** no spec; intake I050
(`docs/delix/intake.json`, accept); request and method approved by the maintainer in chat (K730, K731); the floor and
the attempt count are lead decisions shown at gate 1 (K733, K734).

The role is devops because the card touches test reliability for the Stop gate and CI only, with no product code.

## Files (base `669bdd6`)
This card modifies existing test blocks on purpose. Only these line ranges change; every other line of these files stays
byte for byte.
- Create: `tests/timing_lib.py` (shared helper; its name does not match `tests/*_tests.sh`, so the suite loop never runs
  it)
- Modify: `tests/argv_gate_tests.sh` (lines 168, 170-171, 182-198)
- Modify: `tests/parse_gate_tests.sh` (lines 128, 130-131, 140-156)
- Modify: `tests/push_gate_tests.sh` (lines 131-132, 137-153, 256, 258-259, 268-280)
- Modify: `tests/redirect_gate_tests.sh` (lines 127, 129-130, 145-164)
- Modify: `tests/ref_gate_tests.sh` (lines 126, 128-129, 134-150)
- Modify: `tests/hook_tests.sh` (lines 169-179, 247, 262-277)
- Modify: `tests/bash_gate_heredoc_tests.sh` (lines 97, 114-129)
- Modify: `tests/push_line_tests.sh` (lines 91, 94-97)

## Interfaces
- Produced, in `tests/timing_lib.py`:
  - `run_hook(path, data, timeout=60) -> fn`: one run of `python3 <path>` with `data` on stdin;
  - `best(fn, n=3) -> float`: the least wall time of n calls, or `inf` as soon as one call times out;
  - `attempts(check, n=3) -> (ok, text)`: calls `check()` until it passes, at most n times.
- Consumed, as is: `scripts/bash_gate.py`, through a subprocess with JSON on stdin.

## Global Constraints (verbatim)
- Approved request (K730): "Hook kapılarının zamanlama denetimleri (ReDoS büyüme ve "X sn altında yanıt" testleri, ~10
  test dosyası) yüklü makinede yanlış kırmızı vermesin, ama süperlineer büyüme hâlâ yakalansın." Done when: "zamanlama
  denetimleri yapay yükte (CPU sayısının 2 katı meşgul süreç) geçer; bilerek karesel yapılmış bir regex mutasyonu hâlâ
  kırmızı verir; tam takım ve CI yeşil."
- Method (K731, maintainer's choice "Taban çarpanı"): replace each fixed-seconds limit by a multiple of a baseline
  measured in the same run (same hook, trivial input, least of 3 runs); keep the growth-ratio checks; a failing
  measurement is measured again and passes if any attempt passes.
- K733 (lead, gate 1): the new cap is `max(today's limit, multiple × base)`, so no check is ever stricter than today on
  a fast machine (CI). K734 (lead, gate 1): at most 3 attempts in all.
- I050: "Timing checks with fixed limits in seconds fail on a loaded machine while the same code passes alone and in
  CI."
- Repository rules:
  - the growth checks keep two sizes and the ratio limit of 20;
  - Python 3.9 standard library (Mac 3.9.6, CI 3.12; no `match`, no `X | Y`);
  - every added or edited line is ASCII (marks through `chr(0x2714)` / `"\u2714"`), at most 120 characters;
  - on the Mac `grep` is ugrep: use `grep -F` for literal text.

## Inventory and decision (every timing check in tests/ at 669bdd6)
**Converted.** Each check measures `base`, the same hook on `ls` with the same cwd, least of 3, in the same attempt.
One rule sets every multiple: 2 × (today's limit ÷ an idle base of 0.05 s). The ×2 headroom is there because under load
a short `ls` run, taking the least of 3, is slowed less than one long run. The cap is never below today's limit (K733).

| # | block | today | new | reason from the repo |
|---|---|---|---|---|
| 1 | argv_gate 182-198 (limit :194), 10 cases | t(40000) < 3 s | < max(3, 120 × base) | 3 s = 60 × 0.05; idle maxima 1.5 s (T047 card :305/:322); red at 3.315 s under load (T070 card :374) |
| 2 | parse_gate 140-156 (:152), 8 cases | same | < max(3, 120 × base) | idle max 1.3 s (T048 card :547) |
| 3 | push_gate 137-153 (:149), 4 cases | same | < max(3, 120 × base) | idle max 0.95 s (T049 card :231) |
| 4 | push_gate 268-280 (:277), 8 cases, 1 run per size | t(160000) < 3 s | < max(3, 120 × base) | CI slowest 1.18 s (T099 card :170); red most often under load (T097 :235, T099 :17, :169) |
| 5 | redirect_gate 145-164 (:160), 14 cases, run limit 10 s | t(160000) < 3 s | < max(3, 120 × base) | same cap and rule |
| 6 | ref_gate 134-150 (:146), 4 cases | t(160000) < 3 s | < max(3, 120 × base) | idle max 1.7 s (T044 card :196), the highest recorded |
| 7 | hook_tests timed 169-179 (:177), calls :181-182 | one run < 1 s | < max(1, 40 × base) | the probes are tiny, so the time is close to base; 1 s = 20 × 0.05 |
| 8 | hook_tests rtime 262-277 (:275), calls :278-281 and :335-336 | Δ < 0.1 s | Δ < max(0.1, 4 × base) | red at Δ 0.141 s, load about 22 (T076 card :694) |
| 9 | bash_gate_heredoc rtime 114-129 (:127), calls :130-135 | Δ < 0.05 s | Δ < max(0.05, 4 × base) | the same probe kind as #8; red under load (T099 card :169) |
| 10 | push_line 94-97 (:96), 2 cases | t8 < 2 s | t8 < max(2, 40 × base) | `tm` counts the hook plus two other Python starts, so base ≈ 0.1 s; T052's quadratic (2.3 s at 32000, T052 card :280) is still caught by the unchanged ratio part |

**Kept, because they are ratios:** the `ratio < 20` parts of #1-#6; push_line `t8 < 16 * max(t1, 0.05)` (the floor only
loosens it); sanitize_tests.sh:374 `b400 <= 12 * b50`.

**Fixed seconds, left unchanged (K735):** sanitize_tests.sh:342-346 (`dt_ < 0.5`, 17 checks) and :370-372 (`< 0.5`, 15
checks); site_tests.sh:79-84 (`dt > 1.0`). They are in-process and not hook gates. The recorded idle time is ≤ 0.019 s
against 0.5 s (`docs/delix/archive/0.6.x-feedback-cleanup/tasks/T016-feedback-url-allowlist.md:117`), and no load
failure is on record.

**Not timing assertions, unchanged:**
- the per-run `timeout=` limits inside measured runs (argv:190, parse:148, push:145/274, redirect:154, ref:142,
  hook:174/269, heredoc:121). They stay as run limits; with the helper a run that hits one counts as `inf`, so the
  check fails as today;
- board_tests.sh:266/289 (20 s guards);
- feedback_tests.sh:283-290 (gitleaks timeout path) and :326;
- the 5 s wrappers in intake_tests.sh:20, triage_tests.sh:474 and triage_config_tests.sh:16;
- trust_tests.sh:58-72 (20 s deadline) and :271 (10 s killer);
- run_card_tests.sh:165-168, 189, 224, 233 (wait loops; T100 owns that file).

**One helper, not ten inline copies.** The policy (least of 3, `inf` on a timeout, at most 3 attempts) lives in one
place. push_line stays shell, because its `tm` measures the shell pipeline and a Python rewrite would alter what t1 and
t8 mean.

## Edits (apply each file from its highest line number to its lowest)
**`tests/timing_lib.py`** (new):
```python
"""I050 (K731): helpers for the hook timing checks in tests/*_tests.sh. A limit in seconds becomes a multiple of a
baseline that the same check measures in the same attempt, never below the old limit (K733), and a failing check is
measured again, at most 3 attempts in all, so a loaded machine does not turn it red while superlinear growth still
does. Not a test file: the suite runs only tests/*_tests.sh. Python 3.9 standard library only."""
import subprocess
import sys
import time

ATTEMPTS = 3


def run_hook(path, data, timeout=60):
    """A function that runs the hook script at path once, with data on stdin."""
    def run():
        subprocess.run([sys.executable, path], input=data, capture_output=True, text=True, timeout=timeout)
    return run


def best(fn, n=3):
    """The least wall time in seconds of n calls of fn(); infinity as soon as one call times out."""
    runs = []
    for _ in range(n):
        start = time.perf_counter()
        try:
            fn()
        except subprocess.TimeoutExpired:
            return float("inf")
        runs.append(time.perf_counter() - start)
    return min(runs)


def attempts(check, n=ATTEMPTS):
    """Call check() -> (ok, text) up to n times; the first passing result, otherwise the last one."""
    for _ in range(n):
        ok, text = check()
        if ok:
            break
    return ok, text
```

**Growth blocks #1-#6.** Each block gets three edits.
- (a) **Body.** Replace the lines from `bad = 0` to `sys.exit(1 if bad else 0)` with this text, filling the
  placeholders from the table below:
```python
def bash(cmd):
    return json.dumps({"tool_name": "Bash", "cwd": <CWD>, "tool_input": {"command": cmd}})
def check(name, make):
    base = best(run_hook(hook, bash("ls"), <TO>), 3)
    t = {k: best(run_hook(hook, bash(make(k)), <TO>), <N>) for k in (<S>, <L>)}
    ratio = t[<L>] / t[<S>]
    ok = t[<L>] < max(3, 120 * base) and ratio < 20
    mark = chr(0x2714) if ok else chr(0x2718)
    return ok, mark + " <LABEL> %s: t(<S>)=%.3fs t(<L>)=%.3fs ratio=%.2f base=%.3fs" % (
        name, t[<S>], t[<L>], ratio, base)
bad = 0
for name, make in cases:
    ok, line = attempts(lambda: check(name, make))
    bad |= not ok
    print(line)
sys.exit(1 if bad else 0)
```
- (b) **Import.** Replace `import json, subprocess, sys, time` with `import json, os, sys`. Then, after the
  `hook, ... = sys.argv[...]` line, which stays as it is, insert these three lines (the middle one keeps Python from
  writing `tests/__pycache__/`; `.gitignore` has no entry for it, K737):
```python
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(hook))), "tests"))
sys.dont_write_bytecode = True
from timing_lib import attempts, best, run_hook
```
- (c) **Comment.** Replace the comment line named in the table with the two lines given below the table.

| block | (a) body lines | (b) import line / argv line kept | (c) comment line | `<S>` | `<L>` | `<CWD>` | `<N>` | `<TO>` | `<LABEL>` |
|---|---|---|---|---|---|---|---|---|---|
| argv_gate | 182-198 | 170 / 171 `hook, w, g = sys.argv[1:4]` | 168 | 5000 | 40000 | w | 3 | 60 | growth |
| parse_gate | 140-156 | 130 / 131 `hook, w, g = sys.argv[1:4]` | 128 | 5000 | 40000 | w | 3 | 60 | growth |
| push_gate (lower block) | 268-280 | 258 / 259 `hook, w, g, p = sys.argv[1:5]` | 256 | 20000 | 160000 | w | 1 | 60 | ReDoS |
| push_gate (upper block) | 137-153 | 131 / 132 `hook, w, g = sys.argv[1:4]` | none (129 stays) | 5000 | 40000 | w | 3 | 60 | growth |
| redirect_gate | 145-164 | 129 / 130 `hook, c = sys.argv[1:3]` | 127 | 20000 | 160000 | c | 3 | 10 | 7 growth |
| ref_gate | 134-150 | 128 / 129 `hook, w, g, u, r = sys.argv[1:6]` | 126 | 20000 | 160000 | w | 3 | 60 | growth |

New comment lines:
- argv_gate :168 and parse_gate :128:
  `# Growth (repo hook rule): the least of 3 runs per size; t(40000) < max(3 s, 120 x the least of 3 runs on "ls")`
  `# (I050, K731, K733) and t(40000)/t(5000) < 20; a failing case is measured again, up to 3 attempts`
- push_gate :256:
  `# ReDoS (repo hook rule): linear time; t(160000) < max(3 s, 120 x the least of 3 runs on "ls") (I050, K731, K733)`
  `# and t(160000)/t(20000) < 20; one run per size; a failing case is measured again, up to 3 attempts`
- redirect_gate :127:
  `# ---- 7. Growth (repo hook rule): the least of 3 runs per size; t(160000) < max(3 s, 120 x the least of 3 runs on`
  `# "ls") (I050, K731, K733) and t(160000)/t(20000) < 20; a failing case is measured again, up to 3 attempts`
- ref_gate :126:
  `# Growth (repo hook rule): the least of 3 runs per size; t(160000) < max(3 s, 120 x the least of 3 runs on "ls")`
  `# (I050, K731, K733) and t(160000)/t(20000) < 20; a failing case is measured again, up to 3 attempts`

**`tests/hook_tests.sh`**
1. Replace lines 262-277, from `rtime(){ # name, probe json file` to the line that starts `  ) && echo`, with:
```bash
rtime(){ # name, probe json file; I050 (K731, K733): probe - ls < max(0.1 s, 4 x ls), best of 3 each; up to 3 attempts
  python3 - "$S/bash_gate.py" "$(bashjson "$N" ls)" "$2" "$1" <<'PYT' || FAIL=1
import os, sys
hook, ls, probe, name = sys.argv[1:5]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(hook))), "tests"))
sys.dont_write_bytecode = True
from timing_lib import attempts, best, run_hook
data = open(probe).read()
def check():
    base = best(run_hook(hook, ls, 5), 3)
    d = best(run_hook(hook, data, 5), 3) - base
    ok = d < max(0.1, 4 * base)
    mark = "\u2714" if ok else "\u2718"
    return ok, mark + " %s (\u0394 %.3f s%s)" % (name, d, "" if ok else ", expected < max(0.1, 4 x %.3f) s" % base)
ok, line = attempts(check)
print(line)
sys.exit(0 if ok else 1)
PYT
}
```
2. Replace line 247 with:
   `# ReDoS (I050, K731, K733): hook time per probe minus hook time for `ls` < max(0.1 s, 4 x the `ls` time), best of 3`
3. Replace lines 169-179, from `timed(){ # name, json ...` to the `}` after `PYT`, with:
```bash
timed(){ # name, json; I050 (K731, K733): bash_gate.py answers in < max(1 s, 40 x its least-of-3 time for ls)
  python3 - "$S/bash_gate.py" "$2" "$(bashjson "$N" ls)" "$1" <<'PYT' || FAIL=1
import os, sys
hook, data, ls, name = sys.argv[1:5]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(hook))), "tests"))
sys.dont_write_bytecode = True
from timing_lib import attempts, best, run_hook
def check():
    base = best(run_hook(hook, ls, 5), 3)
    t = best(run_hook(hook, data, 5), 1)
    ok = t < max(1, 40 * base)
    mark = "\u2714" if ok else "\u2718"
    return ok, mark + " " + name + ("" if ok else " (%.3f s, expected < max(1, 40 x %.3f) s)" % (t, base))
ok, line = attempts(check)
print(line)
sys.exit(0 if ok else 1)
PYT
}
```

**`tests/bash_gate_heredoc_tests.sh`**
1. Replace lines 114-129 with the `rtime` text of hook_tests step 1, changed in four places: the second line reads
   `"$(js "$N" ls)"` instead of `"$(bashjson "$N" ls)"`; the floor is `0.05` instead of `0.1` in the
   `ok = d < max(0.05, 4 * base)` line and in the `expected < max(0.05, 4 x %.3f) s` text; and the first line's comment
   says `max(0.05 s, 4 x ls)`.
2. Replace line 97 with:
   `# REQ-5 timing (I050, K731, K733): hook time per probe minus hook time for `ls` < max(0.05 s, 4 x the `ls` time),`
   `# best of 3 each; up to 3 attempts; x8 path probes show growth`

**`tests/push_line_tests.sh`**
1. Replace lines 94-97, from `for k in words group; do` to `done`, with:
```bash
for k in words group; do
  a=0; r=1
  while [ "$r" != 0 ] && [ $a -lt 3 ]; do
    a=$((a+1))
    b=$(python3 -c 'import sys; print(min(float(v) for v in sys.argv[1:]))' "$(tm 0 $k)" "$(tm 0 $k)" "$(tm 0 $k)")
    t1=$(tm 4000 $k); t8=$(tm 32000 $k)
    python3 -c "import sys; sys.exit(0 if $t8 < max(2, 40 * $b) and $t8 < 16 * max($t1, 0.05) else 1)"; r=$?
  done
  m="long line, $k: ${t1}s, x8 ${t8}s, base ${b}s"
  if [ "$r" = 0 ]; then echo "$OK $m"; else echo "$NO $m"; FAIL=1; fi
done
```
2. Replace line 91 with:
   `# Linear: a long push line is read in one pass (x8 input, under x16 time): many words, many group words. I050:`
   `# the x8 time is also under max(2 s, 40 x the same line with no extra word, least of 3); up to 3 attempts`

## Steps
Steps 2 and 5 load the machine. Run them only when `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` prints nothing,
and never while another session's suite runs.

The load command, as one Bash call with `timeout` 600000; replace `<W>` with `base` or `after`:
`( W=<W>; mkdir -p .delix/evidence; N=$(sysctl -n hw.ncpu 2>/dev/null || nproc); L=; trap 'kill $(echo $L) 2>/dev/null' EXIT; i=0; while [ $i -lt $((2*N)) ]; do yes >/dev/null & L="$L $!"; i=$((i+1)); done; sleep 5; for f in argv_gate parse_gate push_gate redirect_gate ref_gate hook bash_gate_heredoc push_line; do bash "tests/${f}_tests.sh" >".delix/evidence/load-$W-$f.txt" 2>&1; echo "$f exit $?"; done )`

1. **Baseline.** Stop with `NEEDS_CONTEXT` if any of these differs:
   - `git diff --quiet 669bdd6 -- tests/ scripts/` → exit 0;
   - `test ! -e tests/timing_lib.py` → exit 0;
   - `ls tests/*_tests.sh | wc -l` → 32.
   Then, for each of the 8 files, run `bash tests/<f>_tests.sh > .delix/evidence/base-<f>.txt 2>&1` → exit 0, and
   record `wc -l` of each output.
2. **I050 on the base.** Run the load command with `W=base`. Record each exit code and the ✘ lines. Red is expected,
   not required.
3. **Implement** the Edits. Do not end your turn before Step 4 passes: the Stop hook runs the full suite at every stop.
4. **Green, idle.**
   - Each of the 8 files → exit 0, `ALL PASSED`, the same line count as in Step 1.
   - `grep -c 'base='` on each output: argv_gate 10, parse_gate 8, push_gate 12, redirect_gate 14, ref_gate 4.
   - `grep -cF ', base '` on push_line → 2.
   - The 8 files with the Python 3.13 shim (`P13="$(mktemp -d)" && ln -s /opt/homebrew/bin/python3.13 "$P13/python3"
     && PATH="$P13:$PATH" bash tests/<f>_tests.sh`) → each exit 0.
5. **Green under load.** Run the load command with `W=after` → all 8 lines `exit 0`. If one is red, stop with
   `NEEDS_CONTEXT` and paste its ✘ lines. The lead adjusts the multiples; you do not.
6. **Full suite**: `pgrep -f 'MacOS/Python .*scripts/stop_gate[.]py'` empty, then
   `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` → exit 0, 32 files. Then `claude plugin validate .` → the
   base's warnings.
7. **Evidence** in `.delix/evidence/verification.txt`, including `git diff -U0 669bdd6 -- tests/ | grep '^@@'`.
8. **Commit and PR:**
   - `git add` the 9 Files by name;
   - `git commit -m "T101: timing checks measure against a baseline (I050)"`;
   - `git push origin <branch>`, with the branch from `git branch --show-current`;
   - `.delix/pr-body.md` with `## How I tested`;
   - `gh pr create --title "T101: timing checks measure against a baseline (I050)" --body-file .delix/pr-body.md`.

## Verification command → expected output
- Steps 4 and 5 as written: 8 × exit 0, idle and under load; line counts equal the base; the `base=` counts as listed.
- `LC_ALL=C grep -c '[^ -~]' tests/timing_lib.py` → `0`, `[exit 1]`.
- `git diff 669bdd6 -- tests/ | grep '^+' | LC_ALL=C grep -c '[^ -~]'` → `0`, `[exit 1]`.
- `ls tests/*_tests.sh | wc -l` → 32.
- `git diff --name-only origin/main...HEAD` → exactly the 9 Files.
- The hunk headers lie only inside the Files ranges, and equal the lead's prototype.
- Full suite → exit 0; CI `test` and `check` pass.
- The quadratic-mutation proof is the lead's, not yours.

## Review Focus
- Only the listed blocks change. Cases, sizes, run counts, run limits and the ratio limits (20; 16 with the 0.05 floor)
  are as before. Every other line is byte for byte (hunk headers).
- Each cap is `max(today's limit, the table's multiple × base)`, with `base` measured in the same attempt: the same
  hook, the same cwd, `ls`, least of 3.
- A run that hits its limit counts as `inf` and fails. A first attempt that passes costs only the base runs.
- Known: a real regression that hits a 60 s run limit is measured 3 times. That makes it red slowly, never green.
- The helper is not run by the suite loop. All new text is ASCII and Python 3.9.
- The pass lines of `timed` and `rtime` print exactly as before.

## Don'ts
- Touch only the Files ranges. Untouchable:
  - every other test file, including `tests/sanitize_tests.sh`, `tests/site_tests.sh` and `tests/run_card_tests.sh`
    (T100's);
  - `scripts/**`, `hooks/**`, `plugins/**`, `.github/**`;
  - `docs/**` (`docs/delix/**` and `docs/delix/delix.json` too, so `test_command` stays as it is);
  - `README*`, `site/**`, `CHANGELOG.md`.
- Do not modify any other assertion, case, size, ratio, run count or run limit.
- Do not add `tests/__pycache__/` or `scripts/__pycache__/`. Add no dependency.
- Never use `kill 0` or a process-group kill; the load command kills its `yes` processes by pid.
- If a test looks wrong, stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (at most 1K tokens):
- the status token;
- the base, idle, 3.13 and under-load results per file, with the evidence files;
- `sysctl -n hw.ncpu` and `python3 --version`;
- the `**PR:**` line and the branch;
- hook denials and assumptions.

Do not write STATE.json.

## Lead prototype (2026-12-19, scratch copy of `669bdd6`, hw.ncpu 11, Python 3.9.6 and 3.13.13)
- Idle, base and green: the 8 files exit 0 with the same line counts (argv 111, parse 73, push 168, redirect 101,
  ref 68, hook 189, heredoc 72, push_line 59); `base=` counts 10, 8, 12, 14, 4; push_line `, base ` 2; Python 3.13 the
  same. Measured idle base 0.064-0.188 s (most about 0.075 s, not the assumed 0.05 s); push_line base about 0.2 s;
  worst idle time against its cap 0.21, largest ratio 6.03.
- Under the load command (22 `yes`; other work on the machine pushed the load average to 81-140): base 5 files red,
  11 ✘ lines, all on the 3 s limit (I050 reproduced); green 8 × exit 0, worst time against its cap 0.60, largest
  ratio 11.97 (limit 20).
- Quadratic mutation (`scripts/bash_gate.py:147` `{0,3}` → `*`): `7 growth a run of >` ✘ on the base and on green,
  idle and under load; the other 13 redirect cases ✔.
- With K737 (`sys.dont_write_bytecode`) green stays 8 × exit 0 at load average 28-59, and Python 3.13 without
  `PYTHONDONTWRITEBYTECODE` writes no `tests/__pycache__/`.
- The first version of the load command left 22 `yes` processes behind under zsh (`kill $L` is one word there); the
  command above uses `kill $(echo $L)`, checked in zsh and bash.
- Diff (numstat added/removed, sha256 first 12, hunk headers of the old file):
  - `tests/timing_lib.py` 38/0 `9af544308d50`
  - `tests/argv_gate_tests.sh` 18/15 `abd30564023b`: -168 -170 -171,0 -181,0 -184,11 -196,2
  - `tests/parse_gate_tests.sh` 18/15 `d7ad67eddfe0`: -128 -130 -131,0 -139,0 -142,11 -154,2
  - `tests/push_gate_tests.sh` 34/25 `b3a54910b0df`: -131 -132,0 -136,0 -139,11 -151,2 -256 -258 -259,0 -267,0
    -270,8 -279
  - `tests/redirect_gate_tests.sh` 18/18 `0e15fe608eb4`: -127 -129 -130,0 -144,0 -147,14 -162,2
  - `tests/ref_gate_tests.sh` 18/15 `bc92d595d51f`: -126 -128 -129,0 -133,0 -136,11 -148,2
  - `tests/hook_tests.sh` 35/25 `ef3c1f12b158`: -169,9 -247 -262,14 -277
  - `tests/bash_gate_heredoc_tests.sh` 20/16 `a4efacdb753f`: -97 -114,14 -129
  - `tests/push_line_tests.sh` 11/3 `3d9fa3f12b97`: -91 -95,2
  Added lines: all ASCII, the longest 119 characters. The sha256 values are information; the criteria are the counts.
- Not measured in the prototype: the full suite, `claude plugin validate .`, CI, the attempts each case used.

## Review findings (filled by the lead)
- Round 1 (`9c2b1b4`, PR #130): Stop gate `[exit 0]`, CI green. Lead, from `git archive`: the nine sha256 equal to
  the prototype, the 8 files exit 0 idle with the base line counts; the quadratic mutation (`scripts/bash_gate.py:147`,
  `{0,3}` to `*`) is red (`7 growth a run of >`, t(160000) = inf). qa ACCEPT (no finding). security CLEAN, with an
  unsure note that the lead reproduced and raised to **P1** (maintainer: fix in this card, 2026-12-19):
  - P1: `best()` returns `inf` when a call hits its run limit. When that happens to the `ls` baseline or to the small
    size, the check passes: `max(limit, k * inf)` is `inf`, `t(L) / inf` is `0`, `probe - inf` is `-inf`. Lead
    repro: the hook_tests `rtime` body against a stub hook that sleeps 6 s on `ls` only prints
    `\u2714 demo probe (\u0394 -inf s)`, exit 0; the same on main exits 1 with `TimeoutExpired`. This breaks Review
    Focus "A run that hits its limit counts as `inf` and fails" and is weaker than main for these runs.
  - Fix (round 2, `tests/timing_lib.py` only, +3/-5): `best()` no longer catches `subprocess.TimeoutExpired`; a run
    that hits its limit fails the check at once, as on main, and is not measured again. This replaces the Interfaces
    line for `best` and Review Focus lines 316-317. Lead prototype on `9c2b1b4`: sha256 `824f9e1defc4` (36 lines),
    the 8 files exit 0 idle with the base line counts, 4 files with Python 3.13, no `__pycache__`; the stub repro
    exits 1 with `TimeoutExpired`; the quadratic mutation still fails (`TimeoutExpired`, `FAILED`).
- Round 2 (`280940e`, PR #130): only `tests/timing_lib.py` changed (+3/-5), byte for byte the lead prototype
  (`824f9e1defc4`). Stop gate `[exit 0]`, CI green. Lead, from `git archive`: the 8 files exit 0 idle with the base
  line counts; the stub repro exits 1 with `TimeoutExpired`; the quadratic mutation fails. qa ACCEPT_WITH_NOTES,
  security CLEAN.
  - P2 (qa, no fix): a probe that hits its run limit now ends in a traceback without its `\u2718 <name>` line; the
    check is still red. Intake item after the merge (K415).
  - Security notes, not findings: with idle `ls` baselines of 0.058-0.077 s the multiples give looser absolute caps
    than the card's 0.05 s assumption (accepted with K731 and K733; the growth ratio checks stay); the full suite
    takes 428-477 s against the Stop gate's 540 s (K743).
