# delixCrew

A team workflow for Claude Code. A **lead** session writes a spec with you through a grill interview, splits the work
into task cards and hands each card to an **implementer** session in its own git worktree; **read-only reviewers** (qa,
security) check the result. You decide at two gates: **spec approval** and **PR merge**.

This folder is the plugin: an install copies it and nothing else from the repository. The full documentation is the
[repository README](https://github.com/tahircengiz/delixcrew#readme) and the
[website](https://tahircengiz.github.io/delixcrew/).

## Install

In Claude Code 2.1.275 or later:

```text
/plugin install delixcrew --marketplace tahircengiz/delixcrew
```

Older versions and other ways to install:
[Installation](https://github.com/tahircengiz/delixcrew#installation).

## Start

```text
/delixcrew:start <what you want to build or fix>
```

It proposes the size and the tier of the work and routes it: one card for a small change, `/delixcrew:spec` for a larger
one. The next steps are `/delixcrew:dispatch`, `/delixcrew:implement`, `/delixcrew:review` and `/delixcrew:close`;
`/delixcrew:status` shows the board at any time.

## Requirements

- **`python3`** on `PATH`. The hooks are Python scripts and block on failure: without it every Write, Edit, Bash, MCP,
  `EnterWorktree`, `Agent`, `Workflow` and `PowerShell` call is blocked in every session where the plugin is enabled.
- **`git`**, for the card worktrees.
- Optional: **`gh`** (signed in) to open and read PRs, and **`gitleaks`** 8.19 or newer for a secret scan before the
  implementer commits and pushes that the Bash hook recognises.

## What it runs, writes and sends

- **Hooks** (`hooks/hooks.json`) load in every session where the plugin is enabled. `scripts/write_gate.py` checks
  Write, Edit, MultiEdit and NotebookEdit calls and `scripts/bash_gate.py` checks Bash calls: in every session they guard
  the plugin's own records and its send commands and keep the reviewers read-only, and in a card's worktree they also
  hold the implementer to its card. There `write_gate.py` also denies the tools whose effect it cannot read: MCP tools
  that `allowed_tools` in `docs/delix/delix.json` does not name (three fixed Claude Desktop tools aside),
  `EnterWorktree`, an `Agent` call with `isolation`, `Workflow` and `PowerShell`. With Claude Code 2.1.332 or later
  `bash_gate.py` also checks the commands that a skill runs while it loads. `scripts/stop_gate.py` works only in a
  card's worktree: it runs the test commands of your project's `docs/delix/delix.json`, and only after you approved that
  exact list from your own terminal.
- **Files**: `docs/delix/` in your project (spec, cards, state, reports), `.delix/` in a card's worktree, and
  `~/.claude/delixcrew/` in your home directory (feedback drafts, triage records, Stop gate approvals).
- **Network**: the hook scripts open no connection of their own. The skills use `gh` and `git` with your own accounts on
  your project's remote, `ssh` and `rsync` only to a verify host that you configure, and `claude -p` for card sessions
  after your yes. `/delixcrew:triage` reads the issues of this plugin's repository and works only there.
- **Feedback** is off until you turn it on. A draft stays on your machine and becomes a public GitHub issue in this
  plugin's repository only when you run the send command in your own terminal and type its confirmation.

Every rule, its messages and what the hooks do not catch:
[What this plugin does on your machine](https://github.com/tahircengiz/delixcrew#what-this-plugin-does-on-your-machine),
[Data & privacy](https://github.com/tahircengiz/delixcrew#data--privacy) and
[Known limits](https://github.com/tahircengiz/delixcrew#known-limits).
Report a vulnerability as the
[security policy](https://github.com/tahircengiz/delixcrew/blob/main/SECURITY.md) says, not in a public issue.

MIT, see [LICENSE](LICENSE). Not affiliated with or endorsed by Anthropic.
