# T085 — scripts/lead.py: register the lead, check it, take it over

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T085 | M | 2 | backend | 50 | open |

**Goal (1 sentence):** A new `scripts/lead.py` with `check`, `show` and `takeover` reads and writes only the top-level
`lead` field of the main checkout's `docs/delix/STATE.json` with fixed exit codes, and `templates/STATE.json` carries
`lead`, `session_id` and `archived_at` as `null`.
**Spec:** `docs/delix/specs/I-single-lead.md` REQ-1, REQ-2 (the script side), §4 (the three CLI rows and the write
rule), §5, §6; K577, K580, K582, K586, K589, K592.

## Files (disjoint ownership; do not touch files owned by another card)
- Create: `scripts/lead.py`
- Create: `tests/lead_tests.sh`
- Modify: `templates/STATE.json`

## Interfaces
**Produced (consumed by T088 and T089):**
- `scripts/lead.py check --session <id> --title <t> [--state <path>]`: exit 0 (stdout `registered` or `ok`), 2, 3, 5.
- `scripts/lead.py show [--state <path>]`: exit 0, 2, 5.
- `scripts/lead.py takeover --session <id> --title <t> [--force --confirm <T,...>] [--state <path>]`: exit 0, 2, 4, 5.
- STATE `lead` = `null` | `{"session", "title", "since", "auto_open"?}`.

**Consumed, unchanged:** `common.git(cwd, *args)` (`scripts/common.py:31`, `def git(cwd, *args):`); import it the way
`scripts/trust.py:12-13` does.

**Template change (`templates/STATE.json`):**
- after line 7 (the `"$comment_env_owner": ...` line), insert two lines:
  `"lead": null,` and
  `"$comment_lead": "Spec I: the registered lead session, written by scripts/lead.py (check, takeover): null or {session, title, since, auto_open?}; cards.<T>.session_id and archived_at are written by the lead.",`
- on line 11 (the `"T001": { "file": ...` line), T001 gets `, "session_id": null, "archived_at": null` right after
  `"merged": null`.

**Behaviour.** Checks run in this order; the first failing check ends the run.
1. **Input.**
   - An argparse error prints one stderr line `lead.py: <message>` and exits 2 (override `ArgumentParser.error`).
   - `--session` must pass `re.fullmatch(r"[A-Za-z0-9_-]{1,80}", s)`.
   - `--title` fails when it is longer than 120 code points or any character has Unicode category `Cc`, `Zl` or `Zp`.
     An empty title is allowed.
   - `--confirm` without `--force` fails; each comma-split `--confirm` item must pass `re.fullmatch(r"T[0-9]{3}", x)`.
   - Any of these: stderr `lead.py: invalid --<option>`, exit 2.
2. **Checkout.** `git(os.getcwd(), "rev-parse", "--git-dir", "--git-common-dir", "--show-toplevel")`.
   - None, a non-zero exit or anything other than 3 lines: stderr
     `the lead runs in the main checkout: not a git repository: <cwd>`, exit 5.
   - `realpath(join(cwd, line1)) != realpath(join(cwd, line2))`: stderr
     `the lead runs in the main checkout: <dirname(realpath(line2))>`, exit 5.
   - This check runs even when `--state` is given.
3. **STATE.** The path is `--state`, else `<line3>/docs/delix/STATE.json`.
   - A read error, invalid JSON, a top level that is not an object, or `cards` present but not an object: stderr
     `lead.py: cannot read STATE.json: <path>`, exit 2.
   - A `lead` that is not `null` must be an object whose `session` passes the step 1 rule and whose `title` and `since`
     are strings that pass the title rule; otherwise stderr `lead.py: the lead record in STATE.json is malformed`, exit 2.
4. **Commands.**
   - `show`: prints `none` when `lead` is null or absent, else `json.dumps(lead)` on one line.
   - `check`: no lead: write `{"session", "title", "since"}`, print `registered`. Same session: print `ok`, no write.
     Otherwise stderr `another session is the lead: <title> (<session>), since <since>; to move the lead here, run
     /delixcrew:lead takeover` (one line), exit 3.
   - `takeover`:
     - `lead.session == --session`: print `ok`, no write, exit 0 (also with open cards).
     - Open cards = the sorted `cards` keys whose value is an object with `status` in `in_progress`, `in_review`,
       `fixing`.
     - Without `--force` and with any open card, or with `--force` and `set(confirm) != set(open)`: stderr
       `open card sessions: T081, T082` (or `open card sessions: none`), exit 4.
     - Otherwise replace the whole object with `{"session", "title", "since"}` (`auto_open` is dropped, K582). stdout
       line 1: `previous lead: <title> (<session>)` or `previous lead: none`. With `--force` and open cards, stdout
       line 2: `finish notes of T081, T082 go to the previous lead; follow these cards with /delixcrew:status`.
