# Proof receipt

Verdict: <PROVEN | PARTIAL | UNVERIFIED | FAILED>

Request: <what the user asked for, one line>

## Claims

| # | Claim (observable) | Evidence (pointer) | Result |
|---|---|---|---|
| 1 | <claim> | <evidence: .prove/runs/.../test.log, .prove/evidence/..., file:line, command + output excerpt> | <PASS / FAIL / UNVERIFIED> |
| 2 | Every check that passed at baseline still passes | <evidence: .prove/runs/<id>/summary.tsv vs the baseline run> | <PASS / FAIL> |

## Live proof

<what you ran against the real artifact (command, request, or UI steps), what you observed, and where it's saved>

## Tests can fail

<for each new or changed test: what you broke, the failing output (pointer), and that it passed again after restoring. Write "no new tests" and the reason if there are none>

## Refuter

<who reviewed (model or agent), each claim's CONFIRMED / REFUTED / UNTESTED, and what you did about each REFUTED. Write "skipped" and the reason for trivial changes>

## Not verified

<everything unproven, why, and the exact command that would prove it. Write "nothing" if empty>

## Pre-existing failures

<checks that already failed at baseline (pointer to the baseline run). Write "none" if empty>
