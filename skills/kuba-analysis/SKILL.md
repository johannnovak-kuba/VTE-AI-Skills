---
name: kuba-analysis
description: Analyse a KUBA Jira card or request before development without changing code - existing vs expected, impacts, simple vs architectural options with a recommendation, tests, questions, effort estimate - then stop for the human to choose. Use for Analysis cards, the analysis step of a US, TS, Bug or Dev subtask, or when the user asks to analyse, scope, assess impact, compare solutions or estimate a change.
---

# Analysis

## When to use

- An **Analysis** card, or a US, TS, Bug or Dev subtask that has not been analysed yet.
- The user asks to analyse, assess the impact of, compare solutions for, or estimate a change.
- The user asks **only for an estimate**: do steps 1 to 3, read only what the estimate needs, give it with the guideline format and its assumptions, then stop. Offer the full analysis if the scope is unclear.

## Steps

1. Read [the analysis guideline](../../guidelines/method/analysis.md) and [the estimates guideline](../../guidelines/method/estimates.md).
2. Read the card and its context with the `kuba-jira` skill (Atlassian `cloudId`: `transport-solutions`). Propose ANALYSIS IN PROGRESS for an Analysis card in ANALYSIS TO DO.
3. Create or open the ticket note with the `kuba-obsidian-note` skill; write each finding as you go.
4. Follow the guideline steps for the card type: need, existing code, existing vs expected, impacts, options, tests, questions, estimate, split for a parent card.
5. If the D5 thresholds are reached (≥ 3 subtasks, ≥ 2 repos or components, > ~2 person-days), say so and propose chantier mode.
6. Present the analysis using the output template, then the Jira drafts and status proposal ([workflows](../../guidelines/method/workflows.md#jira-statuses)).
7. **Stop**, in both autonomy modes: the human chooses the option and answers the questions.

## Rules

- No code change, no commit, no Jira write.
- Facts carry a `file:line` or a source; anything else is a hypothesis or a recommendation.
- Always include the simple option that fits the current code.

## Pitfalls

- Tracing only the happy path: check error paths, other callers and persisted data before declaring an impact "none".
- Old ticket notes and memories are leads, not proof: re-check them against the current code and branch.
- Estimating before the options are clear: estimate the recommended option, and the others only if their costs differ a lot.
