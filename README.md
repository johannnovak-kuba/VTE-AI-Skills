# VTE-AI-Skills

Shared AI knowledge for KUBA software development (VTE team): always-on instructions, reference guidelines and Copilot skills.

It merges three earlier sources: Eloi's `METHODE-GENERIQUE` (multi-session "chantier" method), Nico's `IA` (master prompt and task prompts) and Johann's `IA Guidelines` (persistent rules, encoding tools, project knowledge). Decisions and open questions: [docs/decisions.md](docs/decisions.md).

## Layers

| Layer | Folder | Loaded | Content |
|---|---|---|---|
| Instructions | [`instructions/`](instructions/) | Always, in every session | Core behaviour and non-negotiable rules (never commit outside a dedicated worktree, autonomy mode, secrets, encoding pointer) |
| Guidelines | [`guidelines/`](guidelines/) | When a skill or instruction points to them | Reference text: the single source of truth, readable by humans |
| Skills | [`skills/`](skills/) | When the task matches the skill description, or with `/<skill-name>` | A `SKILL.md` that points to the guidelines, plus the scripts it needs |

**Precedence:** explicit user request > chantier/parent-ticket decisions > software guidelines > common guidelines > core instructions.

## Repository layout

```
VTE-AI-Skills/
├─ instructions/        *.instructions.md, always loaded
├─ guidelines/
│  ├─ common/           cross-project rules (source control, encoding, notes, git branches, secrets…)
│  ├─ method/           how to work: modes, chantier, estimates, Jira, tests, end of task
│  ├─ tasks/            task families (investigation, development, review, architecture…)
│  └─ software/<name>/  wssales, sbi, tpvblack, hal, wscustomer
├─ skills/<skill-name>/ SKILL.md + scripts/ (+ references/, assets/)
├─ templates/           skill and note templates
├─ tools/               maintenance scripts
├─ docs/                decisions, proposal history
└─ Install.ps1          registers the repository in Copilot CLI (see Installation)
```

## Installation

Prerequisites: [PowerShell 7+](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows) (`winget install Microsoft.PowerShell`); the script stops under Windows PowerShell 5.1. Also Git and Copilot CLI.

Clone the repository into any folder (its path must not contain a comma), then run `tools/Install.ps1` from the root of the clone in a `pwsh` terminal:

```powershell
git clone https://github.com/johannnovak-kuba/VTE-AI-Skills.git
cd VTE-AI-Skills/tools
.\Install.ps1 -WhatIf   # optional: shows what would change
.\Install.ps1
```

The script resolves every path from its own location and:

- registers `skills\` as a skill directory (`copilot skill add`, stored in `~/.copilot/settings.json` under `"skillDirectories"`);
- adds `instructions\` to the user environment variable `COPILOT_CUSTOM_INSTRUCTIONS_DIRS`. The list is comma-separated, and entries that are already there are kept.

You can run it again safely. `.\Install.ps1 -Uninstall` removes both registrations.

If scripts are blocked by the execution policy, run `pwsh -ExecutionPolicy Bypass -File .\Install.ps1`.

Restart your terminal and Copilot CLI, then check:

```powershell
copilot skill list          # kuba-* skills must appear
copilot instruction list    # *.instructions.md files must appear as [external]
```

Update with `git pull`: no reinstall needed.

> ⚠️ Do not install a skill with `copilot skill add <url>`: it downloads only the single `SKILL.md` file, so the skill loses its scripts and its links to `guidelines/`.

## Naming convention (skills)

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

1. Copy [`templates/skill/SKILL.md`](templates/skill/SKILL.md) to `skills/<skill-name>/SKILL.md`.
2. Write the `description`: **what** the skill does and **when** to use it, with the keywords a user would type. The agent picks skills from this text only.
3. Keep `SKILL.md` short: steps and pointers. Put the reference text in `guidelines/` and link it with a relative path (`../../guidelines/...`).
4. Put the scripts in `skills/<skill-name>/scripts/` and call them with paths relative to the skill folder.
5. Add `disable-model-invocation: true` if the skill must only run on an explicit `/<skill-name>` (e.g. `kuba-chantier`).
6. Never commit secrets, tokens, personal data or machine-specific config: provide a `*.example.json` instead.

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
