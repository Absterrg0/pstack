#!/usr/bin/env bash
# Inject the prove-it verification pack into a project (idempotent; rerun to update).
#
#   tools/install-prove-it.sh <project-dir> [--no-hook] [--no-memory] [--agents] [--uninstall]
#
#   --no-hook    don't wire the Claude Code Stop/UserPromptSubmit gate into .claude/settings.json
#   --no-memory  don't add the prove-it block to CLAUDE.md / AGENTS.md
#   --agents     also copy the skills to .agents/skills/ (Codex, OpenCode, ...). Automatic when the
#                project already has .agents/ or AGENTS.md.
#   --uninstall  remove everything this script adds (keeps .prove/checks.tsv and evidence)
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS=(prove-it create-verification-skill maintain-verification-skill)
HOOK=1 MEMORY=1 AGENTS=0 UNINSTALL=0 TARGET=""
for a in "$@"; do
  case "$a" in
    --no-hook) HOOK=0;; --no-memory) MEMORY=0;; --agents) AGENTS=1;; --uninstall) UNINSTALL=1;;
    -h|--help) sed -n '2,12p' "$0"; exit 0;;
    -*) echo "unknown flag $a" >&2; exit 2;;
    *) TARGET="$a";;
  esac
done
[ -n "$TARGET" ] || { sed -n '2,12p' "$0"; exit 2; }
T="$(cd "$TARGET" && pwd)"
[ "$T" != "$SRC" ] || { echo "refusing to install into the pack's own directory" >&2; exit 2; }
{ [ -d "$T/.agents" ] || [ -f "$T/AGENTS.md" ]; } && AGENTS=1
command -v python3 >/dev/null || { echo "install.sh needs python3 (to edit JSON settings safely)" >&2; exit 1; }

say() { printf '  %s\n' "$*"; }
START='<!-- prove-it:start -->' END='<!-- prove-it:end -->'

strip_block() { # remove our marked block from a file, if present
  [ -f "$1" ] || return 0
  python3 -I - "$1" "$START" "$END" <<'PY'
import sys, re
p, s, e = sys.argv[1:4]
t = open(p).read()
n = re.sub(r"\n*" + re.escape(s) + r".*?" + re.escape(e) + r"\n?", "\n", t, flags=re.S)
if n != t:
    open(p, "w").write(n.lstrip("\n") if n.strip() else "")
PY
}

settings_hooks() { # $1 = add|remove
  python3 -I - "$T/.claude/settings.json" "$1" <<'PY'
import json, os, sys
path, mode = sys.argv[1], sys.argv[2]
cfg = {}
if os.path.exists(path):
    with open(path) as f:
        cfg = json.load(f)
hooks = cfg.setdefault("hooks", {})
cmd = '"$CLAUDE_PROJECT_DIR"/.claude/skills/prove-it/scripts/prove '
for event, sub in (("UserPromptSubmit", "turn-start"), ("Stop", "gate")):
    groups = [g for g in hooks.get(event, [])
              if not any("prove-it/scripts/prove" in h.get("command", "") for h in g.get("hooks", []))]
    if mode == "add":
        groups.append({"hooks": [{"type": "command", "command": cmd + sub, "timeout": 30}]})
    if groups: hooks[event] = groups
    else: hooks.pop(event, None)
if not hooks: cfg.pop("hooks", None)
if mode == "remove" and not cfg and os.path.exists(path):
    os.remove(path); sys.exit()
os.makedirs(os.path.dirname(path), exist_ok=True)
with open(path, "w") as f:
    json.dump(cfg, f, indent=2); f.write("\n")
PY
}

GI_LINES=('.prove/*' '!.prove/checks.tsv')

if [ "$UNINSTALL" = 1 ]; then
  echo "Removing prove-it from $T"
  for s in "${SKILLS[@]}"; do rm -rf "$T/.claude/skills/$s" "$T/.agents/skills/$s"; done; say "skills removed"
  [ -f "$T/.claude/settings.json" ] && { settings_hooks remove; say "hooks removed"; }
  for f in CLAUDE.md AGENTS.md; do strip_block "$T/$f"; done; say "memory blocks removed"
  if [ -f "$T/.gitignore" ]; then
    python3 -I - "$T/.gitignore" "${GI_LINES[@]}" <<'PY'
import sys
p, drop = sys.argv[1], set(sys.argv[2:]) | {"# prove-it evidence (checks.tsv is shared)"}
lines = open(p).read().splitlines()
open(p, "w").write("".join(l + "\n" for l in lines if l not in drop))
PY
    say ".gitignore entries removed"
  fi
  echo "Kept .prove/ (checks and evidence). Delete it by hand if you want."
  exit 0
fi

echo "Installing prove-it into $T"
dests=("$T/.claude/skills"); [ "$AGENTS" = 1 ] && dests+=("$T/.agents/skills")
for d in "${dests[@]}"; do
  mkdir -p "$d"
  for s in "${SKILLS[@]}"; do rm -rf "${d:?}/$s"; cp -R "$SRC/skills/$s" "$d/$s"; done
  chmod +x "$d/prove-it/scripts/prove"
  say "skills -> ${d#"$T"/}/"
done

if [ "$HOOK" = 1 ]; then settings_hooks add; say "gate hooks -> .claude/settings.json (Stop + UserPromptSubmit)"; fi

if [ "$MEMORY" = 1 ]; then
  block="$START
## Verification (prove-it)

No task is done until it is proven. Follow the \`prove-it\` skill (\`.claude/skills/prove-it/SKILL.md\`) for every change: write observable claims first, take a baseline with \`.claude/skills/prove-it/scripts/prove check --label baseline\`, prove the change on the real artifact, have an independent subagent try to refute it, then stamp \`.prove/receipt.md\` with \`prove stamp\`. Report the verdict honestly. PARTIAL or UNVERIFIED beats a false PROVEN.
$END"
  files=(CLAUDE.md); [ "$AGENTS" = 1 ] && files+=(AGENTS.md)
  for f in "${files[@]}"; do
    strip_block "$T/$f"
    if [ -s "$T/$f" ]; then printf '\n%s\n' "$block" >>"$T/$f"; else printf '%s\n' "$block" >"$T/$f"; fi
    say "memory block -> $f"
  done
fi

touch "$T/.gitignore"
if ! grep -qxF '.prove/*' "$T/.gitignore"; then
  { [ -s "$T/.gitignore" ] && [ -n "$(tail -c1 "$T/.gitignore")" ] && echo; echo "# prove-it evidence (checks.tsv is shared)"; printf '%s\n' "${GI_LINES[@]}"; } >>"$T/.gitignore"
  say ".gitignore: .prove/* ignored, .prove/checks.tsv kept"
fi

if [ ! -f "$T/.prove/checks.tsv" ]; then
  echo; echo "Detecting checks:"
  (cd "$T" && PROVE_ROOT="$T" "$T/.claude/skills/prove-it/scripts/prove" detect) | sed 's/^/  /'
fi
echo
echo "Done. Review .prove/checks.tsv, then commit .claude/skills, .claude/settings.json, CLAUDE.md, .gitignore and .prove/checks.tsv."
[ "$HOOK" = 1 ] && echo "The gate takes effect in new Claude Code sessions (or after /hooks reloads settings)."
exit 0
