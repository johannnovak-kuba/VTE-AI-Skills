# Skills

One folder per skill: `<skill-name>/SKILL.md`, plus optional `scripts/`, `references/` and `assets/`. Naming and writing rules: see the root README.

Register this folder once with `copilot skill add <repo>\skills`.

## Planned skills

| Skill | Purpose | Invocation | Phase |
|---|---|---|---|
| `kuba-code-edit` | Encoding-safe edits of C++/C# files (`Edit-CodeFile.ps1`, `check_file_encoding.ps1`) | Auto | 3 |
| `kuba-obsidian-note` | Ticket note format (overview + journal) and writer script | Auto | 3 |
| `kuba-git-branch` | Branch naming and creation from the trunk | Auto | 3 |
| `kuba-api-docs` | Stoplight / KUBA-Docs contracts | Auto | 3 |
| `kuba-estimate` | Short range or detailed per-item table | Auto + manual | 3 |
| `kuba-ticket-write` | Feature/bug cards, subtask description, checklist | Auto + manual | 3 |
| `kuba-end-of-task` | Pending diff, suggested commit message, memory and guideline updates | Auto | 3 |
| `kuba-wssales-*` | Build, tests, test harness, dump analysis, TestAuto reports | Auto | 4 |
| `kuba-sbi-*`, `kuba-tpvblack-*`, `kuba-hal-*`, `kuba-wscustomer-*` | Software knowledge | Auto | 4 |
| `kuba-chantier` | Scoping of a large piece of work into a parent note and subtasks | Manual only | 5 |
| `kuba-subtask` | Start a subtask from its parent note | Auto + manual | 5 |
| `kuba-api-scenario` | PowerShell API scenarios with OAuth and reports | Auto + manual | 5 |
| `kuba-investigation`, `kuba-development`, `kuba-api-data`, `kuba-frontend`, `kuba-review`, `kuba-delivery`, `kuba-architecture` | Task families from Nico's prompts | Auto + manual | 5 |

Names are provisional until each skill is written.
