"""Shared helpers for delix hooks. Stdlib only."""
import fnmatch
import hashlib
import json
import os
import pwd
import re
import stat
import subprocess
import sys
import time
import unicodedata

REVIEWERS = {"delixcrew:architect", "delixcrew:qa", "delixcrew:security", "delixcrew:scout",
             "architect", "qa", "security", "scout"}


def read_input():
    try:
        return json.load(sys.stdin)
    except Exception:
        return {}


def deny(reason):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": reason}}))
    sys.exit(0)


GIT_SECONDS = 5  # for one git call
_git_end = None  # git_budget: the monotonic time by which the git calls of this process end


class CardUnknown(Exception):
    """git did not answer a question of the hooks about a card worktree in time; they then block (args[0]: root)."""


GIT_DENY = ("delixcrew: git did not answer in time, so the hook cannot tell whether .delix/card in {} is a local card; "
            "nothing was done. Try again; if this stays, end with BLOCKED in your final message and name this cause.")


def git_budget(seconds):
    """From now on all git calls of this process together get `seconds` (None: no common limit). Claude Code cuts a hook
    that is slower than its timeout in hooks.json, and a hook that is cut gives no answer."""
    global _git_end
    _git_end = None if seconds is None else time.monotonic() + seconds


def git(cwd, *args, unknown=None):
    """CompletedProcess of `git -c core.fsmonitor=false -C <cwd> <args>`, or None (no git, timeout). stdin DEVNULL,
    GIT_SECONDS, and every GIT_* variable removed from env (K212: a GIT_DIR in the hook env must not choose the repo).
    A timeout raises `unknown` instead when it is given."""
    left = GIT_SECONDS if _git_end is None else min(GIT_SECONDS, _git_end - time.monotonic())
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    env["GIT_NO_LAZY_FETCH"] = "1"  # git >= 2.44: a promisor remote in the repo config must not run a program
    try:
        if left > 0:
            return subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", cwd, *args], stdin=subprocess.DEVNULL,
                                  capture_output=True, text=True, timeout=left, env=env)
    except OSError:
        return None
    except subprocess.TimeoutExpired:
        pass
    if unknown is not None:
        raise unknown
    return None


def card_id(text):
    """Spec D REQ-1 (K353): "T" plus the whole run of ASCII digits after a leading T in the last path part, or None."""
    name = text.rsplit("/", 1)[-1]
    digits = ""
    for c in name[1:]:
        if c not in "0123456789":  # not str.isdigit: it accepts other scripts' digits
            break
        digits += c
    return "T" + digits if name[:1] == "T" and digits else None


def _trusted_json(cwd, sha, rel):
    """Spec D REQ-1 (K352): the JSON object of blob <sha>:<rel>, at most 1 MiB, without lazy fetch or replace objects;
    None on any other result or error."""
    try:
        r = git(cwd, "--no-lazy-fetch", "--no-replace-objects", "cat-file", "blob", sha + ":" + rel)
        if r is None or r.returncode != 0 or len(r.stdout.encode("utf-8")) > 1 << 20:
            return None
        obj = json.loads(r.stdout)
        return obj if isinstance(obj, dict) else None
    except Exception:
        return None


def _ref_sha(cwd, ref):
    """Spec D REQ-1 (K352): the sha of the full ref <ref> (show-ref --verify, no lazy fetch; 40 or 64 lower-case
    hex, the second field exactly <ref>); None on any other result or error."""
    try:
        r = git(cwd, "--no-lazy-fetch", "show-ref", "--verify", ref)
        fields = r.stdout.split() if r is not None and r.returncode == 0 else []
        if len(fields) != 2 or fields[1] != ref or len(fields[0]) not in (40, 64) \
                or any(c not in "0123456789abcdef" for c in fields[0]):
            return None
        return fields[0]
    except Exception:
        return None


def _card_finished(cwd, marker):
    """Spec D REQ-1 (K344, K345, K353): _finished_at at the sha of refs/remotes/origin/HEAD, the single trust anchor;
    None when the marker has no card id, origin/HEAD does not verify or on any error (fail closed)."""
    try:
        if card_id(marker) is None:
            return None
        sha = _ref_sha(cwd, "refs/remotes/origin/HEAD")
        return _finished_at(cwd, sha, marker) if sha else None
    except Exception:
        return None


