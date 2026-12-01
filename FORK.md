# Fork notes

This is a personal fork of [backnotprop/pstack](https://github.com/backnotprop/pstack), which mirrors [cursor/plugins/pstack](https://github.com/cursor/plugins/tree/main/pstack). Upstream files are kept unchanged so syncing stays a clean merge, except for one line in `agents/poteto-agent.md`. Everything else this fork adds is in new files:

| Path | What it adds |
|---|---|
| `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` | Installs the whole stack into Claude Code as one plugin. Skills are namespaced `pstack:<name>`, so they never clash with other skills of the same name (`tdd`, `teach`). |
| `skills/prove-it/` | A verification skill and its `prove` CLI. Claims are written first, then a baseline, the real artifact driven, an independent refuter, and a proof receipt bound to a content hash of the tree. |
| `agents/poteto-agent.md` (one line) | `model: opus` instead of Cursor's `claude-opus-5-5-xhigh-fast`. Claude Code can't resolve the Cursor name and falls back to an older Opus. This is the only edited upstream line. Re-apply it if an upstream merge conflicts there. |
| `tools/install-prove-it.sh` | Installs prove-it into one project together with a Claude Code Stop hook. The hook won't let a turn end after files changed until a receipt is stamped for the current tree. |

## Install

Claude Code, the whole stack:

```bash
claude plugin marketplace add Absterrg0/pstack
claude plugin install pstack@absterrg0-pstack
```

Update after pushing to this fork: `claude plugin marketplace update absterrg0-pstack && claude plugin update pstack@absterrg0-pstack`.

Other agents (Codex, OpenCode, Cursor, Pi): `npx skills add Absterrg0/pstack`.

prove-it with its gate, per project: `tools/install-prove-it.sh /path/to/project` (`--agents` adds AGENTS.md and `.agents/skills`, `--uninstall` removes it).

## unslop in every session

`unslop` loads into every Claude Code session through an import in `~/.claude/CLAUDE.md`:

```
@~/Programming/pstack/skills/unslop/SKILL.md
```

The import reads this checkout, so `git pull` here updates it. Codex gets the same rule through a line in `~/.codex/AGENTS.md` that points at `~/.agents/skills/unslop`, which is a symlink to this checkout's `skills/unslop`.

## Sync with upstream

```bash
git fetch upstream && git merge upstream/main && git push
```

`.claude-plugin/plugin.json` has no `version` on purpose. Claude Code then versions the plugin by git commit, so every push reaches `claude plugin update`. A fixed version would make updates skip until someone bumps it.
