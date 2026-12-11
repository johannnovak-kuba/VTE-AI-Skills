---
name: kuba-end-of-task
description: Read-only end-of-task wrap-up of a KUBA ticket - read the whole change (commits, pending and untracked files) in the AI's worktree or the user's own working copy (Git or SVN), light post-validation, suggested commit messages and commands, ticket note, Jira comment draft, memory and guideline suggestions. Never stages, commits or pushes. Use when the user says they are done, asks what they changed, asks for a commit message, or at the end of kuba-dev.
---

# End of task

## When to use

- The user has finished coding a ticket by hand (work type C) and wants a wrap-up or a commit message.
- The user asks "what did I change?" or "suggest a commit message".
- `kuba-dev` step 9 hands over with this skill, passing its post-validation report.

## Steps

1. Read the hand-off section of [the development guideline](../../guidelines/method/development.md#post-validation-and-hand-off) and [the post-validation guideline](../../guidelines/method/post-validation.md).
2. Identify the workspace (the AI's worktree `<repo>.wt\KUBA-xxxxx` or the user's working copy) and the key (from the branch name or the user; ask if unknown). Read the card, its acceptance criteria and its NRAD/I/NRFI/V checklist with the `kuba-jira` skill.
3. Read the change with exactly these read-only commands, in this order, and nothing else in this step: no build, no tests. Don't fetch: the base must stay the one the branch started from.
   - Git:
     ```
     git -C <path> status --short
     git -C <path> merge-base origin/main HEAD
     git -C <path> --no-pager log --oneline <base>..HEAD
     git -C <path> --no-pager diff --stat <base>
     git -C <path> --no-pager diff --stat HEAD
     git -C <path> --no-pager diff --check <base>
     git -C <path> --no-pager diff <base> -- <file>
     ```
     `<base>` is the SHA from `merge-base`. `diff <base>` is the whole change (commits and pending changes); `diff HEAD` is what is not committed yet. Read each untracked file (`??` in `status`) separately.
   - SVN:
     ```
     svn status <path>
     svn diff <path>
     ```
     Read each unversioned file (`?` in `status`) separately.
4. Post-validation: if `kuba-dev` passed its report, reuse it. Otherwise, run the six checks of the post-validation guideline on the whole change. Building or running tests writes files (`bin`, `obj`, caches): in the user's working copy, propose the exact command and run it only after a yes; in the AI's worktree, follow the autonomy mode. Without a run, say that build and tests were not checked. Also flag: files outside the scope, debug leftovers, secrets, encoding or line-ending changes (a whole-file diff), whitespace errors from `diff --check`.
5. Suggest the commits for what is not committed yet: one per checklist item, `[KUBA-xxxxx] <code> : <message>`, where `<code>` is the item (`NRAD`, `I.1`, `NRFI.1`…). Without a checklist, ask the user which code to use. For each commit, list its files and give the commands for the user:
   ```
   git -C <path> add -- <file> <file>
   git -C <path> commit -m "[KUBA-xxxxx] I.1 : <message>"
   ```
   List the files that must not be committed (logs, local configuration, scratch scripts). For SVN, give `svn commit <files> -m "..."` for the user to run.
6. Write the hand-off in the ticket note. Load the `kuba-obsidian-note` skill first: its script runs without a permission prompt only once that skill is loaded. Hand-off is a milestone. Find the note, then write it, each as its own command:
   ```powershell
   Get-ChildItem -LiteralPath "<Notes folder>" -Filter "KUBA-xxxxx-IA*.md"
   & "<kuba-obsidian-note skill folder>\scripts\Write-Note.ps1" -Path "<note path>" `
       -Now "<where it stands>" -Step "Hand-off" -Outcome "<verdict, what is left>" `
       -EntryTitle "Hand-off: <summary>" -EntryBody @'
   #### Change
   ...
   '@
   ```
   With no note yet, use the path `<Notes folder>\KUBA-xxxxx-IA - <card summary>.md` and add `-Key KUBA-xxxxx -Type <type>`. If a command is refused, say so in the hand-off.
7. Present the hand-off, then **stop**:
   - the change summary (files, commits, pending) and the findings by severity;
   - the suggested commits and their commands;
   - how to review and finish: `git -C <path> diff <base>`, `git push -u origin HEAD` by the user, and for the AI's worktree `git -C <repo> worktree remove <path>` after the push;
   - the Jira comment draft (`kuba-jira`) and DEV CHECK proposed only with no Blocking or Major finding;
   - suggested memory and guideline updates, and the reusable scripts created during the task, each with "keep or not?".

## Rules

- Read-only: never stage, commit, stash, revert, reformat or fetch. Never push. The user runs the commands.
- Never declare the task done while an acceptance criterion is unverified.
- Memory and guideline updates are suggestions, applied only after approval.

## Pitfalls

- `git diff` alone misses staged changes; `diff HEAD` shows staged and unstaged together.
- Untracked files never appear in `git diff` (`??`) or `svn diff` (`?`): new source files get forgotten in the commit.
- `git diff origin/main` after a fetch also shows the commits added to main since the branch started: use the `merge-base` SHA.