def _finished_at(cwd, sha, marker):
    """Spec D REQ-1 (K344, K345, K353): the card id when the card the marker names is finished in the STATE of commit
    <sha> (its record's file equals the marker; status accepted or merged an object; the live record decides, the
    archive only when the id is not live); None in every other case (fail closed)."""
    try:
        cid = card_id(marker)
        if cid is None:
            return None

        def decide(state):  # True/False when state's cards hold a record of cid whose file is the marker, else None
            cards = state.get("cards")
            rec = cards.get(cid) if isinstance(cards, dict) else None
            if not (isinstance(rec, dict) and isinstance(rec.get("file"), str) and rec["file"] == marker):
                return None
            return rec.get("status") == "accepted" or isinstance(rec.get("merged"), dict)

        state = _trusted_json(cwd, sha, "docs/delix/STATE.json")  # never the worktree copy
        if state is None:
            return None
        cards = state.get("cards")
        if isinstance(cards, dict) and cid in cards:  # that record alone decides; the archive is not read
            return cid if decide(state) else None
        archive = state.get("archive")
        if not isinstance(archive, list):
            return None
        head, tail = "docs/delix/archive/", "/STATE.json"
        for item in archive[:20]:
            if not isinstance(item, str) or not item.startswith(head) or not item.endswith(tail) or ".." in item:
                continue
            middle = item[len(head):-len(tail)]
            if not middle or "/" in middle:
                continue
            old = _trusted_json(cwd, sha, item)
            done = decide(old) if old is not None else None
            if done is not None:
                return cid if done else None
        return None
    except Exception:
        return None


def _safe_branch(name):
    """I002: True for a str a Cause sentence may name as a branch (no regex): 1 to 100 of A-Z a-z 0-9 . _ - /; not
    starting with - . or /; no .. or //; not ending in /, . or .lock."""
    ok = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-/"
    return (isinstance(name, str) and 0 < len(name) <= 100 and all(c in ok for c in name) and name[0] not in "-./"
            and ".." not in name and "//" not in name and not name.endswith(("/", ".", ".lock")))


def marker_cause(cwd, marker):
    """I002 (F033): "" or one sentence that starts with "Cause: ", for the deny of a marker that is not finished on
    origin/HEAD; a hint only, _card_finished still decides. H1, checked first: the live record at origin/HEAD is
    finished and its file is missing or not a str (never an archive record or a file that differs, K353). H2: the
    card is finished at origin/<Y>, Y the worktree delix.json default_branch and a safe branch name, and
    refs/remotes/origin/HEAD is not a symbolic ref to it. A sentence holds no marker text but the card id (K348);
    never raises ("" on any error)."""
    try:
        cid = card_id(marker)
        if cid is None:
            return ""
        head = _ref_sha(cwd, "refs/remotes/origin/HEAD")
        state = _trusted_json(cwd, head, "docs/delix/STATE.json") if head else None
        cards = state.get("cards") if state is not None else None
        rec = cards.get(cid) if isinstance(cards, dict) else None
        if isinstance(rec, dict) and not isinstance(rec.get("file"), str) \
                and (rec.get("status") == "accepted" or isinstance(rec.get("merged"), dict)):
            return (f"Cause: the record of {cid} in the STATE on origin/HEAD is finished but has no file field; "
                    "the lead sets file to the card path in .delix/card and pushes.")
        cfg = delix_json(cwd)
        y = cfg.get("default_branch") if cfg is not None else None
        if not _safe_branch(y):
            return ""
        ref = "refs/remotes/origin/" + y
        sha = _ref_sha(cwd, ref)
        r = git(cwd, "--no-lazy-fetch", "symbolic-ref", "--quiet", "refs/remotes/origin/HEAD")
        target = r.stdout.strip() if r is not None and r.returncode == 0 else ""
        if sha and target != ref and _finished_at(cwd, sha, marker) == cid:
            return (f"Cause: the card is finished in the STATE on origin/{y}, the default_branch in the worktree "
                    "delix.json, but refs/remotes/origin/HEAD does not point at it; the lead runs the origin/HEAD "
                    "check of /delixcrew:dispatch step 4 with default_branch from the main checkout.")
        return ""
    except Exception:
        return ""


