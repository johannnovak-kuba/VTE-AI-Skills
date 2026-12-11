# Workflows

How a Jira card becomes work for the AI: card types, statuses, work types, normal and chantier modes, and the checks at the end. Jira access, card templates and drafts: [Jira guideline](../common/jira.md). Skills (`kuba-jira`, `kuba-analysis`, `kuba-dev`, `kuba-dev-check`…) point here; decisions D1, D3, D5, D6, D16, D21–D23 in [decisions](../../docs/decisions.md).

## Jira card types

| Type | Written by / for | Contains | AI role |
|---|---|---|---|
| **US** (user story) | Product Owner: a feature request | Analysis and Dev subtasks, possibly for several services (not only VTE) | Parent: candidate for chantier mode |
| **TS** (technical story) | Dev engineer: a set of tasks reused by several US | Analysis and Dev subtasks; **must be linked** to its US and related cards | Parent, same lifecycle as a US |
| **Analysis** | Dev | What must be done: code analysis, existing vs expected, options | Leaf: work type A |
| **Dev subtask** | Dev | Development answering one problem; may be split to ease understanding | Leaf: work types B or C |
| **Bug** | Another team: an issue to fix | Preferably Analysis and Dev subtasks, following the US scheme | Parent: work type E first |

## Jira statuses

| Type | Workflow |
|---|---|
| Dev subtask | OPEN → DEV TO DO → DEV IN PROGRESS ⇄ INFORMATION NEEDED → DEV CHECK |
| US, TS | OPEN → SPEC REVIEW → ANALYSIS → ANALYSIS REVIEW → TO IMPLEMENT → IN PROGRESS → CHECK |
| Analysis | OPEN → ANALYSIS TO DO → ANALYSIS IN PROGRESS → ANALYSIS CHECK → ANALYSIS DONE |
| Bug | EVALUATION → TO DO - DEV → DEV - IN PROGRESS → DEV CHECK → RELEASE |

Rules (D21):

1. The AI **proposes** status changes; each one needs the user's approval. While Jira access is read-only (D22), the user applies them.
2. Leaving a check status (DEV CHECK, ANALYSIS CHECK, ANALYSIS REVIEW, CHECK) requires a **human-approved check**. After that, the AI may propose the next status, including **ANALYSIS DONE**.
3. **RELEASE** is set by a human only. OPEN → SPEC REVIEW is the Product Owner's.
4. Typical moments:
   - Dev subtask: DEV IN PROGRESS when coding starts; INFORMATION NEEDED while waiting for another service; DEV CHECK once post-validation passes.
   - Analysis: ANALYSIS CHECK once the analysis is written.
   - US/TS: IN PROGRESS once the analysis is done; CHECK once all developments are done.

## Work types

| | Work type | AI does | Human does | Skill (planned) |
|---|---|---|---|---|
| A | **Analysis** (US, TS, Bug, subtask) | Reads the card and the code, compares existing vs expected, proposes options, estimates (D3) | Chooses the option, approves | `kuba-analysis` |
| B | **Full-AI dev** (simple bug, low-complexity subtask) | Codes, tests, runs post-validation | DevCheck | `kuba-dev` |
| C | **AI-assisted dev** | Proposes, explains, codes small batches on request | Codes and decides | `kuba-dev` (step-by-step) |
| D | **AI-assisted DevCheck** | Post-validation on someone else's change | Decides, approves | `kuba-dev-check` |
| E | **Bug investigation** | Reproduces, finds the root cause, writes a repro script | Validates the cause | `kuba-investigation` |
| F | **API test scenarios** | PowerShell scenario with OAuth and Markdown + JSON report | Reviews | `kuba-api-scenario` |

Analysis wording differs by card type (a US analysis lists services and subtasks; a Bug analysis starts from the root cause), but the steps are the same.

## Resolution flow

