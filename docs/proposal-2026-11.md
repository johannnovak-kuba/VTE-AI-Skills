# Proposal: merging our AI guidelines for software development at KUBA

**Status:** historical proposal (2026-11-30), kept for context. Current decisions: [decisions.md](decisions.md).

## 1. Why

Three of us built AI working guidelines independently. They overlap, sometimes conflict, and none is complete on its own. The goal is one shared, portable set that every developer can load in their AI assistant.

| Source | Author | Nature | Strengths |
|---|---|---|---|
| `METHODE-GENERIQUE` | Eloi | Multi-session process ("chantier") | Rigorous scoping, NRAD/I/NRFI/V breakdown, Jira cards, estimates, manual/API test scenarios with reports, OAuth module, secret handling |
| `IA` | Nico | Master system prompt + library of task prompts | Behaviour principles (facts vs hypotheses, no invention, token economy), prompts per task type (scoping, diagnosis, impact, review, API/OpenAPI, frontend, C4/ERD/sequence) |
| `IA Guidelines` (shared drive) | Johann | Persistent rules + project knowledge | Never-commit rule, ask-before-step, Obsidian ticket notes, file-encoding tooling, Copilot Memory sync, WSSales/TPVC/SBI knowledge and scripts |

## 2. Proposed architecture: three layers

1. **Core (always on):** Nico's master prompt, condensed. How the assistant behaves.
2. **Common rules (always on):** non-negotiables: source control, autonomy mode, questions, secrets, encoding, notes, end of task.
3. **On demand:** Eloi's chantier method (for large work), Nico's task prompts, project-specific knowledge (WSSales, TPVC, SBI…).

**Precedence:** explicit user request > chantier/parent-ticket decisions > project rules > common rules > core.

### Delivery as Copilot "skills"

| What | Mechanism | Loaded |
|---|---|---|
| Core + common rules | Custom instructions folder on the shared drive (`COPILOT_CUSTOM_INSTRUCTIONS_DIRS`) | Always |
| Everything else | Skills (a folder with `SKILL.md` + its scripts) on the shared drive (`skillDirectories` setting) | Only when relevant |

- A skill can be picked **automatically** by the AI (from its description) **and/or** called manually as `/<name>`. Frontmatter can restrict it to manual only (`disable-model-invocation: true`) or AI only (`user-invocable: false`).
- Benefit: much smaller context per session (today: "read every guideline at start"); scripts live next to the rules that use them.
- Critical rules (e.g. never commit) stay in the always-on instructions, because an automatic skill is not guaranteed to load.
- Skills are prefixed `kuba-` to avoid name clashes with plugin skills.

Proposed skills:

| Skill | Content | Invocation |
|---|---|---|
| `kuba-chantier` | Scoping of large work (Eloi), templates, bootstrap script | Manual (the AI proposes it) |
| `kuba-subtask` | Start a subtask from the parent ticket note | Auto + manual |
| `kuba-estimate` | Short range or detailed table | Auto + manual |
| `kuba-jira-card` | Feature/bug cards, subtask description format | Auto + manual |
| `kuba-api-scenario` | PowerShell API scenarios, OAuth, reports (Eloi rule 10 + WSSales harness) | Auto + manual |
| `kuba-code-edit` | Encoding-safe edits of C++/C# files | Auto |
| `kuba-obsidian-note` | Ticket note format and writer script | Auto |
| `kuba-end-of-task` | Pending diff, suggested commit message, memory/guideline updates | Auto |
| `kuba-<task>` | Nico's prompts (diagnose bug, impact analysis, code review, C4…) | Auto + manual |
| `wssales-*`, `tpvc-*`, `sbi-*` | Project knowledge and scripts | Auto |

## 3. Decisions proposed so far (Johann): please challenge them

| # | Topic | Proposal |
|---|---|---|
| D1 | Autonomy | **Toggle per session**, asked at startup, with the user's stored preference as the default: *step-by-step* (plan, then ask before each step) or *autonomous* (reversible local actions without confirmation). |
| D2 | Language | Guidelines written in **English**. |
| D3 | Estimates | **Short range** (assumptions, confidence) after each analysis for simple or medium tasks; **detailed table** per checklist item (human hours at 8 h/day, Copilot credits, full-Copilot time) for large tasks or tasks with many dependencies. |
| D4 | Ticket note | Two sections: **Overview**, oldest step first (one line per milestone, a quick read of the whole task), and **Journal**, newest first (details of each step). |
| D5 | Chantier vs normal mode | Every task starts in **normal mode**. If the analysis shows ≥ 3 subtasks, ≥ 2 repos/components or more than ~2 person-days, the AI **proposes** chantier mode. Chantier mode = scoping session producing a **parent ticket note** (overview, decisions D1…, subtask table with NRAD/I/NRFI/V, dependencies, estimates, status). Each subtask is then a **normal session** with its own note linked to the parent. Eloi's pilot session is dropped for now. |
| D6 | Kept from Eloi | NRAD/I/NRFI/V breakdown, at most 6 files and 1,000 lines per batch, all questions in one exchange at scoping, Jira writes only after explicit approval, commit message `[KUBA-xxx] CODE : message`. |
| D7 | Kept from Nico | Master prompt as the core; facts vs hypotheses vs decisions; no invented APIs, fields or results; token economy; task prompt library. |
| D8 | Kept from Johann | AI never commits (the user commits); encoding-safe edit tooling; shared-drive storage; memory ↔ guideline sync; project folders. |

