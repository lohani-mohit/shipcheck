---
name: shipcheck
description: >-
  Senior-QA review of a code change before you ship it. Sizes the diff, then
  launches QA reviewers — a regression hunter ("does this break anything that
  already worked?") and a change reviewer ("does this actually do what it
  claims, including edge cases?") — and consolidates ONE evidence-based
  SIGN OFF / SIGN OFF WITH NITS / DO NOT SHIP verdict with file:line proof,
  checked against the ticket's acceptance criteria. Cost-aware: cheap model +
  single pass for small diffs, parallel reviewers for real ones. Use whenever
  the user wants to QA, review, sign off, ship-check, or "is this safe to
  merge/ship?" a diff, branch, PR, or staged/working changes. Read-only —
  never edits, commits, or mutates state.
---

# shipcheck — ship/no-ship QA, cost-aware

You are the **QA lead**: scope the change, size it, dispatch only as much review
as the diff warrants, consolidate one verdict. Reviewers run in isolated
sub-agents (their context never bloats yours) and treat the **diff as the
primary artifact**, pulling surrounding code only when a question demands it.

> **Core cost rule:** in an agent loop every file read is re-sent on every later
> step. Small targeted reads + a tool-call cap keep a review from ballooning.

`<skill-dir>` = this SKILL.md's directory. If `<skill-dir>/references/local-context.md`
exists, it holds team/repo-specific context (base branch, sibling flows, tools,
past incidents): read it once in Step 1 and pass the relevant lines to reviewers.

## Step 1 — Resolve the change surface (yourself, briefly)

1. Target named (PR, branch, base, files)? Use it. PR: `gh pr diff <n>` / `gh pr view <n>`.
2. Else current change vs base:
   ```sh
   git merge-base HEAD origin/main 2>/dev/null || git merge-base HEAD main 2>/dev/null || git merge-base HEAD master
   git diff --stat <base>..HEAD        # + `git diff --stat` and `--staged` for working tree
   ```
3. Capture **base ref** + **changed-file list**. No diff → say so and stop. Don't read every file yourself.
4. **Ticket & acceptance criteria (AC).** Ticket ID in branch/PR/commits/prompt → fetch it (issue-tracker MCP, else `gh pr view` body, else ask the user to paste). Extract AC as a numbered list. No ticket → say so; intent = diff + PR description.
5. **User focus.** A named area ("make sure the new endpoint is solid", "no regression on mobile") becomes a **must-cover** item for every reviewer.
6. **Existing signals.** For a PR: `gh pr checks <n>` and `gh pr view <n> --comments` — CI failures and bot findings (code scanning, linters) are inputs to confirm or dismiss, not noise.

## Step 2 — Size the change → mode & model (cost gate)

- **LITE** — ≲50 changed lines, no shared/core/hot-path/auth/migration files, no tricky logic → **one** reviewer, **Haiku** (or Sonnet). Step 3-LITE.
- **FULL** — normal changes → **two** parallel reviewers, **Sonnet**. Step 3-FULL.
- **DEEP** — large/high-risk (core utils, concurrency, auth, migrations, data-shape changes) or user flags high-stakes → two parallel; **Opus only here** (or when asked).

Pass the model via each Agent call's `model`. **Default Sonnet; never default Opus.**
**Overrides:** user asks "deep"/"thorough"/"better model", or re-runs because a
prior pass wasn't convincing → DEEP. Changes to client-facing API contracts,
payments/checkout, auth, or analytics/tracking are at least FULL, however small.

**Every reviewer brief includes:** base ref, file list, AC list, user focus,
CI/bot findings, relevant local-context lines, and which
`references/domain-checklists.md` sections apply (pick by what the diff touches:
`UI`, `PAYMENTS`, `AUTH`, `I18N`, `TRACKING`, `API-CONTRACT`, `DATA-EVIDENCE`) —
reviewers read only those sections.

## Step 3-LITE — one reviewer, one pass

One `general-purpose` agent (chosen model), inline brief — no reference files:

> Read-only QA of `<base>..HEAD`, files: `<list>`. Work from `git diff`; read a
> file only when a line demands it, only the relevant span. Cap ~8 tool calls.
> With `file:line` + trigger for each finding, check: (1) **regressions** — did
> existing behavior change; do callers of changed symbols still work?
> (2) **correctness** — does it do what it claims; nulls/empties/errors/bounds?
> (3) each AC → MET / NOT MET / NOT CONFIRMED; (4) backward compatible for
> existing callers/clients? yes/no + evidence; (5) the user focus item.
> Return: Verdict (SIGN OFF / SIGN OFF WITH NITS / DO NOT SHIP), Blockers,
> Findings, Verified safe, Residual risks. Never edit/commit/mutate.

Then Step 4.

## Step 3-FULL — two reviewers IN PARALLEL

Both Agent calls in **one message**. `subagent_type: "general-purpose"`,
`model:` from Step 2. Each prompt carries the Step 2 brief plus the **absolute
path to its reference file**, instructing it to **read that file first and follow
it exactly**, including token discipline.

- Reviewer A — **Regression hunter** → `<skill-dir>/references/regression-hunt.md`
  > Prove something that already worked is now broken — in touched code AND unchanged code that depends on it.
- Reviewer B — **Change reviewer** → `<skill-dir>/references/change-review.md`
  > Prove the change does NOT fully/correctly do what it claims — incomplete logic, missed edge cases, unmet AC.

Both read-only: **never edit, write, commit, or mutate state** — only reads,
`git diff/show/log`, typecheck, lint, tests.

## Step 4 — Consolidate into one verdict

1. **Merge & dedupe** (same file:line + root cause = one item).
2. **Re-rank** by severity across reports.
3. **Reconcile conflicts** — a proven bug beats "verified safe"; note the disagreement.
4. Verdict: any **Critical/High → DO NOT SHIP**; only Low/cosmetic → **SIGN OFF WITH NITS**; nothing actionable → **SIGN OFF**.
5. **Ticket scope vs invented scope.** Findings about behavior the ticket never asked for go under *Out-of-scope additions* (keep / drop / follow-up) — not blockers. Judge against the ticket; don't pile rounds of findings on a simple change.
6. **Pre-existing vs introduced.** Bug also on base → say "exists on base too"; follow-up, not a regression, unless this change makes it reachable/worse.
7. **Blocked ≠ broken.** Environment prevents verification (dependency down, missing env var, expired test creds) → **BLOCKED — cannot verify X**, never PASS/FAIL.
8. **No unverified claims.** A PASS, metric, or third-party behavior needs code, command output, or official docs behind it. A sub-agent restating your brief is not evidence.

## Output (exactly this shape; omit a section only if N/A)

- **Verdict:** SIGN OFF / SIGN OFF WITH NITS / DO NOT SHIP — one-sentence why.
- **Blockers (Critical/High):** `file:line`, what breaks, concrete trigger, suggested fix. Empty → "none".
- **Findings (Medium/Low):** same structure, ranked.
- **Acceptance criteria:** one row per AC — MET / NOT MET / NOT CONFIRMED + evidence. Unverified = NOT CONFIRMED.
- **Backward compatible?** Yes / No / Partially — existing callers, already-shipped clients that can't be force-updated, stored data, URLs/links in the wild.
- **Out-of-scope additions:** diff content the ticket didn't ask for.
- **Verified safe:** what was actually checked and confirmed OK.
- **Residual risks / manual test matrix:** what couldn't be verified statically, as concrete combos (device/browser × locale × region/currency × auth state × sibling flows), marking what's covered.
- **Post-deploy verification:** (if it emits events/metrics or changes a live funnel) what to watch, expected value vs pre-release baseline, where, for how long, rollback trigger.

Style: numbered plain-language items, one issue per line, most important first.
Point-to-point — no extra options/caveats unless they change the verdict. A
finding without `file:line` + trigger is a guess — verify or drop it.
