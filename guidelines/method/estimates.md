# Estimates

How the AI estimates effort (D3 in [decisions](../../docs/decisions.md)). An estimate is a **proposal, never a commitment**. Source: Eloi's `DECOUPAGE-JIRA.md` (§ 3, § 5).

## Which format

| Task | Format |
|---|---|
| Simple or medium: one service, few files, up to about 2 person-days | Short range |
| Large: parent card, chantier, several services, many dependencies | Detailed table |
| No work needed | Say so; no estimate |

## Short range

```markdown
**Estimate**: 3–5 h (0.4–0.6 person-day), confidence medium.
Assumptions: <…> · Exclusions: <…> · Main factors: <…>
```

## Detailed table

One row per item of the subtask list (NRAD/I/NRFI/V, D6), placed right after the list:

```markdown
| Code | Item | Human (h) | Human (person-days) | Full-Copilot active (h) | Note |
|---|---|---:|---:|---:|---|
| NRAD.1 | <title> | 1.5 | 0.19 | 0.5 | |
| V.1 | <title> | 1 | 0.13 | 0 | human check |
| **Total** | | **2.5** | **0.31** | **0.5** | |
```

For a parent card, add one total per subtask and a grand total, and check that the rows add up.

## Rules

- Base: 8 h per person-day. Round to a quarter or half hour; person-days to two decimals.
- Three measures, **never added together**: human effort; full-Copilot active time (hours, plus calendar days); Copilot credits per session (given separately, not in the table).
- Count writing and adapting tests (NRAD, NRFI) and API scenario scripts (NRFI); count running them by Copilot in full-Copilot time.
- Do not count builds, running unit tests before a commit, code review or waiting for approval.
- Work done by a human (manual tests, review, V checks) is `0` in full-Copilot, with "human check", and listed in the exclusions.
- An item already done elsewhere is not estimated again.
- State assumptions and exclusions. If the estimate is high, explain why (layers crossed, no test bench, compatibility, edge cases).
- Estimates never appear in card titles or checklist item texts.