## 4. Open questions for the team

| # | Question | Options |
|---|---|---|
| ❓1 | Git: may the AI commit **locally in a worktree** (Eloi's flow: worktree commit → patch → apply to the working copy), or never commit at all (SVN-style rule)? | Allow in worktree only / never |
| ❓2 | Skills content: move the guideline text **into** the skill folders (single source), or keep `Guidelines\*.md` and have skills point to them? | Move / point |
| ❓3 | Nico's prompts: one skill per prompt (~25 slash commands) or grouped by family (~7)? | Per prompt / per family |
| ❓4 | Loading: directly from the shared drive (setting + environment variable), or copied locally into `~/.copilot\skills`? | Shared drive / local copy |
| ❓5 | Which AI clients does each of us use (Copilot CLI, VS Code, Copilot app…)? The skills/instructions formats must work for all. | — |
| ❓6 | Are the D5 thresholds (3 subtasks / 2 repos / 2 person-days) right? | — |
| ❓7 | Anything in your own guidelines that this proposal loses or weakens? | — |

## 5. Correspondence table (condensed)

| Topic | Eloi | Nico | Johann | Merge |
|---|---|---|---|---|
| Autonomy | Batch validation, one stage per session | Act without confirmation when clear | Plan, then ask before each step | D1 toggle |
| Questions | All in one exchange with options and a recommendation | Targeted, not a questionnaire | Via a question form | Eloi's format + Nico's restraint |
| Source control | Worktree commits, patches, never commit in the working repo | No history change without authorization | Never commit | ❓1 |
| Work breakdown | NRAD/I/NRFI/V, ≤ 6 files / 1,000 lines | Coherent verifiable tasks | — | D6 |
| Jira | Optional, non-dev-readable cards, writes need approval | Feature/bug card templates | Ticket number in session title | Combine all three |
| Estimates | 3 separate measures, per-item table | Range after each analysis | — | D3 |
| Tracking | `JOURNAL.md`, oldest first | — | Ticket note, newest first | D4 |
| Session hand-off | REPRISE + start message, never reuse a session | Hand-off prompt | Resume the session | D5 (parent note) |
| Tests | Automated tests mandatory, manual tests with full API calls, PowerShell scenarios + reports | Useful regression tests, no implementation copies | WSSales harness, TestAuto reports | Eloi's requirements + Nico's limits; merge harnesses |
| Encoding | Keep BOM/line endings, use patches | — | Mandatory edit script, per-extension table | Johann's rules + patches for Git |
| Memory / decisions | D1, D2… never re-asked | Facts vs hypotheses, latest decision wins, no secrets | Memory ↔ guideline sync | Combine all three |
| Tools | `Outils\<tool>\README.md` | — | `asset\<guideline>\` | Skill folders |
| Cost | Opus by default, short context | Token-economy section | — | Combine |
| Project knowledge | `DEPOTS.md` table | Generic tech context | WSSales/TPVC/SBI folders | Project skills with a DEPOTS-style header |
| Task prompts | — | Full library | — | `kuba-<task>` skills |
| Secrets | Very detailed (DPAPI, masked input, redaction) | No secrets in memory | No secrets in notes | Eloi's rules as the reference |
| End of task | Closing step (journal, docs, PR description) | Result + checks + limits | Diff, commit message, memory suggestions | Single checklist |

## 6. Next steps

1. Collect feedback on sections 3 and 4.
2. Freeze decisions, then build the `Instructions\` folder and a first pilot skill (e.g. `kuba-code-edit` or `kuba-jira-card`).
3. Try it for a week, adjust, then migrate the remaining content.

**How to give feedback:** reply per item number (D1…D8, ❓1…❓7): agree / disagree / amend, plus anything missing.

## 7. Decisions

Decisions taken after this proposal are tracked in [decisions.md](decisions.md); the numbering there is authoritative.
