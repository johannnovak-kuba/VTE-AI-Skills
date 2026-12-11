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
| [`tools/`](tools/README.md) | `Install.ps1` and maintenance scripts | Never: you run them | [install](tools/README.md#install), validate |
| [`docs/`](docs/README.md) | [Decisions](docs/decisions.md) and proposal history | Never | understand why things are as they are |

**Precedence when rules conflict:** explicit user request > chantier/parent-ticket decisions > software guidelines > common guidelines > core instructions.

## Installation

Clone the repository and run `tools\Install.ps1` in PowerShell 7. Steps, preferences, uninstall and troubleshooting: [tools/README.md](tools/README.md#install).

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