def card_path(cwd):
    """Returns the card path if the implementer worktree has .delix/card; otherwise None (hook inactive).
    Only a local card counts (issue #8): cwd is the root of a git work tree, .delix/card is not reached through a
    symlink, and git knows nothing under .delix in any letter case (no tracked file, no submodule). A card that
    arrives with the repo (clone, archive, symlink) would make the Stop gate run the repo's commands.
    Spec D REQ-1: a card that is finished on origin/HEAD also gives None, with one stderr line.
    Raises CardUnknown when git does not answer in time; a folder without .git needs no answer, it is no root."""
    p = os.path.join(cwd, ".delix", "card")
    if not os.path.isfile(p):
        return None

    unknown = CardUnknown(cwd) if os.path.lexists(os.path.join(cwd, ".git")) else None

    def git_out(*args):  # stdout of a read-only git command, or None (no git, not a work tree)
        r = git(cwd, *args, unknown=unknown)
        return r.stdout if r is not None and r.returncode == 0 else None

    local = False
    if os.path.realpath(p) == os.path.join(os.path.realpath(cwd), ".delix", "card"):
        top = (git_out("rev-parse", "--show-toplevel") or "").strip()
        local = bool(top) and os.path.samefile(top, cwd) and git_out("ls-files", "--", ":(icase).delix") == ""
    if not local:
        sys.stderr.write("delixcrew: .delix/card is tracked, a symlink or outside a git work tree root; hooks stay "
                         "inactive here. The implementer writes it locally (.git/info/exclude).\n")
        return None
    with open(p, encoding="utf-8") as f:
        text = f.read().strip()
    if not text:
        return None
    cid = _card_finished(cwd, text)
    if cid is not None:
        sys.stderr.write(f"delixcrew: .delix/card names {cid}, "
                         "which is accepted on origin/HEAD; implementer hooks stay inactive here. "
                         "Move .delix aside before starting a new card.\n")
        return None
    return text


def _linked_worktree(root):
    """T093: True when <root>/.git is the gitfile of a linked worktree (its git dir holds a commondir file). False for a
    directory, a submodule's gitfile, no .git or a gitfile that cannot be read."""
    text = _read_small(os.path.join(root, ".git"))
    return (text is not None and text.startswith("gitdir: ")
            and os.path.isfile(os.path.join(root, text[len("gitdir: "):].strip(), "commondir")))


def find_card(cwd):
    """T093: (root, card) of the nearest directory, cwd itself or one above it, whose card_path gives a card; else
    (cwd, None). The shell of an implementer session may stand below the card worktree's root: in a subdirectory, a
    submodule, or a repository or worktree made inside it. A linked worktree does not take the card of a main checkout
    above it (.claude/worktrees/<name> lies inside the main checkout). root is in cwd's own spelling where it can be.
    CardUnknown of card_path goes to the caller, which blocks."""
    given, real, linked = cwd, os.path.realpath(cwd), False
    while True:
        worktree = _linked_worktree(real)
        if worktree or not linked or not os.path.lexists(os.path.join(real, ".git")):
            card = card_path(real)
            if card:
                return (given if os.path.realpath(given) == real else real), card
        linked = linked or worktree
        if os.path.dirname(real) == real:
            return cwd, None
        given, real = os.path.dirname(os.path.abspath(given)), os.path.dirname(real)


AWAY_DENY = ("delixcrew: this subagent works outside the card's worktree, where the card's rules cannot be applied, so "
             "a card session cannot use it. Use an agent without a worktree of its own, or do the step yourself.")


def find_call_card(g, cwd):
    """T112: find_card(cwd) for the hook input g. A subagent whose agent definition gives it a worktree of its own runs
    where there is no card, but Claude Code still names the session's directory in CLAUDE_PROJECT_DIR: when that one is
    in a card worktree and cwd is not in the same one, the call is denied. Input that cannot be read ({}) does not name
    the caller and counts as a subagent's."""
    root, card = find_card(cwd)
    home = os.environ.get("CLAUDE_PROJECT_DIR")
    if home and (g.get("agent_id") or not g):
        own, own_card = find_card(home)
        if own_card and not (card and os.path.realpath(root) == os.path.realpath(own)):
            deny(AWAY_DENY)
    return root, card


def delix_json(cwd):
    """Spec D REQ-2 (K346): the docs/delix/delix.json object; None when it is missing, not a regular file, unreadable,
    not JSON or not an object."""
    for candidate in (os.path.join(cwd, "docs", "delix", "delix.json"),):
        if os.path.isfile(candidate):
            try:
                with open(candidate, encoding="utf-8") as f:
                    cfg = json.load(f)
            except Exception:
                return None
            return cfg if isinstance(cfg, dict) else None
    return None


CONFIG_DENY = ("delixcrew: docs/delix/delix.json is missing, not valid JSON or not a JSON object with string lists; "
               "this card worktree stays blocked until the user fixes it from their own terminal")


