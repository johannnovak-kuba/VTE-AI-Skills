# VTE-AI-Skills

Shared AI knowledge for KUBA software development (VTE team): always-on instructions, reference guidelines and Copilot skills.

It merges three earlier sources: Eloi's `METHODE-GENERIQUE` (multi-session "chantier" method), Nico's `IA` (master prompt and task prompts) and Johann's `IA Guidelines` (persistent rules, encoding tools, project knowledge). Decisions and open questions: [docs/decisions.md](docs/decisions.md).

## What's in the repository

| Folder | What it holds | When the AI reads it | Go there to… |
|---|---|---|---|
| [`instructions/`](instructions/README.md) | `*.instructions.md`: core behaviour and non-negotiable rules (commits, autonomy mode, secrets, encoding) | **Always**, in every session | change a rule that applies to everyone |
| [`guidelines/`](guidelines/README.md) | Reference text, the single source of truth: `common/` cross-project rules · `method/` how to work ([workflows](guidelines/method/workflows.md), chantier, estimates, tests) · `tasks/` task families · `software/<name>/` wssales, sbi, tpvblack, hal, wscustomer | When a skill or instruction points to it | read or fix how something is done |
| [`skills/`](skills/README.md) | One folder per skill: `SKILL.md` (points to the guidelines) + `scripts/` | When the task matches the skill's description, or on `/<skill-name>` | add or change a skill ([naming and writing rules](skills/README.md#naming-convention)) |
| [`templates/`](templates/README.md) | Templates for a new skill and for notes | When it creates a skill or a note | start a new skill |
| [`tools/`](tools/README.md) | `Install.ps1` and maintenance scripts | Never: you run them | [install](#installation), validate |
| [`docs/`](docs/README.md) | [Decisions](docs/decisions.md) and proposal history | Never | understand why things are as they are |

**Precedence when rules conflict:** explicit user request > chantier/parent-ticket decisions > software guidelines > common guidelines > core instructions.

## Installation

Prerequisites: [PowerShell 7+](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows) (`winget install Microsoft.PowerShell`); the script stops under Windows PowerShell 5.1. Also Git and Copilot CLI.

Clone the repository into any folder (its path must not contain a comma), then run `tools\Install.ps1` in a `pwsh` terminal:

```powershell
git clone https://github.com/johannnovak-kuba/VTE-AI-Skills.git
cd VTE-AI-Skills/tools
.\Install.ps1 -WhatIf   # optional: shows what would change
.\Install.ps1
```

The script resolves every path from its own location (works from any current folder) and:

- registers `skills\` as a skill directory (`copilot skill add`, stored in `~/.copilot/settings.json` under `"skillDirectories"`);
- asks for your **preferences** and writes them to `%USERPROFILE%\.vte-ai-skills\preferences.instructions.md` (hidden folder, outside the repository):

  | Preference | Values | Default |
  |---|---|---|
  | Language | `English`, `French` (you can always write in either) | `English` |
  | Autonomy default | `step-by-step`, `autonomous` (announced at session start) | `step-by-step` |
  | Worktree commits | `no`, `yes` (commits only in a dedicated worktree, never push) | `no` |
  | Trigram | 3 letters, used in branch names | — |
  | Notes folder | your vault, for example | `%USERPROFILE%\.vte-ai-skills\notes` |

- adds `instructions\` and the preferences folder to the user environment variable `COPILOT_CUSTOM_INSTRUCTIONS_DIRS`. The list is comma-separated, and entries that are already there are kept;
- adds the Atlassian MCP server `atlassian` for Jira, limited to **read-only** tools (it warns if an existing `atlassian` server exposes write tools).

To skip the questions, pass the values: `.\Install.ps1 -Language French -Autonomy step-by-step -WorktreeCommits no -Trigram ABC -NotesDir D:\Vault`. Run it again to change them (it shows the current values and asks).

You can run it again safely. `.\Install.ps1 -Uninstall` removes the skill and instruction registrations and keeps your preferences and the Jira server; add `-RemovePreferences` to delete the preferences file too (notes are never deleted).

If scripts are blocked by the execution policy, run `pwsh -ExecutionPolicy Bypass -File .\Install.ps1`.

Restart your terminal and Copilot CLI, then check:

```powershell
copilot skill list          # kuba-* skills must appear
copilot instruction list    # *.instructions.md files must appear as [external]
```

First time only, sign in to Jira: start `copilot`, run `/mcp auth atlassian` and log in with your KUBA Atlassian account.

Update with `git pull`: no reinstall needed.

> ⚠️ Do not install a skill with `copilot skill add <url>`: it downloads only the single `SKILL.md` file, so the skill loses its scripts and its links to `guidelines/`.

## File conventions

| Files | Encoding | Line endings |
|---|---|---|
| `*.md`, `*.py`, `*.json`, `*.yml` | UTF-8 without BOM | LF |
| `*.ps1`, `*.psm1`, `*.psd1` | UTF-8 with BOM | CRLF |

Enforced by [`.gitattributes`](.gitattributes). Language: English.

## Contributing

- Work on a branch and open a pull request; the AI never pushes.
- One concern per guideline file, one purpose per skill. Update the guideline and the skill in the same change.
- Record new team decisions in [docs/decisions.md](docs/decisions.md).