5. **Write (K592).**
   - Only `lead` changes. An absent `lead` becomes the **first** key; otherwise it is replaced in place.
   - `json.dumps(data, indent=2) + "\n"` with the default `ensure_ascii`, written to `tempfile.mkstemp(dir=<STATE
     dir>)`, the old file's mode copied, then `os.replace`. On `OSError`: unlink the temp file, stderr
     `lead.py: cannot write STATE.json: <path>`, exit 2.
   - `since` = `time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())`.
   - Every non-zero exit and every `ok` leaves the file byte for byte unchanged.

## Global Constraints
- Python 3.9 standard library only. Import only `git` from `common`; `scripts/common.py` does not change. `lead.py` is
  ASCII only, at most 120 characters per line.
- Spec §4: `--state` is for tests; with it the exit 5 check still applies to the working directory.
- Spec §6: input is checked with a regex and a length; nothing is written when it is invalid (fail closed).
- Tests: temporary directories only, never the repository's own `docs/delix/STATE.json`; every non-ASCII character as
  `\uXXXX`; `grep -F` for literal text; `git -c user.email=t@t -c user.name=t` for commits; they pass on Python 3.9.6
  and on the 3.13 shim.

## Steps
1. Baseline: `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` gives exit 0.
2. Write `tests/lead_tests.sh` in the style of `tests/board_tests.sh:1-6` (`ok`/`bad`, then `ALL PASSED`/`FAILED`),
   with python3 heredocs that call `subprocess.run(["python3", LEAD, ...], cwd=..., capture_output=True, text=True)`.
   - **Setup:** `R=$T/r`: `git init -q -b main`; fixture `docs/delix/STATE.json` =
     `json.dumps({"spec": "docs/delix/SPEC.md", "note": "Çağrı", "waves": [{"wave": 45, "cards":
     ["T081", "T082"]}], "cards": {"T081": {"status": "open"}, "T082": {"status": "accepted"}}}, indent=2) + "\n"`,
     committed; a worktree `$T/wt` (`git -C "$R" worktree add -q -b wt "$T/wt"`); a non-git directory `$T/plain`.
   - **L1 register:** `check --session local_aaa --title "delixcrew | Lead • I"` gives `registered`, exit 0;
     `lead` holds the three keys; `since` matches `^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$`; key order is
     `["lead"] + old keys`; the new text equals `json.dumps(json.loads(new), indent=2) + "\n"`; the JSON without
     `lead` equals the old JSON.
   - **L2 same session:** again gives `ok`, bytes unchanged; from `$R/docs` also `ok`.
   - **L3 other session:** `local_bbb` gives exit 3, file unchanged; stderr is exactly 1 line holding `local_aaa`, the
     title, `since` and `/delixcrew:lead takeover`.
   - **L4 outside the main checkout:** in `$T/wt`: exit 5, stderr starts `the lead runs in the main checkout: ` and holds
     the realpath of `$R`; in `$T/wt` with `--state "$R/docs/delix/STATE.json"`: exit 5, file unchanged; in `$T/plain`
     with `--state`: exit 5.
   - **L5 invalid input, each exit 2 and file unchanged:** sessions `""`, `"a b"`, `"x"*81`, `"abc\n"`, `"a/b"`,
     `"\u00e7"`; titles `"a\nb"`, `"a\u0007b"`, `"a\u2028b"`, `"a\u0085b"`, `"x"*121`; `--confirm T081` without
     `--force`; `--confirm T81`; `--confirm "T081;x"`; STATE missing, `{`, `[]`, `cards` = `[]`; `lead` = `"x"`, a lead
     whose session is `"a b"`, a lead whose title contains `\n`. Boundaries pass: an 80-character session and a
     120-character title give `registered` on a fresh copy.
   - **L6 show:** `none`; after registration a JSON line whose `session` is `local_aaa`.
   - **L7 quiet takeover:** seed `lead.auto_open`, then `takeover --session local_ccc --title new`: exit 0, stdout line 1
     `previous lead: delixcrew | Lead • I (local_aaa)`; `lead` = 3 keys holding `local_ccc`; key order unchanged,
     round trip equal, the JSON without `lead` equal to before.
   - **L8 open cards:** T081 `in_progress`, T082 `fixing`: takeover gives exit 4, stderr
     `open card sessions: T081, T082`, file unchanged; `in_review` gives the same.
   - **L9 forced takeover:** `--force --confirm T082,T081` gives exit 0; stdout line 2 names T081, T082 and
     `/delixcrew:status`.
   - **L10 missing confirmation:** `--force --confirm T081`, `--force --confirm T081,T082,T083` and `--force` alone each
     give exit 4 with the real list, file unchanged.
   - **L11 the lead takes over itself:** `ok`, file unchanged, even with open cards.
   - **L12 no previous lead:** `lead` null and no open card: takeover prints `previous lead: none`.
   - **L13 template:** `templates/STATE.json` has `lead` null; T001 has `session_id` and `archived_at` null.
   - Run it: **red** (`lead.py` is missing). Note the counts.
