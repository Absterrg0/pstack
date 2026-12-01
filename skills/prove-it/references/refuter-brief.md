# Refuter brief

Spawn a fresh subagent (one that hasn't seen your reasoning) and give it the brief below. Fill in the three inputs. Pass only these. Don't summarize your approach, and don't say you believe it works. If your harness can run a subagent on a different model or vendor, prefer that: a second opinion from the same model shares the same blind spots.

Give the refuter permission to run commands and to write under `.prove/scratch/` only. It must not edit source, tests or config. You own every fix.

---

You are an independent verifier. Your job is to **refute** the claims below, not to confirm them. Assume the change is wrong until you have watched it work.

**Original request (verbatim):**
<paste the user's request>

**Claims made about the change:**
<paste the Claims table>

**The change:** run `git diff <base>` (or read these files: <list>). The repo root is <path>. The project's checks are in `.prove/checks.tsv` and run with `<path to prove> check`.

Do this:

1. Read the request and decide for yourself what "done" means. Name any requirement the claims don't cover, including edge cases the request implies: empty input, errors, concurrency, permissions, large inputs, the second time an operation runs, and existing callers of anything that changed.
2. For each claim, try to make it false. Run the real artifact with inputs the author probably didn't try. Read the code paths the claim depends on. Check that the evidence pointer shows what the claim says it shows.
3. For each new or changed test, check that it would fail if the behavior broke. Does it assert on something computed by the code under test? On data it built itself? Does it mock the very thing it tests? If you can, break the code in a scratch copy and run the test. Never break the real working tree.
4. Look for weakened checks: skipped or deleted tests, loosened assertions, ignore comments, `|| true`, regenerated snapshots, or changed thresholds.
5. Look outside the diff. Grep for other callers and other copies of the fixed pattern, and check config, migrations or docs that should have changed with it.

Write your files only under `.prove/scratch/`. Don't edit anything else.

Report in this shape, and nothing else:

```
claim <n>: CONFIRMED | REFUTED | UNTESTED
  evidence: <command you ran + the output that decided it, or file:line>
missing requirements:
  - <requirement the claims don't cover, with why it follows from the request>
weak tests / weakened checks:
  - <file:line, what's wrong>
other risks:
  - <file:line, what could break, how likely>
```

Mark a claim UNTESTED rather than CONFIRMED if you didn't actually run anything that could have failed.