def gate_config(cwd):
    """Spec D REQ-2 (K346): delix_json(cwd) when protected_paths, test_paths and allowed_tools are each absent or a list
    of str; otherwise None (a key present with null too). The write and Bash gates deny with CONFIG_DENY on None."""
    cfg = delix_json(cwd)
    if cfg is None:
        return None
    for key in ("protected_paths", "test_paths", "allowed_tools"):
        if key in cfg and not (isinstance(cfg[key], list) and all(isinstance(x, str) for x in cfg[key])):
            return None
    return cfg


def stop_commands(cwd):
    """REQ-1 list, read once: [test_command or "pytest -q"] + extra_checks. A missing, broken or non-object delix.json
    gives ["pytest -q"]; an extra_checks that is not a list (a string too) counts as one non-str element, so trust_key
    refuses it and nothing runs (REQ-1)."""
    cfg = delix_json(cwd)
    if not isinstance(cfg, dict):
        cfg = {}
    extra = cfg.get("extra_checks") or []
    return [cfg.get("test_command") or "pytest -q"] + (extra if isinstance(extra, list) else [[extra]])


def commands_hash(commands):
    """REQ-1: sha256 hex of the canonical JSON of the list."""
    return hashlib.sha256(json.dumps(commands, ensure_ascii=False, separators=(",", ":"))
                          .encode("utf-8", "surrogatepass")).hexdigest()


def _read_small(path, limit=4096):
    """Text of a regular file of at most `limit` bytes, opened without following a symlink; else None."""
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | getattr(os, "O_NONBLOCK", 0))
    except OSError:
        return None
    try:
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            return None
        data = os.read(fd, limit + 1)
    except OSError:
        return None
    finally:
        os.close(fd)
    if len(data) > limit:
        return None
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        return None


def trust_key(cwd, commands=None, unknown=None):
    """REQ-1 (K199, K211): (git_common_dir, sha256), or None. The repo identity is checked on the file system with
    lstat; a symlinked .git (directory or gitfile) never counts. `commands` defaults to stop_commands(cwd);
    `unknown` as in git()."""
    cmds = stop_commands(cwd) if commands is None else commands
    if not all(isinstance(c, str) for c in cmds):
        return None
    r = git(cwd, "rev-parse", "--git-common-dir", unknown=unknown)
    out = r.stdout.rstrip("\n") if r is not None and r.returncode == 0 else ""
    if not out:
        return None
    root = os.path.realpath(cwd)
    common = os.path.realpath(os.path.join(root, out))
    dotgit = root + "/.git"
    try:
        st = os.lstat(dotgit)
    except OSError:
        return None
    if stat.S_ISDIR(st.st_mode):  # main worktree
        ok = common == dotgit
    elif stat.S_ISREG(st.st_mode):  # linked worktree: gitfile → <common>/worktrees/<name>, whose gitdir points back
        text = _read_small(dotgit)
        lines = text.rstrip("\n").split("\n") if text is not None else []
        ok = len(lines) == 1 and lines[0].startswith("gitdir: ")
        if ok:
            entry = os.path.realpath(os.path.join(root, lines[0][len("gitdir: "):]))
            back = _read_small(os.path.join(entry, "gitdir"))
            ok = (os.path.dirname(entry) == os.path.join(common, "worktrees") and back is not None
                  and back.strip() == dotgit)
    else:
        ok = False
    return (common, commands_hash(cmds)) if ok else None


def trust_file():
    """REQ-4 (K203): <passwd home>/.claude/delixcrew/trust.json; HOME and other env are never read. KeyError when the
    uid has no passwd entry. Tests replace this module attribute (runpy), not env."""
    return os.path.join(pwd.getpwuid(os.getuid()).pw_dir, ".claude", "delixcrew", "trust.json")


def load_trust():
    """REQ-4: the record dict, or None (fail closed). Directory and file: owned by getuid(), mode & 0o077 == 0, not a
    symlink; the file is a regular file of at most 1 MiB, opened with O_NOFOLLOW; version is the int 1; entries a list."""
    try:
        path = trust_file()
        dst = os.lstat(os.path.dirname(path))
        if not stat.S_ISDIR(dst.st_mode) or dst.st_uid != os.getuid() or dst.st_mode & 0o077:
            return None
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | getattr(os, "O_NONBLOCK", 0))
        try:
            st = os.fstat(fd)
            if (not stat.S_ISREG(st.st_mode) or st.st_uid != os.getuid() or st.st_mode & 0o077
                    or st.st_size > 1 << 20):
                return None
            chunks, left = [], (1 << 20) + 1
            while left > 0:
                chunk = os.read(fd, left)
                if not chunk:
                    break
                chunks.append(chunk)
                left -= len(chunk)
            data = b"".join(chunks)
        finally:
            os.close(fd)
        if len(data) > 1 << 20:
            return None
        rec = json.loads(data.decode("utf-8"))
    except Exception:
        return None
    if (not isinstance(rec, dict) or type(rec.get("version")) is not int or rec["version"] != 1
            or not isinstance(rec.get("entries"), list)):
        return None
    return rec