```mermaid
flowchart TD
    K[Jira key] --> R[Read card, links, subtasks]
    R --> T{Card type}
    T -->|US / TS / Bug| P{"≥3 subtasks, ≥2 repos<br/>or >2 person-days?"}
    P -->|yes| CH["Propose chantier mode<br/>parent note + subtask table"]
    P -->|no| N[Normal mode]
    CH --> S[One normal session per subtask]
    S --> T
    T -->|Bug in EVALUATION| E[E: investigation]
    E --> A
    T -->|Analysis| A[A: analysis]
    A --> AC{Human chooses option}
    AC --> D
    T -->|Dev subtask| D["B/C: dev in a worktree<br/>batches ≤6 files, ≤1000 lines"]
    D --> V[Post-validation]
    V --> H[Hand-off: note, Jira comment draft, status proposal]
    N --> T
```

### A. Analysis

Read the card and the code, compare existing vs expected, propose the simple option and, when relevant, an architectural one, estimate (D3), list the subtasks for a parent card, then **stop**: the human chooses. Details: [analysis](analysis.md) and [estimates](estimates.md).

### B/C. Development

Check the scope is settled. Create a branch and worktree from a fresh `origin/main` (Git), or check pending changes (SVN). Run a baseline build and tests, then implement in batches of at most 6 files and 1,000 diff lines (D6), in NRAD, I, NRFI order; stop after each batch in step-by-step mode. Then run [post-validation](#post-validation) and hand off: note, Jira comment draft, DEV CHECK proposal. Commits only if opted in (D16), never pushed. Details: [development](development.md).

### E. Bug investigation

1. Reproduce (script or manual steps), collect logs, find the root cause, with evidence.
2. Propose the fix scope; create Analysis and Dev subtasks like a US when the fix is not trivial.

## Normal and chantier modes

Every task starts in normal mode. At 3 or more subtasks, 2 or more repos or components, or more than about 2 person-days, the AI **proposes** chantier mode (D5). These thresholds never block a long task.

Chantier split by card type:

| Parent | Split |
|---|---|
| US, TS | One Analysis per VTE service; after the analysis is approved, Dev subtasks per NRAD/I/NRFI/V batch; one DevCheck per Dev subtask |
| Bug | Investigation first (in EVALUATION), then Analysis and Dev subtasks as for a US |

The chantier session only scopes: it writes the parent note (overview, decisions, subtask table, dependencies, estimates, status). Each subtask is then a **normal session with its own note** linked to the parent.

### One worktree per subtask

- Each subtask runs in its own **git worktree and branch** from `origin/main`. This is the "fork"; no GitHub fork.
- Subtasks run **one after another** by default. Run them in parallel only when they share no files and do not depend on each other.
- SVN repositories have no worktrees: use a separate checkout, or run subtasks one after another.
- The Copilot cloud agent (`/delegate`) is not used: it only works on GitHub repositories and pushes, which D16 forbids.

## Autonomy

| | Step-by-step | Autonomous |
|---|---|---|
| Read, build, test, write notes | Asks before each step | Without asking |
| Edit code in its own worktree | Asks before each batch | Without asking |
| Jira writes and status changes, commits (D16), anything outside the repository, deletions | **Always asks** | **Always asks** |
| Choice of option after an analysis; end of task | **Stop** | **Stop** |

The session starts in the mode saved in the user's preferences; the AI announces it and the user can switch at any time (D19).

## Post-validation

Runs at the end of every B and C task; it is the whole of a D task. The AI reviews and proposes a verdict; a human approves the check (D21). Details, commands, severities and report: [post-validation](post-validation.md).

1. **Scope**: each Jira acceptance criterion or analysis item is marked met, missing or extra.
2. **Correctness**: error paths, edge cases, callers, contracts, data, concurrency, security.
3. **Duplicates and refactoring**: duplicated code, chances to share code.
4. **Readability**: naming, dead code, overly clever code, comments that explain *why*.
5. **Standards**: the software's coding style (`guidelines/software/<name>/`) and SonarQube rules (code smells).
6. **Tests**: build, run them, report the results; manual tests left.

Then the report in the ticket note, a Jira comment draft and, after the human's approval, a status proposal.

## Connections

| System | How | Rights |
|---|---|---|
| Jira, Confluence | Atlassian MCP server `atlassian`, OAuth per user (D22) | Read-only |
| GitHub | Copilot CLI built-in GitHub MCP server, signed-in account | Read; no push |
| SVN | Command line | Read; never commit (D16 applies to git worktrees only) |
