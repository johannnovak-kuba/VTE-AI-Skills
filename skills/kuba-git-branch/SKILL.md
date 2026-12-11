---
name: kuba-git-branch
description: Name and create the Git branch of a KUBA ticket (feat/KUBA-xxxxx_TRI_Short-Desc) from a freshly fetched origin/main without upstream - a worktree when the AI codes, or the exact commands for the user to run in their own working copy when the user codes. Use when the user asks for a branch for a ticket, before coding a ticket by hand with AI help, or when a branch name must be checked.
---

# Git branch

## When to use

- The user asks for a branch for a KUBA ticket, or is about to code a ticket by hand with AI help (work type C).
- The user asks whether a branch name is valid.
- `kuba-dev` creates its own worktree with the same commands (step 4).
- SVN projects (ServeurVente / WSSales, TPVC) have no branches: say so and stop.

## Steps

1. Read the Workspace section of [the development guideline](../../guidelines/method/development.md#workspace).
2. Get the key from the card (`kuba-jira` skill, summary only) and the trigram from the preferences (*Trigram*). Never guess either; ask if one is missing.
3. Build the name `feat/KUBA-xxxxx_TRI_Short-Desc`: `Short-Desc` is 2 to 4 English words from the card summary, joined by `-`, no spaces or accents. It must match `^feat/KUBA-\d+_[A-Z]{3}_[A-Za-z0-9]+(-[A-Za-z0-9]+)*$`.
4. Check that no branch exists for the ticket yet, with exactly:
   ```
   git -C <repo> fetch origin
   git -C <repo> --no-pager branch -a --list "*KUBA-xxxxx*"
   git -C <repo> status --short
   ```
   If a branch exists, show it and ask whether to use it; never create a second one. Report the pending changes listed by `status`.
5. Ask who codes, and propose the name and the target. Wait for confirmation.
   - **The AI codes** (work type B, or C in the AI's worktree): target `<repo>.wt\KUBA-xxxxx`. After confirmation, run exactly:
     ```
     git -C <repo> worktree add --no-track -b <branch> <repo>.wt\KUBA-xxxxx origin/main
     git -C <repo>.wt\KUBA-xxxxx --no-pager branch -vv --list <branch>
     ```
   - **The user codes** in their own working copy: never run `switch` or `checkout` there yourself. Give the user these commands to run in `<repo>`:
     ```
     git fetch origin
     git switch --no-track -c <branch> origin/main
     ```
     If step 4 found pending changes, warn the user that `switch` carries them onto the new branch, and that it refuses to run if they conflict with `origin/main`. After the user runs the commands, check with exactly:
     ```
     git -C <repo> --no-pager branch --show-current
     git -C <repo> --no-pager branch -vv --list <branch>
     ```
6. Success: the current branch (user) or the worktree's branch (AI) is `<branch>`, and `branch -vv` shows no `[origin/main]` upstream. Write the branch, the target and who codes in the ticket note with the `kuba-obsidian-note` skill.

## Rules

- Always branch from a freshly fetched `origin/main`, never from the current branch; always `--no-track`.
- Never push. The user pushes the first time with `git push -u origin HEAD`.
- Never rename or delete an existing branch; legacy names (`feat-KUBA-30260`, `feat/KUBA-30241`) stay as they are.

## Pitfalls

- Without `--no-track`, the upstream is `origin/main` and the user's plain `git push` fails. Fix: `git push -u origin HEAD`.
- `git worktree add` fails if the branch is already checked out in another worktree: run `git -C <repo> worktree list` and use that worktree.
- A branch can exist only on `origin` (created by a colleague): `branch -a` shows it as `remotes/origin/...`; don't create a local one with the same name from `origin/main`.