def is_trusted(cwd, commands=None, unknown=None):
    """REQ-1/REQ-4: is (git_common_dir, sha256) of `commands` in the record? Reads the record on every call; any
    error is False, but a git timeout raises `unknown` when it is given."""
    try:
        key = trust_key(cwd, commands, unknown)
        rec = load_trust() if key else None
        return bool(rec) and any(isinstance(e, dict) and e.get("git_common_dir") == key[0]
                                 and e.get("sha256") == key[1] for e in rec["entries"])
    except CardUnknown:
        raise
    except Exception:
        return False


def _fold_text(s):
    """Spec D REQ-5 (K356): NFD, then casefold, in the order of write_gate._fold (K129)."""
    return unicodedata.normalize("NFD", s).casefold()


def _rel_forms(path, cwd):
    """Spec D REQ-5 (K355, K356): (given, real) relative paths, '/' separated, folded before relpath so that a case
    difference in the cwd part counts too. given: against cwd as written; real: realpath of the target against
    realpath(cwd). None when a form cannot be computed (a symlink chain too deep, a bad character)."""
    try:
        given = os.path.relpath(_fold_text(os.path.abspath(os.path.join(cwd, path))), _fold_text(os.path.abspath(cwd)))
        real = os.path.relpath(_fold_text(os.path.realpath(os.path.join(cwd, path))), _fold_text(os.path.realpath(cwd)))
    except (OSError, ValueError, RecursionError):
        return None
    return given.replace(os.sep, "/"), real.replace(os.sep, "/")


def _glob(name, pattern, opens):
    """fnmatch with '[' as the character itself; a rule that closes the gate also reads it as a character class."""
    literal = pattern.replace("[", "[[]")
    if fnmatch.fnmatch(name, literal):
        return True
    if opens or literal == pattern:
        return False
    try:
        return fnmatch.fnmatch(name, pattern)
    except re.error:  # a range that runs backwards ([user-id]) on Python 3.9: only the literal reading counts
        return False


def _match_one(rel, patterns, opens=False):
    """The first pattern (as given, unfolded) whose folded form matches the folded rel ('**' supported), or None.
    A leading ./ or / means the worktree root. A pattern without a '/' also looks at the file name, in any folder;
    with opens (the card's Files list) it does not, and stands for the root only."""
    for d in patterns:
        f = _fold_text(d)
        root = re.sub(r"^(?:\.?/)+", "", f)
        f2 = root.replace("**/", "").replace("/**", "")
        at_root = opens and "/" not in root and "**" not in root
        if rel.startswith((root if at_root else f2.rstrip("*").rstrip("/")) + "/"):
            return d
        if at_root and "/" in rel:
            continue
        if _glob(rel, root, opens) or _glob(rel, f2, opens) or (not opens and _glob(os.path.basename(rel), f, opens)):
            return d
    return None


def matches(path, patterns, cwd):
    """Normalizes a relative/absolute path against cwd and compares it with glob patterns ('**' supported).
    Spec D REQ-5: the folded given path first, then the folded real path; either one matching is a match."""
    if not path:
        return None
    forms = _rel_forms(path, cwd)
    if forms is None:  # fail closed: a path the hook cannot resolve matches the first pattern
        return patterns[0] if patterns else None
    return _match_one(forms[0], patterns) or _match_one(forms[1], patterns)


def matches_both(path, patterns, cwd):
    """Spec D REQ-5 (K357): the given form's pattern only when the given and the real form each match a pattern;
    otherwise None. For the rule that opens the gate (the card's Files list)."""
    if not path:
        return None
    forms = _rel_forms(path, cwd)
    if forms is None:  # fail closed: a path the hook cannot resolve is not listed
        return None
    d = _match_one(forms[0], patterns, opens=True)
    return d if d and _match_one(forms[1], patterns, opens=True) else None
