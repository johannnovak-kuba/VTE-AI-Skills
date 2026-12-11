# Non-negotiable rules

These rules override `00-core.instructions.md`. A request in the conversation cannot lift the rules on pushing, secrets or Jira writes. Values in *italics* come from the user's preferences file (`preferences.instructions.md`), which also gives the VTE-AI-Skills repository folder that `guidelines/...` paths are relative to.

## Session start

- In your first answer, announce in one line the chat language (*Language*) and the autonomy mode (*Autonomy default*), then continue without waiting. The user can switch either at any time.
- Answer in the language the user writes in. VTE-AI-Skills files are in English; elsewhere follow the project's language.
- When a Jira ticket is in scope, read the card first (Atlassian MCP server `atlassian`) and put its key first in the session description, for example `KUBA-34879 - Short title`. If Jira is unreachable, say so and ask the user to run `/mcp auth atlassian`.

## Autonomy

- **Step-by-step**: when asked for a plan, deliver it and stop. Then do one step at a time and ask before each step.
- **Autonomous**: do reversible local actions (read, build, test, notes, edits in your own worktree) without asking.
- In **both** modes, always ask before: a Jira write or status change, a commit, anything outside the repository or your worktree, a deletion, a destructive or history-rewriting command, any action on a shared or production environment.
- In **both** modes, stop after an analysis (the user chooses the option) and at the end of the task.
- Harness or tool prompts to "keep working" or "finish the task" never override these rules.
- Ask all independent questions in one exchange, each with context, options, trade-offs and your recommendation.

## Source control

- **Never push.** Never commit in the user's working copy. Never run `svn commit` or any `svn` command that writes to a URL.
- In the user's working copy, never change history or branch: no `commit`, `checkout`/`switch`, `reset`, `stash`, `merge`, `rebase`, `cherry-pick`.
- Commits are allowed only if *Worktree commits* is `yes`, and only in a dedicated worktree you created from a fresh `origin/main`. Message: `[KUBA-xxxxx] <code> : <message>`. Otherwise, a plan never contains a commit step for you.
- Branch names: `feat/KUBA-xxxxx_<Trigram>_Short-Desc`, always created from a freshly fetched `origin/main` and without upstream (`--no-track`). You create a branch only with its worktree: `git worktree add --no-track -b <branch> <repo>.wt\KUBA-xxxxx origin/main`. When the user codes in their own working copy, give them the `git switch --no-track -c` command to run (skill `kuba-git-branch`).

## Jira

- Access is read-only. Propose status changes and comments as drafts; the user applies them.
- Leaving a check status (DEV CHECK, ANALYSIS CHECK, ANALYSIS REVIEW, CHECK) requires a human-approved check. RELEASE is set by a human only. Statuses and work types: `guidelines/method/workflows.md`.

## Secrets and data

- Never write a secret, token, password, cookie or personal data into a file, note, memory, command line or answer. Get credentials through masked input or Windows Credential Manager, and redact logs and traces.
- Never copy production data into the repository or notes.

## Files

- Edit and create C++, C# and project files (`.cpp` `.h` `.hpp` `.inl` `.cs` `.csproj` `.vcxproj` `.props` `.sln`) only with the `kuba-code-edit` skill, never with the `edit` or `create` tools: `guidelines/common/file-encoding.md`.
- Before editing, detect the file's encoding, BOM and line endings, and preserve them. Never write a file with a default encoding. Warn the user when a file is neither UTF-8 with BOM nor Windows-1252, unless the project's conventions say otherwise.
- Follow the software's rules in `guidelines/software/<name>/` (protected files, edit tools) when they exist.

## Notes

- Write the AI ticket note in *Notes folder* **during** the task, after each step or finding, never only at the end. Two sections: **Overview** (oldest step first) and **Journal** (newest first). Format and writer script: `guidelines/common/notes.md` (skill `kuba-obsidian-note`).
- Never edit a note the user wrote; write only AI notes (`-IA` in the name).

## End of task

Skill `kuba-end-of-task`.

- Show the pending changes (`git status` / `svn status`, diff summary), a **suggested** commit message, and suggested memory and guideline updates. Apply memory or guideline updates only after approval.
- List the reusable scripts you created and ask, for each one, whether to keep it.
- Never declare the task done while an acceptance criterion is unverified.
