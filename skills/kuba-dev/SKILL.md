---
name: kuba-dev
description: Implement a KUBA Dev subtask or simple bug fix in small verified batches - branch and git worktree from origin/main (or SVN pending changes), NRAD/I/NRFI/V order, at most 6 files and 1,000 diff lines per batch, build and tests, post-validation, hand-off with Jira comment draft and DEV CHECK proposal; never pushes. Use when the user asks to develop, implement, code, fix or refactor a KUBA ticket (full-AI) or wants help while coding it (AI-assisted).
---

# Development

## When to use

- A Dev subtask or a simple bug is ready to develop (option chosen, NRAD/I/NRFI/V list, or proven cause).
- The user asks to implement, fix, refactor or add tests for a ticket (work type B), or to help while they code (work type C, always step-by-step).

## Steps

1. Read [the development guideline](../../guidelines/method/development.md), [the post-validation guideline](../../guidelines/method/post-validation.md) and the software folder `guidelines/software/<name>/` if it exists.
2. Read the card with the `kuba-jira` skill. If the scope is not settled, use `kuba-analysis` and stop.
3. Open the ticket note with the `kuba-obsidian-note` skill and write each step as you go.
4. Prepare the workspace:
   - Git: propose the branch (`feat/KUBA-xxxxx_TRI_Short-Desc`) and the worktree path (`<repo>.wt\KUBA-xxxxx`), and wait for confirmation. Then run exactly:
     ```
     git -C <repo> status --short
     git -C <repo> fetch origin
     git -C <repo> worktree add --no-track -b <branch> <path> origin/main
     git -C <path> --no-pager branch -vv --list <branch>
     ```
     Report any unrelated pending changes in the user's working copy and never touch them. The last command must show no `[origin/main]` upstream.
   - Git, work type C with the user coding in their own working copy: use the `kuba-git-branch` skill, which gives the user the commands to run.
   - SVN: run `svn status` and report unrelated pending changes.
5. Run the baseline: build and run the tests before any change.
6. Implement batch by batch in checklist order, using the batch report. In step-by-step mode or work type C, stop after each batch.
7. Build everything and run the whole test suite; compare with the baseline.
8. Run post-validation, list the manual tests (V), update the note.
9. Hand over with the `kuba-end-of-task` skill, passing it the post-validation report of step 8: change summary, how to review, suggested commits, Jira comment draft, DEV CHECK proposal, memory and guideline suggestions. **Stop**.

## Rules

- Never push. Never commit, switch, stash or reset in the user's working copy. Commit only in your worktree and only if *Worktree commits* is `yes`.
- No change outside the agreed scope; no opportunistic refactoring.
- Never delete or weaken a test to get a green result; separate pre-existing failures from yours.
- Jira status changes and comments are drafts; the user applies them.

## Pitfalls

- `git worktree add -b` without `--no-track` sets `origin/main` as upstream, and the user's `git push` then fails. Fix: `git push -u origin HEAD`.
- `git apply` records renames as a deletion plus an untracked file: run `git add -A -- <old> <new>` on those paths only.
- Building only the changed project misses broken callers: build the whole solution.
- A green test run on a simulated target does not validate the real API or hardware: keep the manual test.
