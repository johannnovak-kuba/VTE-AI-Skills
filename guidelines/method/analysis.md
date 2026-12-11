# Analysis

Work type A in [workflows](workflows.md): understand a need, compare what exists with what is expected, propose options, estimate, then **stop** so a human chooses. Used for Analysis cards and for the analysis step of a US, TS, Bug or Dev subtask. Sources: Nico's *Analyser une demande*, *Comprendre un fonctionnement existant*, *Analyser l'impact*, *Comparer des solutions* prompts; Eloi's `CADRAGE.md`. Decisions D3, D5, D6 in [decisions](../../docs/decisions.md).

## Rules

- No code change. A throwaway prototype is allowed only with the user's approval, in a separate worktree, never committed, and removed afterwards.
- Every statement is labelled: requirement (from the card), fact (with `file:line`), hypothesis, recommendation (core instructions).
- Cite files and lines; no code copied into the analysis.
- All questions go in **one exchange** (D6).
- The analysis is written in the ticket note **as it progresses**, not only at the end.

## Focus by card type

| Card | Focus |
|---|---|
| **US, TS** | Which services are involved (VTE and others); one analysis per VTE service; the subtasks, their order (contracts, backend, frontend, data, documentation) and dependencies. A TS lists the US it serves. If the D5 thresholds are reached, propose chantier mode |
| **Analysis** | The card's own scope; the result is the card's deliverable |
| **Bug** | Start from the root cause (work type E): proven cause or hypotheses, with evidence. Then the fix scope and the regression test |
| **Dev subtask** | Light: confirm the scope, the files involved, the batches; write the NRAD/I/NRFI/V list if missing ([Jira guideline](../common/jira.md#dev-subtask-description)) |

## Steps

1. **Read the need**: the card, its parent, linked cards and comments ([Jira guideline](../common/jira.md#reading-a-card)). Separate what is **required** from what is **out of scope**.
2. **Read the existing code**: trace the main path (entry point, components, data exchanged, rules applied). Check the existing tests on that path. Note where the code and the documentation disagree.
3. **Existing vs expected**: one row per area that must change.
4. **Impacts**: callers and consumers, API contracts (Stoplight), persisted data and schemas, configuration, deployment, other services. Separate **confirmed** impacts from **points to check**.
5. **Options**: always the **simple option** that fits the current code; when relevant, an **architectural option** that lasts longer and handles more cases in a standard way. Compare them and recommend one, with the reasons. If an uncertainty could change the choice, propose a short experiment.
6. **Tests**: NRAD needed (existing behaviour not covered)? NRFI to add? Manual or API validation for V? A new test project?
7. **Questions**: one numbered list, each with context, options and recommendation. Always cover, when relevant: behaviour in edge cases, impact on the public API and its documentation, automated tests to add, API scenarios to prepare, the branch name (`feat/KUBA-xxxxx_TRI_Short-Desc`).
8. **Estimate**: see [estimates](estimates.md): short range for simple or medium tasks, detailed table for large ones.
9. **Parent card only**: the proposed split ([Jira guideline](../common/jira.md#splitting-a-parent-card)).
10. **Stop**. Hand over: the analysis, the Jira drafts (comment or Analysis card text, new subtasks) and a status proposal ([workflows](workflows.md#jira-statuses)). The human chooses the option and approves.

## Output

Written in the ticket note and shown in the chat (user's language); the Jira drafts are in the card's language.

```markdown
## Analysis KUBA-xxxxx: <title>

**Verdict**: ready to develop / not ready (missing: <decisions>)

### Need
- Required: <from the card>
- Out of scope: <…>

### Existing vs expected
| Area (file, class, endpoint) | Existing (`file:line`) | Expected | Gap |
|---|---|---|---|

### Impacts
| Component, contract, data, config | Impact | Confirmed / to check |
|---|---|---|

### Options
| | Simple | Architectural |
|---|---|---|
| Description | | |
| Fits the current code | | |
| Cases handled | | |
| Risks, compatibility | | |
| Maintenance | | |
| Effort | | |

**Recommendation**: <option>, because <reasons>.

### Tests
- NRAD: <…> · NRFI: <…> · V: <…>

### Questions
1. <question>: <context>; options <a / b>; recommended <a>

### Estimate
<short range or detailed table>
```

Drop sections that do not apply (say "none" rather than inventing content). Keep it short: tables and paths, no narrative.
