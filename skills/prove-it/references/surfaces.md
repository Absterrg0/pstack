# Live proof by surface

Each recipe proves behavior on the real artifact. Prefer the repo's own harness (Playwright or Cypress specs, expect scripts, a `verify-<app>` skill, a dev CLI) over these generic ones. Save evidence under `.prove/evidence/<short-name>/` and point the receipt at it.

General rules for every surface:

- **Fresh build.** Rebuild, or confirm the dev server reloaded, after your last edit. Check that what answers is the instance you started: its port, PID, and the version or commit it reports.
- **Isolated state.** Use a throwaway data dir, DB or profile. Never drive the user's real session or a shared instance.
- **Action and result.** Capture what you did and what happened, not just the final screen.
- **Unhappy paths too.** Cover at least one invalid input, one empty state, or one error path for every happy path you claim.
- **Kill only what you started.** Use the PID you saved, never kill by process name. Cleanup never deletes evidence.

## CLI / TUI

```bash
mkdir -p .prove/evidence/cli
{ echo '$ mytool export --json fixtures/a.db'; mytool export --json fixtures/a.db; echo "[exit $?]"; } \
  > .prove/evidence/cli/export.txt 2>&1
```

- Run the built binary or entry point a user runs, not an internal function.
- Assert on stdout, stderr and the exit code. Check what `--help` says if you changed flags.
- For interactive TUIs, drive them in tmux (`tmux new -d -s v 'mytool'`, `tmux send-keys -t v ...`, `tmux capture-pane -pt v > .prove/evidence/cli/screen.txt`) or with `expect`.
- If the CLI writes files, read them back with a different tool: `jq`, `sqlite3`, `cat`, `diff`.

## HTTP service / API

```bash
PORT=48123 DATA_DIR=$(mktemp -d) npm run dev > .prove/evidence/api/server.log 2>&1 & echo $! > .prove/evidence/api/pid
until curl -fsS localhost:48123/health >/dev/null; do sleep 0.5; done   # ready means usable, not "port open"
curl -sS -i -X POST localhost:48123/items -H 'content-type: application/json' -d '{"name":""}' \
  > .prove/evidence/api/post-empty.txt
curl -sS localhost:48123/items > .prove/evidence/api/list-after.txt   # side effect read back from a second view
kill "$(cat .prove/evidence/api/pid)"
```

- Check status code, headers and body. Check auth failures (401/403) as well as success.
- Check the persisted state through a different endpoint or with a DB query, not the response of the call that wrote it.

## Web UI / Electron

- Drive a real browser through Playwright (`npx playwright` or a short script), the repo's e2e harness, or your harness's browser tools. Use ARIA roles and accessible names, not CSS selectors or coordinates.
- Capture an ARIA snapshot or DOM text plus a screenshot for each state you claim. Read the browser console and failed network requests, because a page can render while throwing errors.
- Check the state after a reload when the change persists anything.
- For visual changes, take before and after screenshots at the same viewport and compare them. Check dark mode and a narrow viewport if the app supports them.

## Library / SDK

- Write a scratch consumer under `.prove/scratch/` that imports the package through its public entry point (the built output or the published path, not `src/internal`) and calls the API the way the docs say to.
- If types are part of the contract, typecheck the consumer too.
- For a change to exports or packaging, run `npm pack` (or `python -m build`, `cargo package`), install the result into an empty project and import it.

## Data / migrations

- Run the migration forward on a copy of realistic data, then query the result. If down-migrations exist, check rollback too.
- Check row counts and a sample of transformed values against expectations you derived from the requirement, not from the code.
- Run it twice: a migration that runs again must not corrupt data or fail.

## Infra / config / CI

- Validate with the tool's own checker (`terraform plan`, `kubectl --dry-run=server`, `docker build`, `actionlint`, `nginx -t`), and save the plan or output.
- Some dry-runs still touch the network or real resources. Confirm what a dry-run skips by watching it (network, files, git refs), not by trusting its name.
- For CI changes, push to a branch and read the actual run when that is allowed. Otherwise mark the change UNVERIFIED and give the command.

## Can't run it here?

The app may need hardware, credentials or a paid service, or the suite may be too heavy for this machine. Run what you can: build, unit tests, and a stubbed boundary (only at a boundary that production code already isolates). Then mark the rest UNVERIFIED in the receipt, with the exact command and environment that would prove it. If a bigger machine or CI is available, use it rather than skip.
