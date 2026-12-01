# Fork notes

This is a personal fork of [backnotprop/pstack](https://github.com/backnotprop/pstack), which mirrors [cursor/plugins/pstack](https://github.com/cursor/plugins/tree/main/pstack). Upstream files are kept unchanged so syncing stays a clean merge, except for one line in `agents/poteto-agent.md`. Everything else this fork adds is in new files:

| Path | What it adds |
|---|---|
| `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` | Installs the whole stack into Claude Code as one plugin. Skills are namespaced `pstack:<name>`, so they never clash with other skills of the same name (`tdd`, `teach`). |
| `.codex-plugin/plugin.json`, `.agents/plugins/marketplace.json` | The same plugin for Codex, also namespaced `pstack:<name>`. |
| `skills/prove-it/` | A verification skill and its `prove` CLI. Claims are written first, then a baseline, the real artifact driven, an independent refuter, and a proof receipt bound to a content hash of the tree. |
| `agents/poteto-agent.md` (one line) | `model: opus` instead of Cursor's `claude-opus-5-5-xhigh-fast`. Claude Code can't resolve the Cursor name and falls back to an older Opus. This is the only edited upstream line. Re-apply it if an upstream merge conflicts there. |
| `tools/install-prove-it.sh` | Installs prove-it into one project together with a Stop hook for Claude Code, and for Codex with `--agents`. The hook won't let a turn end after files changed until a receipt is stamped for the current tree. |

## Install

Claude Code, the whole stack:

```bash
claude plugin marketplace add Absterrg0/pstack
claude plugin install pstack@absterrg0-pstack
```

Update after pushing to this fork: `claude plugin marketplace update absterrg0-pstack && claude plugin update pstack@absterrg0-pstack`.

Codex, the whole stack:

```bash
codex plugin marketplace add Absterrg0/pstack
codex plugin add pstack@absterrg0-pstack
```

Update after pushing to this fork: `codex plugin marketplace upgrade absterrg0-pstack && codex plugin add pstack@absterrg0-pstack`. Running `add` again refreshes the cached copy even though the version stays 0.15.50.

Other agents (OpenCode, Cursor, Pi): `npx skills add Absterrg0/pstack`.

Most pstack skills run only when you call them: `/pstack:poteto-mode` in Claude Code, `$pstack:poteto-mode` in Codex. `prove-it` and `setup-pstack` also load on their own when a task matches.

prove-it with its gate, per project: `tools/install-prove-it.sh /path/to/project`. `--agents` adds AGENTS.md, `.agents/skills` and `.codex/hooks.json`, and `--uninstall` removes it all. Codex runs project hooks only in a trusted project, after you approve them once with `/hooks`.

## unslop in every session

`unslop` loads into every Claude Code session through an import in `~/.claude/CLAUDE.md`:

```
@~/Programming/pstack/skills/unslop/SKILL.md
```

The import reads this checkout, so `git pull` here updates it. `~/.codex/AGENTS.md` is a symlink to `~/.claude/CLAUDE.md`, so Codex reads the same block. Codex has no imports, so the block tells it to read the file at the start of each session, and it does. `~/.agents/skills/unslop` is a symlink to this checkout's `skills/unslop`.

## Sync with upstream

```bash
git fetch upstream && git merge upstream/main && git push
```

`.claude-plugin/plugin.json` has no `version` on purpose. Claude Code then versions the plugin by git commit, so every push reaches `claude plugin update`. A fixed version would make updates skip until someone bumps it.
