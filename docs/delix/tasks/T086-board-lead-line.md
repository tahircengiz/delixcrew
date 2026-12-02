# T086 — board.py: Lead line and other-checkout warning in "## Leads"

| id | size | tier | role | wave | status |
|---|---|---|---|---|---|
| T086 | S | 2 | backend | 50 | open |

**Goal (1 sentence):** `/delixcrew:status` starts "## Leads" with the registered lead from `STATE.json.lead` and adds
a warning line when lead checkouts other than the main checkout, not stale and with open cards, exist.
**Spec:** `docs/delix/specs/I-single-lead.md` REQ-7; K578, K593.

## Files (disjoint ownership; do not touch files owned by another card)
- Modify: `scripts/board.py`
- Modify (append only): `tests/board_tests.sh`

## Interfaces
- **Consumed:** `STATE.json.lead` (T085 shape); `derive()`'s `leads` rows `{path, branch, main, source, spec_title,
  open, waiting, ready, changed_at, stale}` (board.py:623-629), unchanged.
- **Produced:** `data["lead"]` in `collect()`'s result (also in `--json`), and two Markdown lines.

## Edit anchors (base main `d2fd5b5`, full SHA `d2fd5b5292389e3514aafd68ec1c54f801fac665`)
- `collect()`, both return dicts: lines 756-758 (`return {"project": root, "spec": state.get("spec"), "size":
  state.get("size"),` ...) and lines 824-826 (same shape): add `"lead": state.get("lead"),`.
- `git_sections()`: after line 696 (`fetched = data.get("fetched_at")`) build `head`; on line 697
  (`out = ["", "## Leads",`) put `*head,` right after `"## Leads",`.
- `tests/board_tests.sh`: new blocks go before line 547 (`cd /; rm -rf "$T"; [ $FAIL -eq 0 ] && echo "ALL PASSED" ...`).

**Change in `git_sections`.**
- `field(k)` = `code(lead[k])` when `lead` is a dict and `lead[k]` is a str, else `?` (`lead = data.get("lead")`).
- `lead` is a dict: `head = [f"Lead: {field('title')} · {field('session')} · since {field('since')}  "]` and
  `who = "the registered lead is " + field("title")`.
- Otherwise: `head = ["Lead: not registered  "]` and `who = "no lead is registered"` (A1, K599).
- `n` = the number of `leads` rows with `not main and not stale and open > 0`; when `n` > 0 append
  `f"⚠ {n} lead checkout(s) other than the main checkout carry open cards; {who}  "`.
- The two trailing spaces are a Markdown line break, as on board.py:865.

## Global Constraints
- K578: `derive()` and `tests/fixtures/board_parity.json` do not change; the panel (TS) gets no twin.
- REQ-7 escaping: the title goes through `code()` (which already applies `cell()`).
- Python 3.9: no backslash inside an f-string expression. At most 120 characters per added line. Tests write
  non-ASCII as `\uXXXX` (`·` = `·`, `⚠` = `⚠`, `•` = `•`).

## Steps
1. Baseline: `bash tests/board_tests.sh` → `ALL PASSED`.
2. Append tests (python heredocs as at board_tests.sh:449-464, using `$S` and `$J`):
   - **B1:** `git_sections(dict(board.derive(f["raw"]), project="/r", lead={"session": "local_abc", "title":
     "delixcrew | Lead • I", "since": "2026-12-02T10:00:00Z"}))`: the line after `## Leads` is
     `Lead: delixcrew / Lead • I · local_abc · since 2026-12-02T10:00:00Z  `; the next line is
     `⚠ 2 lead checkout(s) other than the main checkout carry open cards; the registered lead is delixcrew / Lead • I  `
     (the fixture has lead-b and lead-c).
   - **B2:** no `lead`: the line after `## Leads` is `Lead: not registered  `.
   - **B3:** hand-made `leads` rows with all 10 keys: main/open 5, non-main/stale/open 3, non-main/not stale/open 0 give
     no `lead checkout(s)` line; setting the last row to open 1 gives `⚠ 1 lead checkout(s)`.
   - **B4:** title ``"a|b\nc`d"`` (a backtick between `c` and `d`) gives `Lead: a/b cd · s · since x`.
   - **B5:** `lead="x"` gives `Lead: not registered`; a dict without a title gives `Lead: ? · s · since x`.
   - **B6:** `python3 "$S/board.py" --project "$T"` (test 2's project, no lead) contains `Lead: not registered`; a new
     temp git project whose STATE is `{"spec": "docs/delix/SPEC.md", "lead": {...}, "cards": {}}` contains its Lead line.
   - **B7:** with no registered lead and a non-main, not stale lead row with open cards, the warning line is
     `\u26a0 1 lead checkout(s) other than the main checkout carry open cards; no lead is registered  ` (A1, K599).
   - **Red**; note the counts.
3. Implement.
4. **Green** on both Pythons, with the full suite.
5. Evidence file; commit `T086: board Leads bölümünde kayıtlı Lead satırı ve uyarı (Spec I REQ-7)`; push and open the
   PR as T085 does.

## Verification command → expected output
- `bash tests/board_tests.sh` → no `✘`, `ALL PASSED`, on 3.9.6 and on the 3.13 shim; the full suite → exit 0.
- `git diff origin/main...HEAD -- tests/fixtures/ plugins/` → empty.
- `git diff --name-only origin/main...HEAD` → exactly `scripts/board.py` and `tests/board_tests.sh`.

## Review Focus
- No line of `derive()` (561-667) changes; the parity test passes.
- Both `collect()` return paths carry `lead`; a malformed `lead` never raises.
- Existing tests untouched (append only).

## Don'ts
- Untouchable: `derive()`, `tests/fixtures/**`, `plugins/**`, `docs/delix/**`, every protected path, every existing test
  line.
- If a `<...>` placeholder in capital letters is still in this card, stop with `NEEDS_CONTEXT`.

## Report contract
As T085 (`docs/delix/tasks/T085-lead-script.md`), without the K592 line.

## Review findings (filled by the lead)
- Round 1 (`baee73cec11ff774d69d1854d6904567e69bcc74`, 2026-12-02): PR #112. Deterministic gates: Stop gate
  `[exit 0]`; the lead's run from the commit gives `board_tests` `ALL PASSED` on 3.9.6 and 3.13; the diff is
  the 2 Files and `tests/board_tests.sh` only gains lines. CI did not start (GitHub Actions outage); gate 2
  waits for it. qa ACCEPT (0 P0, 0 P1). security CLEAN, no finding. Note, not a finding: the title is plain
  Markdown text after `code()`, as other STATE fields on the board already are.
