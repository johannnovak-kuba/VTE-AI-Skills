# Instructions (always loaded)

Every `*.instructions.md` file in this folder and its subfolders is loaded in **every** Copilot session, through the `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` environment variable (see the root README). Other files, such as this README, are ignored.

The same variable also loads each user's `%USERPROFILE%\.vte-ai-skills\preferences.instructions.md` (language, autonomy default, worktree commits, trigram, notes folder), written by `tools/Install.ps1`. Rules here refer to these preferences by name instead of hard-coding them.

Keep these files **short**: they cost context in every session. Put details in `guidelines/` and let skills load them on demand.

## Files

| File | Content | Source | Status |
|---|---|---|---|
| [`00-core.instructions.md`](00-core.instructions.md) | Assistant behaviour: facts vs hypotheses vs decisions, no invention, design, estimates, code changes, verification, token economy, communication | Nico, master prompt (condensed; deliverable-specific parts go to skills) | done |
| [`10-rules.instructions.md`](10-rules.instructions.md) | Non-negotiables: session start (language, autonomy mode, Jira card), autonomy, source control (commits only in a dedicated worktree, opt-in, never push), Jira approvals and statuses, secrets, file encoding, notes, end of task | Johann + Eloi | done |

Rule of thumb: a rule goes here only if missing it once would cause damage (lost data, commit, leaked secret, corrupted encoding). Everything else is a skill.
