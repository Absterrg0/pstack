---
name: prove-it
description: "Verification protocol for every code change in this repo. Use before saying any task is done, and whenever you fix a bug, add a feature, refactor, migrate, or the user asks to verify, test, check or prove work. Turns 'done' into evidence: claims written up front, a baseline, the project's checks, the real artifact driven the way a user would, an independent refuter, and a proof receipt stamped against the current tree."
---

# Prove it

Done means proven. A change is finished when you have evidence, gathered from the real artifact at the current state of the tree, that it does what was asked and breaks nothing that worked before. "It compiles", "my new tests pass", and "this should work" are not evidence.

The tool is `scripts/prove` next to this file. From the repo root it is usually `.claude/skills/prove-it/scripts/prove`; call it `prove` below. `prove help` lists every command.

## The loop

1. **Write the claims first.** Before the first edit, list what will be observably true when you're done. Good: "`mycli export --json` on the seed DB prints 3 objects", "POST /items with an empty name returns 422 and creates no row", "the repro in issue #12 no longer crashes". Bad: "export works", "handles errors". Always add the regression claim: "every check that passed at baseline still passes". Derive claims from the request and the code. Ask the user only when two readings of the request would lead to different code.

2. **Take a baseline.** Run `prove check --label baseline` before you change anything (run `prove detect` first if `.prove/checks.tsv` is missing, then read the file and fix it). Now pre-existing failures are on record: you won't blame yourself for them and you can't hide behind them. For a bug, reproduce it first and keep the output under `.prove/evidence/`. A fix without a failing repro is a guess.

3. **Work in small verifiable units.** Make one change, run the check that covers it, then move on. Don't stack five unverified edits and debug them together.

4. **Climb the proof ladder** as high as the change reaches. Each rung catches what the rung below can't.
   1. **Static.** Types, lint and build: `prove check`.
   2. **Tests.** The suite passes and new behavior has a test that asserts what a user of the code can observe. **Prove every new or changed test can fail:** break the code it covers (or revert the fix), run the test, watch it fail, restore the code, and watch it pass. A test that cannot fail proves nothing. Note the failing output in the receipt.
   3. **The real artifact.** Run the thing the way its user does. Recipes per surface (CLI, HTTP service, web or desktop UI, library, data, infra) are in [references/surfaces.md](references/surfaces.md). If the repo has a `verify-<app>` skill, follow it. Save what you see under `.prove/evidence/` (command and output, response bodies, screenshots).
   4. **Side effects.** Read back what the change wrote (files, rows, messages, cache entries) from a second view, not from the code path that wrote it.
   5. **Independent refuter.** For anything beyond a trivial edit, spawn a fresh subagent with [references/refuter-brief.md](references/refuter-brief.md). Hand it the request, your claims and the diff. Don't hand it your reasoning or your conclusions, because a reviewer that is told the answer tends to confirm it. Treat each REFUTED claim as a failing test. Fix it or downgrade the verdict.

5. **Write the receipt.** Run `prove template > .prove/receipt.md` and fill it in: each claim, its evidence pointer, and its result. Run `prove check` one last time at the final tree, then `prove stamp`. `stamp` refuses PROVEN when the tree changed since the last check run, when a check fails that passed at baseline, when an evidence path is missing, or when the Live proof section is empty.

6. **Report.** See the Final reply section below.

## Rules

- **Check the real thing, not a proxy.** Run it, read the actual value, open the actual file. Self-reports (yours or a subagent's), file timestamps, cached output and "exit 0" from the wrong command are proxies.
- **When a result surprises you, check the check first.** Look for the wrong directory, a stale build, a cached response, the wrong port, or an old process still serving. Then suspect the system.
- **Never weaken a check to get green.** That means no skipped or deleted tests, no loosened assertions, no `|| true`, no `@ts-ignore`, `# type: ignore` or `eslint-disable`, no snapshots regenerated without reading the diff, and no mocking the thing under test. If a check really is wrong, fix it in its own step and say so in the receipt with the reason.
- **Fix root causes.** Trace a symptom to the first place the system went wrong. A guard, retry, or swallowed error that hides a bad state is not a fix. Fix the pattern: look for the same fault elsewhere.
- **Evidence is a pointer.** Give a run log path, `file:line`, a screenshot path, or a command plus an output excerpt. Never paste a paragraph of "I verified that...".
- **Evidence must be fresh.** A run from before your last edit proves the old tree. Rerun.
- **Report pre-existing failures.** Don't hide them and don't quietly fix them inside an unrelated change. List them in the receipt.
- **Never round up.** If you couldn't verify something (no credentials, no device, too heavy to run here), stamp PARTIAL or UNVERIFIED. Say exactly what is missing and give the command that would verify it.

## Verdicts

| Verdict | Means |
|---|---|
| PROVEN | Every claim has passing evidence at the current tree, including live proof on the real artifact. Checks are green, or fail only where they failed at baseline. |
| PARTIAL | Some claims are proven. Each remaining claim is listed with the reason it isn't proven and how it could be. |
| UNVERIFIED | Verification couldn't run. The receipt says why and what would run it. |
| FAILED | A claim is false or a check regressed. The receipt says what's broken. |

## Size the rigor to the blast radius, never to zero

- A typo, comment or docs-only change needs one claim (for example "renders correctly", "link resolves"), a quick look at the result, and a short stamped receipt.
- A bug fix needs a failing repro first, the fix, the repro passing, a test that fails without the fix, and the suite.
- A feature or behavior change needs the whole ladder, including the live drive and the refuter.
- Refactors and migrations need behavior to stay identical. Capture before/after output for the same inputs and diff them. Each unit of a sweep ends in a check.
- Performance claims need numbers from a measurement you can explain: what limits it, and that it measured the work you think it did. Give both the before and after numbers.

## The gate

If the repo was installed with the hook, Claude Code (and Codex, once you trust its project hooks) won't end a turn that changed files until a receipt is stamped for exactly the current tree. Editing anything after stamping makes the stamp stale. The gate wants honesty, not success: a stamped FAILED or UNVERIFIED receipt satisfies it. Stamping without doing the work is lying with extra steps. After `PROVE_MAX_BLOCKS` blocks (default 2) the gate lets the turn end and logs it in `.prove/state/gate.log`. If that happens, say so plainly in your reply.

## Final reply

Lead with the verdict and one line on what changed for the user. Then give a short table of claim, evidence pointer and result. Then list everything unverified, with how to verify it, any pre-existing failures you saw, and anything the refuter flagged that you decided not to act on, with your reason. Don't hand the user a check you could have run yourself.

## No way to drive the app?

If the change is user-facing and the repo has no scripted way to launch and drive the app, use the `create-verification-skill` skill to generate a project-local `verify-<app>` skill, then prove it once. `maintain-verification-skill` keeps it honest as the app changes. For one-off work, the recipes in [references/surfaces.md](references/surfaces.md) are enough.
