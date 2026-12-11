# Post-validation

The checks at the end of every development (work types B and C, [development](development.md)) and the whole of an AI-assisted DevCheck (work type D) in [workflows](workflows.md#work-types). The AI reviews and reports; a **human** approves the check (D21). Sources: Nico's *Réaliser une revue de code* prompt and master prompt (review section); post-validation agreed with a colleague (D23). Decisions D16, D21, D28 in [decisions](../../docs/decisions.md).

## Rules

- A DevCheck is **read-only**: no code change, no commit, no checkout or switch in the user's working copy. Fixes are a new development (work type B or C), on the user's request.
- At the end of B or C, the AI may fix its own findings within the scope before handing over, then runs the checks again.
- Look first for concrete defects: bugs, regressions, security, data loss, concurrency. Style comes after.
- Every finding has a severity, a `file:line`, the scenario that triggers it, its impact and its evidence. Label hypotheses as such.
- Separate defects **introduced** by the change from **pre-existing** ones; report pre-existing ones without asking to fix them in this card.
- No minimum number of findings. "No finding" is a valid result, with the limits of the review.
- The AI never declares the check approved; it proposes a verdict and the human decides.

## Getting the change

| Source | Read-only commands |
|---|---|
| Git branch | `git -C <repo> fetch origin`, then `git -C <repo> log --oneline origin/main..origin/<branch>` and `git -C <repo> diff --stat origin/main...origin/<branch>`, then the diff per file |
| GitHub pull request | `gh pr view <n> --repo <org>/<repo>`, `gh pr diff <n> --repo <org>/<repo>` |
| SVN revisions | `svn log -v -r <from>:<to> <url>`, `svn diff -c <rev> <url>` |
| Pending changes (own work, B or C) | `git -C <worktree> diff origin/main` or `svn diff` |

To build and run the tests of someone else's branch, propose a **detached worktree** next to the repository and wait for confirmation:

```powershell
git -C <repo> worktree add --detach <repo>.wt\check-KUBA-xxxxx origin/<branch>
# … build and tests …
git -C <repo> worktree remove <repo>.wt\check-KUBA-xxxxx
```

For SVN, propose a separate checkout of the revision, or ask the author for the test results. Remove the checkout or worktree at the end, with the user's approval.

## Checks

1. **Scope**: each acceptance criterion, analysis item and NRAD/I/NRFI/V item is marked **met**, **missing** or **extra** (in the change but not asked for), with its evidence.
2. **Correctness**: error paths, edge cases (null, empty, limits), callers and consumers, contracts (Stoplight), serialisation, persisted data, configuration, concurrency (shared static state, locks), security and secrets.
3. **Duplicates and refactoring**: duplicated code, existing mechanisms that should have been reused. Suggestions only, unless the duplication causes a defect.
4. **Readability**: naming, dead code, overly clever code, comments that explain *why*.
5. **Standards**: the software's coding style and protected files (`guidelines/software/<name>/`), encoding and line endings preserved, SonarQube rules. Use a SonarQube or SonarLint report when one is available; otherwise say it was not run.
6. **Tests**: every changed behaviour has a test that would fail without the change; no test deleted or weakened. Build the whole solution and run the tests; separate new failures from pre-existing ones. List the manual tests (V) still to do.

## Severity

| Severity | Meaning | Effect on the verdict |
|---|---|---|
| **Blocking** | Wrong behaviour, regression, data loss, security issue, missing acceptance criterion | Changes requested |
| **Major** | Likely defect in a realistic case, missing test on a changed behaviour, standards violation that the team enforces | Changes requested, unless the human accepts it |
| **Minor** | Readability, naming, small duplication | Does not block |
| **Suggestion** | Optional improvement, refactoring idea | Does not block |

## Verdict and hand-off

1. Proposed verdict: **ready to approve** (no blocking or major finding) or **changes requested**.
2. For findings: estimate the correction and re-validation effort as a short range with assumptions and confidence ([estimates](estimates.md)); otherwise say no correction effort is identified.
3. Write the report in the ticket note (a *DevCheck* section).
4. Draft the Jira comment with `kuba-jira`: verdict, findings by severity, tests run, manual tests left.
5. Status: only after the human approves the check, propose the next status ([workflows](workflows.md#jira-statuses)). If changes are requested, the human decides where the card goes. RELEASE is set by a human only.
6. If a worktree or checkout was created, propose to remove it. Then **stop**.

## Report

Shown in the chat (user's language) and written in the ticket note; the Jira comment is in the card's language.

```markdown
## DevCheck KUBA-xxxxx: <title>

**Change**: <branch / PR / revisions> at <SHA or revision>, <n> files, +a −d · **Proposed verdict**: ready to approve / changes requested

### Scope
| Item (criterion, NRAD/I/NRFI/V) | Met / missing / extra | Evidence (`file:line`, test) |
|---|---|---|

### Findings
| # | Severity | `file:line` | Finding, triggering scenario | Impact | Introduced / pre-existing |
|---|---|---|---|---|---|

### Tests
- Build: <OK / errors> · Tests: <passed>/<total>, <new failures vs pre-existing>
- Manual tests left: <TM-x, or "none">

### Limits
- <what was not checked, and why>

### Correction effort
<short range, or "none identified">
```
