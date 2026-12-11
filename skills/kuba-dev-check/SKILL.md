---
name: kuba-dev-check
description: Read-only DevCheck (post-validation) of someone else's change on a KUBA ticket - Git branch, GitHub pull request or SVN revisions - against the Jira card, acceptance criteria and NRAD/I/NRFI/V checklist; correctness, duplicates, readability, standards and tests; findings by severity with file:line and a proposed verdict for the human to approve. Use when a card is in DEV CHECK or CHECK, or the user asks to review, check or validate a change, branch, PR or revision.
---

# DevCheck

## When to use

- A card is in DEV CHECK (or CHECK for a US or TS) and the user asks the AI to help check it.
- The user asks to review, check or validate a branch, a pull request, SVN revisions or pending changes written by someone else.
- For your own change at the end of a development, `kuba-dev` runs the same checks.

## Steps

1. Read [the post-validation guideline](../../guidelines/method/post-validation.md) first: it holds the commands, the checks, the severities and the report template. Then read the software folder `guidelines/software/<name>/` if it exists.
2. Read the card, its acceptance criteria, its NRAD/I/NRFI/V checklist and the analysis with the `kuba-jira` skill.
3. Open the ticket note with the `kuba-obsidian-note` skill; write the DevCheck as you go.
4. Read the change with exactly these read-only commands, in this order. Don't explore first. The author's branch usually exists only on `origin`.
   - Git branch:
     ```
     git -C <repo> fetch origin
     git -C <repo> --no-pager log --oneline origin/main..origin/<branch>
     git -C <repo> --no-pager diff --stat origin/main...origin/<branch>
     git -C <repo> --no-pager diff origin/main...origin/<branch> -- <file>
     ```
     If the branch name is uncertain, run `git -C <repo> branch -r --list "origin/*KUBA-xxxxx*"` first. Report `git -C <repo> rev-parse --short origin/<branch>` as the reviewed SHA.
   - Pull request, SVN revisions or pending changes: use the commands in the guideline's **Getting the change** table.
5. To build and run the tests, propose a detached worktree (Git) or a separate checkout (SVN) and wait for confirmation. Otherwise, use the author's test results and say so.
6. Run the six checks. Record each finding with its severity, `file:line`, triggering scenario, impact and evidence, and whether it is introduced or pre-existing.
7. Present the report with the guideline's **Report** template (severities Blocking, Major, Minor, Suggestion), then the Jira comment draft.
8. **Stop**. The human approves the check or requests changes. Only after approval, propose the next status. Offer to remove the worktree or checkout.

## Rules

- Read-only: no code change, no commit, no checkout, switch or reset in the user's working copy. Fixes are a new development, on request.
- Never declare the check approved; RELEASE is set by a human only (D21).
- No minimum number of findings; separate facts from hypotheses.

## Pitfalls

- `git diff origin/main..origin/<branch>` (two dots) also shows the changes made on main since the branch started. Use three dots to see only the branch's own changes.
- Reading only the diff misses broken callers: search the usages of every changed public member.
- An old or unfetched `origin/<branch>` reviews the wrong code: fetch first and report the commit SHA you reviewed.
