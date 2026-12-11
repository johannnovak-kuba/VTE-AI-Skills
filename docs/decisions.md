# Decisions

Team decisions for this repository. Add new ones at the bottom with the next number; never renumber. The original proposal and correspondence table: [proposal-2026-11.md](proposal-2026-11.md).

## Accepted

| # | Decision | Date | From |
|---|---|---|---|
| D1 | Autonomy is a **toggle per session**, asked at startup, defaulting to the user's stored preference: *step-by-step* (plan, then ask before each step) or *autonomous* (reversible local actions without confirmation) | 2026-11-30 | JNO |
| D2 | Guidelines and skills are written in **English** | 2026-11-30 | JNO |
| D3 | Estimates: **short range** (assumptions, confidence) after each analysis for simple or medium tasks; **detailed per-item table** (human hours at 8 h/day, Copilot credits, full-Copilot time) for large tasks or tasks with many dependencies | 2026-11-30 | JNO |
| D4 | Ticket note has two sections: **Overview**, oldest step first, and **Journal**, newest first | 2026-11-30 | JNO |
| D5 | Every task starts in **normal mode**. At ≥ 3 subtasks, ≥ 2 repos/components or more than ~2 person-days, the AI **proposes** (never imposes) **chantier mode**: a scoping session producing a parent note (overview, decisions, subtask table with NRAD/I/NRFI/V, dependencies, estimates, status). Each subtask is then a normal session with its own note linked to the parent. No pilot session for now | 2026-11-30 | JNO |
| D6 | Kept from ELE: NRAD/I/NRFI/V breakdown, at most 6 files and 1,000 diff lines per batch, all questions in one exchange at scoping, Jira writes only after explicit approval, commit message `[KUBA-xxx] CODE : message` | 2026-11-30 | JNO |
| D7 | Kept from NDZ: master prompt as the core; facts vs hypotheses vs decisions; no invented APIs, fields or results; token economy; task prompts | 2026-11-30 | JNO |
| D8 | Kept from JNO: encoding-safe edit tooling, memory ↔ guideline sync, software knowledge folders | 2026-11-30 | JNO |
| D9 | `VTE-AI-Skills` is the single source; layout `instructions/`, `guidelines/`, `skills/`, `templates/`, `tools/`, `docs/` | 2026-12-10 | JNO |
| D10 | Skill names follow the open Agent Skills specification: lowercase `a-z0-9` and hyphens, 64 characters maximum, `name` = folder name | 2026-12-10 | JNO |
| D11 | Naming: `kuba-<skill>` (cross-project) and `kuba-<software>-<skill>` with software in `wssales`, `sbi`, `tpvblack`, `hal`, `wscustomer`; about 3 words maximum after the prefixes | 2026-12-10 | JNO |
| D12 | A skill is named after its **purpose**, never after a ticket number or a one-off client request | 2026-12-10 | JNO |
| D13 | NDZ's task prompts are grouped **by family** (about 7 skills) | 2026-12-10 | JNO, NDZ |
| D14 | `guidelines/*.md` is the reference text; skills **point** to it rather than duplicate it | 2026-12-10 | NDZ |
| D15 | Installation: clone the repository anywhere, then run `tools\Install.ps1` (PowerShell 7+ required; it throws otherwise). It runs `copilot skill add <repo>` (the root, since D25) and appends `<repo>\instructions` to `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` (comma-separated; `;` loads nothing). No absolute paths in the repository. Do not use `copilot skill add <url>`, which fetches only one `SKILL.md` | 2026-12-10 | NDZ, verified |
| D16 | Source control: the AI may commit **only in a dedicated worktree**, never in the user's working copy, and never pushes. **Opt-in per user**; default is no commit at all | 2026-12-10 | ELE (compromise) |
| D17 | Per-user preferences live **outside the repository**, in the user's hidden folder `%USERPROFILE%\.vte-ai-skills\`: chat language, autonomy default, worktree-commit opt-in (D16), trigram, notes vault path. `tools\Install.ps1` asks for them and writes `preferences.instructions.md` (with the repository folder, so instructions can point to `guidelines/...`), loaded through `COPILOT_CUSTOM_INSTRUCTIONS_DIRS`. The AI may change this file only after the user approves each edit; `-Uninstall` keeps it, `-RemovePreferences` deletes it, notes are never deleted | 2026-12-10 | JNO |
| D18 | Chat language is chosen at session start (default from preferences); when the user writes in French, the AI answers in French. Files stay in English (D2) | 2026-12-10 | JNO |
| D19 | Session start (D1): the AI **announces** the autonomy mode saved in the preferences and does not wait for an answer; the user switches by saying so | 2026-12-10 | JNO |
| D20 | Notes go to the vault path from the preferences, otherwise to `%USERPROFILE%\.vte-ai-skills\notes\` | 2026-12-10 | JNO |
| D21 | Jira statuses and who moves them: see [workflows](../guidelines/method/workflows.md#jira-statuses). Every status change needs the user's approval; leaving a *CHECK* status (including to **ANALYSIS DONE**) requires a human-approved check; **RELEASE** is set by a human only | 2026-12-10 | JNO |
| D22 | Jira access is **mandatory**, through the official Atlassian MCP server (`https://mcp.atlassian.com/v2/mcp`, OAuth per user), **read-only** for now: tools allowlist `atlassianUserInfo,getAccessibleAtlassianResources,discover,executeRead,getJiraIssue` (no `executeWrite`/`executeDestructive`), added by `tools\Install.ps1`; each user signs in once with `/mcp auth atlassian` (the installer offers to start it: `copilot -i "/mcp auth atlassian"`). Fallback: REST API with a personal token in Windows Credential Manager | 2026-12-10 | JNO, verified |
| D23 | Work types (analysis, full-AI dev, AI-assisted dev, AI-assisted DevCheck, bug investigation, API scenarios), the chantier split by Jira type, one worktree per subtask, and a mandatory post-validation are defined in [workflows](../guidelines/method/workflows.md) | 2026-12-10 | JNO, ELE |
| D24 | One `kuba-jira` skill covers reading cards **and** drafting Jira text (cards, subtask descriptions, comments, status proposals); the planned `kuba-ticket-write` is merged into it. Reference text: [Jira guideline](../guidelines/common/jira.md). Verified: a write operation sent through `executeRead` does not run | 2026-12-11 | JNO |
| D25 | `Install.ps1` registers the **repository root** as the skill directory, not `skills/`: Copilot only lets a skill read files inside a registered skill directory without asking (a trusted folder is not enough), and skills link to `guidelines/`. The skill template is named `SKILL.template.md` so the recursive scan does not load it | 2026-12-11 | verified |
| D26 | No `kuba-estimate` skill: estimates follow the [estimates guideline](../guidelines/method/estimates.md). `kuba-analysis` covers a request for an estimate only (it reads only what the estimate needs, then stops), and `kuba-chantier` will produce the detailed table. One skill per trigger avoids two skills matching "estimate" | 2026-12-11 | JNO |
| D27 | Development (work types B/C, [development](../guidelines/method/development.md)): the Git worktree lives **next to** the repository (`<repo>.wt\KUBA-xxxxx`), created with `git worktree add --no-track -b` from a fresh `origin/main` after the user confirms the branch name and path. A baseline build and test run comes before any change. By default the change is handed over **uncommitted in the worktree**; the user commits and pushes from there. Patching the user's working copy (ELE's flow) is only on request. SVN: pending changes in the working copy, or a separate checkout if it already has unrelated changes | 2026-12-11 | JNO |
| D28 | Post-validation ([post-validation](../guidelines/method/post-validation.md)) is shared by `kuba-dev` (end of B/C) and `kuba-dev-check` (D). A DevCheck is **read-only**: the change is read with `git diff`, `gh pr diff` or `svn diff`. Builds and tests of someone else's branch run in a **detached worktree**, after the user confirms. Findings carry a severity (Blocking, Major, Minor, Suggestion) and are marked introduced or pre-existing. The AI proposes a verdict but never approves the check (D21) | 2026-12-11 | JNO |
| D29 | Ticket notes ([notes](../guidelines/common/notes.md)): one AI note per ticket, `KUBA-xxxxx-IA - <card summary>.md`, directly in *Notes folder*. Obsidian users point it at their vault's AI folder, e.g. `<vault>\IA`. Ticket data goes in `asset\KUBA-xxxxx\`. Header line, then **Overview** (a **Now** line and a milestone table, oldest first), then **Journal** (`### yyyy-MM-dd HH:mm — <step>: <summary>`, newest first). Notes are written only through `skills/kuba-obsidian-note/scripts/Write-Note.ps1` (UTF-8 without BOM, LF, timestamps from the clock), in the user's chat language. The AI never edits a note the user wrote | 2026-12-11 | JNO |
| D30 | Keep `kuba-git-branch` and `kuba-end-of-task` as small skills, so that AI-assisted manual development (work type C) is covered: the AI never switches branches in the user's working copy, it gives the commands for the user to run; `kuba-end-of-task` only reads pending changes and `kuba-dev` step 9 reuses it | 2026-12-11 | JNO |
| D31 | WSSales builds and unit tests run only through `kuba-wssales-build`: whole solution, x86, a Visual Studio installation that has the core's toolset; the "Any CPU plus manual DLL copy" fallback is dropped. Unit tests run from a temporary copy of the test binaries with the `Debug.Assert` dialog disabled, and the assert messages are reported. Protected and expected local files are listed in the [repository sheet](../guidelines/software/wssales/README.md) | 2026-12-11 | JNO |

## Clarifications

- **D5 thresholds do not block anything**: they only make the AI propose chantier mode during analysis. Long tasks run normally in autonomous mode (D1).
- Only `*.instructions.md` files are loaded from the instructions folder (verified with `copilot instruction list`, CLI 1.0.124).
- Copilot CLI accepts underscores in skill names, but the open standard does not; hyphens keep skills portable to other tools (D10).

## Open

| # | Question |
|---|---|
| Q1 | Which AI clients does each team member use (Copilot CLI, VS Code, other)? Check that instructions and skills load in each |
| Q2 | Are the D5 thresholds right (3 subtasks / 2 repos / 2 person-days)? |
| Q3 | Should the repository move from a personal GitHub account to a KUBA organisation? |
