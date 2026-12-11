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

1. Copy [`templates/skill/SKILL.template.md`](../templates/skill/SKILL.template.md) to `skills/<skill-name>/SKILL.md` (the template is not named `SKILL.md`, so Copilot does not load it as a skill).
2. Write the `description`: **what** the skill does and **when** to use it, with the keywords a user would type. The agent picks skills from this text only.
3. Keep `SKILL.md` short: steps and pointers. Put the reference text in `guidelines/` and link it with a relative path (`../../guidelines/...`).
4. Put the scripts in `skills/<skill-name>/scripts/` and call them with paths relative to the skill folder. To use another skill's script, tell the agent to load that skill first and to call the script from that skill's folder (never a `..\<other-skill>` path): Copilot runs a skill's script without a permission prompt only once that skill is loaded.
5. Add `disable-model-invocation: true` if the skill must only run on an explicit `/<skill-name>` (e.g. `kuba-chantier`).
6. Never commit secrets, tokens, personal data or machine-specific config: provide a `*.example.json` instead.

## Skills

| Skill | Purpose | Invocation | Phase | Status |
|---|---|---|---|---|
| [`kuba-jira`](kuba-jira/SKILL.md) | Read Jira cards (read-only MCP); draft cards, subtask descriptions (NRAD/I/NRFI/V), comments and status proposals | Auto + manual | 3 | done |
| [`kuba-analysis`](kuba-analysis/SKILL.md) | Work type A: existing vs expected, impacts, options, tests, questions, estimate, stop | Auto + manual | 3 | done |
| [`kuba-dev`](kuba-dev/SKILL.md) | Work types B/C: worktree, baseline, batches, post-validation, hand-off | Auto + manual | 3 | done |
| [`kuba-dev-check`](kuba-dev-check/SKILL.md) | Work type D: read-only post-validation of someone else's change, findings by severity, proposed verdict | Auto + manual | 3 | done |
| [`kuba-code-edit`](kuba-code-edit/SKILL.md) | Encoding-safe edits of C++/C# files (`Edit-CodeFile.ps1`, `check_file_encoding.ps1`) | Auto | 3 | done |
| [`kuba-obsidian-note`](kuba-obsidian-note/SKILL.md) | Ticket note: find or create, Overview and Journal, `Write-Note.ps1` writer script, resume | Auto | 3 | done |
| [`kuba-git-branch`](kuba-git-branch/SKILL.md) | Branch name and creation from a fresh `origin/main`, without upstream: a worktree when the AI codes, exact commands for the user to run when the user codes | Auto | 3 | done |
| `kuba-api-docs` | Stoplight / KUBA-Docs contracts | Auto | 3 | planned |
| [`kuba-end-of-task`](kuba-end-of-task/SKILL.md) | Read-only wrap-up of pending changes (AI worktree or user working copy): light post-validation, commit message, note, memory and guideline suggestions; reused by `kuba-dev` step 9 | Auto | 3 | done |
| [`kuba-wssales-build`](kuba-wssales-build/SKILL.md) | ServeurVente / WSSales x86 build and unit tests (`Build-SaleServer.ps1`): Visual Studio with the right toolset, IIS Express check, short error triage, `Debug.Assert` dialog suppressed | Auto | 4 | done |
| `kuba-wssales-*` | Test harness, TestAuto reports | Auto | 4 | planned |
| `kuba-sbi-*`, `kuba-tpvblack-*`, `kuba-hal-*`, `kuba-wscustomer-*` | Software knowledge | Auto | 4 | planned |
| `kuba-chantier` | Scoping of a large piece of work into a parent note and subtasks, with a detailed estimate table ([estimates](../guidelines/method/estimates.md#detailed-table)) | Manual only | 5 | planned |
| `kuba-subtask` | Start a subtask from its parent note | Auto + manual | 5 | planned |
| `kuba-api-scenario` | PowerShell API scenarios with OAuth and reports (work type F) | Auto + manual | 5 | planned |
| `kuba-investigation`, `kuba-api-data`, `kuba-frontend`, `kuba-review`, `kuba-delivery`, `kuba-architecture` | Task families from NDZ's prompts (work type E: `kuba-investigation`) | Auto + manual | 5 | planned |

Names of planned skills are provisional until each skill is written.
