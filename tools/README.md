# Tools

Repository-level scripts (not tied to one skill). Each script resolves paths from its own location, so it runs from any folder.

| Script | Purpose | Phase |
|---|---|---|
| `Install.ps1` | Installs VTE-AI-Skills in Copilot CLI for the current user: see [Install](#install) | 1-2 (done) |
| `Test-Skills.ps1` | Validates every `skills/*/SKILL.md`: frontmatter present, `name` = folder name, naming convention, description length, relative links resolve, no secret files | 6 |

## Install

You need PowerShell 7, Git and Copilot CLI. Install any that are missing:

```powershell
winget install --id Microsoft.PowerShell --exact   # PowerShell 7 (pwsh)
winget install --id Git.Git --exact
winget install --id GitHub.Copilot --exact         # Copilot CLI; sign in on first start of `copilot`
```

Then open a new terminal so `pwsh`, `git` and `copilot` are on `PATH`.

1. Clone the repository (the path must not contain a comma) and run the installer in `pwsh`:

   ```powershell
   git clone https://github.com/johannnovak-kuba/VTE-AI-Skills.git
   .\VTE-AI-Skills\tools\Install.ps1
   ```

2. Answer the questions (see [Preferences](#preferences)). The last one, "Sign in to Jira now?", is asked on the first install: answer `yes`, Copilot opens and your browser asks you to sign in with your KUBA Atlassian account. Then type `/exit` in Copilot to finish the install. If Copilot asks whether to trust the folder, answer Yes.
3. Restart your terminal and Copilot CLI.
4. Check: `copilot skill list` shows the `kuba-*` skills.

To update, run `git pull`. You don't need to reinstall.

## Preferences

Stored in `%USERPROFILE%\.vte-ai-skills\preferences.instructions.md`, outside the repository. To change them, run `Install.ps1` again.

| Preference | Values | Default |
|---|---|---|
| Language | `English`, `French` (you can always write in either) | `English` |
| Autonomy default | `step-by-step`, `autonomous` (announced at session start) | `step-by-step` |
| Worktree commits | `no`, `yes` (commits only in a dedicated worktree, never pushes) | `no` |
| Trigram | 3 letters, used in branch names | — |
| Notes folder | where the AI writes its [ticket notes](../guidelines/common/notes.md), for example `<vault>\IA` | `%USERPROFILE%\.vte-ai-skills\notes` |

No questions: `.\Install.ps1 -Language French -Autonomy step-by-step -WorktreeCommits no -Trigram ABC -NotesDir D:\Vault\IA -JiraSignIn no`.

To sign in to Jira later (or again after the token expires): `copilot -i "/mcp auth atlassian"`, then `/exit`.

## Uninstall

`.\Install.ps1 -Uninstall` removes the registrations and keeps your preferences and the Jira server. Add `-RemovePreferences` to delete the preferences file too. Notes are never deleted.

## Troubleshooting

| Problem | Fix |
|---|---|
| "PowerShell 7 or later is required" | Install it (see above), then run the script from `pwsh` |
| `copilot` or `git` not found | Install it with winget (see above) and open a new terminal |
| Script blocked by the execution policy | `pwsh -ExecutionPolicy Bypass -File .\tools\Install.ps1` |
| No `kuba-*` skills, or `copilot instruction list` shows no `[external]` files | Restart the terminal and Copilot CLI |
| Jira tools fail or ask for authorization | Run `copilot -i "/mcp auth atlassian"`, sign in, then `/exit` (or `/mcp auth atlassian` inside `copilot`) |
| Install says the Jira sign-in needs an interactive terminal | You ran it with redirected input: run the command it prints from a normal terminal |
| Warning: the existing `atlassian` server exposes write tools | Run `copilot mcp remove atlassian`, then run `Install.ps1` again |

## What `Install.ps1` changes

`.\Install.ps1 -WhatIf` shows the changes without making them. Running the script again is safe.

| Where | Change |
|---|---|
| `~/.copilot/settings.json`, `skillDirectories` | Adds the repository root. Registering the root rather than `skills\` lets skills read `guidelines\` without asking (D25) |
| `%USERPROFILE%\.vte-ai-skills\` (hidden) | Preferences file |
| User variable `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` | Adds `instructions\` and the preferences folder; existing entries are kept (comma-separated) |
| Copilot MCP config | Adds the Atlassian server `atlassian` with read-only tools (D22). If you accept the Jira sign-in, starts `copilot -i "/mcp auth atlassian"`; the OAuth token is stored by Copilot |

> ⚠️ Do not install a skill with `copilot skill add <url>`: it downloads only the single `SKILL.md`, which loses its scripts and its links to `guidelines/`.
