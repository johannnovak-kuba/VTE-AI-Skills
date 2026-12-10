# Skills

One folder per skill: `<skill-name>/SKILL.md`, plus optional `scripts/`, `references/` and `assets/`. The whole folder is registered in Copilot CLI by [`tools/Install.ps1`](../tools/README.md); a new skill is picked up without reinstalling.

## Naming convention

Skills follow the open [Agent Skills specification](https://agentskills.io/specification).

| Rule | Detail |
|---|---|
| Characters | Lowercase `a-z`, `0-9` and hyphens only. No underscore, no uppercase, no `--`, no leading or trailing hyphen |
| Length | 64 characters maximum; aim for at most 3 words after the prefixes |
| Folder | The `name` field in `SKILL.md` must equal the folder name |
| Cross-project skill | `kuba-<skill>`, e.g. `kuba-code-edit`, `kuba-obsidian-note` |
| Software skill | `kuba-<software>-<skill>`, e.g. `kuba-wssales-test-harness` |
| Purpose, not request | A skill is named after its purpose, never after a ticket number or a one-off client request |

## Writing a skill

1. Copy [`templates/skill/SKILL.md`](../templates/skill/SKILL.md) to `skills/<skill-name>/SKILL.md`.
2. Write the `description`: **what** the skill does and **when** to use it, with the keywords a user would type. The agent picks skills from this text only.
3. Keep `SKILL.md` short: steps and pointers. Put the reference text in `guidelines/` and link it with a relative path (`../../guidelines/...`).
4. Put the scripts in `skills/<skill-name>/scripts/` and call them with paths relative to the skill folder.
5. Add `disable-model-invocation: true` if the skill must only run on an explicit `/<skill-name>` (e.g. `kuba-chantier`).
6. Never commit secrets, tokens, personal data or machine-specific config: provide a `*.example.json` instead.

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