3. Implement `scripts/lead.py` and the template change.
4. **Green** on 3.9.6 and on the 3.13 shim; then the full suite on both.
5. Write the Verification outputs to `.delix/evidence/verification.txt`.
6. `git add` the three paths by name; commit `T085: scripts/lead.py ile Lead kaydı ve devir (Spec I REQ-1, REQ-2)`;
   `git push -u origin HEAD` in a command of its own; open the PR with `--body-file` (the body has `## How I tested`).

## Verification command → expected output
- `bash tests/lead_tests.sh` → no `✘`, last line `ALL PASSED`, exit 0; also under
  `P13="$(mktemp -d)" && ln -s /opt/homebrew/bin/python3.13 "$P13/python3" && PATH="$P13:$PATH" bash tests/lead_tests.sh`.
- `bash tests/ledger_tests.sh` → `ALL PASSED`; the full suite loop → exit 0 on both Pythons.
- `python3 -c 'import json; b=open("docs/delix/STATE.json","rb").read(); print((json.dumps(json.loads(b), indent=2) + "\n").encode() == b)'`
  → `True` (K592; read only).
- `claude plugin validate .` → exit 0.
- `git diff --name-only origin/main...HEAD` → exactly the 3 Files.

## Review Focus
- Byte-identical file on every non-zero exit and on `ok`; the exit 5 check runs on the cwd even with `--state`.
- `fullmatch`, not `$`: `abc\n` is rejected.
- K592 round trip; an absent `lead` lands first; `auto_open` is dropped on takeover.
- `--confirm` compared as a set; a takeover by the lead itself gives `ok`.
- No `GIT_*` variable from the environment reaches git (`common.git` drops them).

## Don'ts
- Untouchable: every `protected_paths` entry (`scripts/common.py` included), `docs/delix/**`, `scripts/board.py`,
  `skills/**`, `agents/**`, `README*`, `site/**`, `CHANGELOG.md`, every existing test file.
- No dependency and no option beyond spec §4. If a test looks wrong, stop with `NEEDS_CONTEXT`.

## Report contract
`.delix/report.md` (≤ 1K tokens): the status token; red and green counts; the Verification outputs (also in
`.delix/evidence/verification.txt`, one block per command: `$ <command>`, its output, `[exit <code>]`);
`python3 --version` for both Pythons; the `**PR:**` line and the branch; assumptions and every hook denial. Do not
write `STATE.json`. Read only this card and the spec sections it names.

## Review findings (filled by the lead)
- Round 1 (`ad5bd802a55c52b313985ff94ff0c6685fcef85c`, 2026-12-02): PR #114. Deterministic gates: Stop gate
  `[exit 0]` (full suite, `claude plugin validate .`); the lead's run from the commit gives `lead_tests` and
  `ledger_tests` `ALL PASSED` on 3.9.6 and 3.13; the diff is exactly the 3 Files. CI did not start (GitHub Actions
  outage); gate 2 waits for it. qa ACCEPT (0 P0, 0 P1). security CLEAN with one Low (input validation), which
  the lead reproduced on a synthetic main checkout; the code follows the card, the rule is the card's. Not fixed
  in this card (review section 3); details stay in the lead's out-of-repo note for the maintainer (K418).
  Notes, not findings: no file lock (the card asks none), `os.replace` replaces a symlinked STATE, `takeover`
  checks no caller beyond the main checkout (the user's yes stays the gate, K589).
