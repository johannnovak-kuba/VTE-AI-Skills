# Development

Work types B (full-AI dev) and C (AI-assisted dev) in [workflows](workflows.md#work-types): implement a Dev subtask or a simple bug fix in small verified batches, run post-validation, then hand over to a human. Sources: ELE's `REGLES-GENERALES.md` (cycle, batches, tests, porting); NDZ's *Implémenter une fonctionnalité*, *Corriger un bug*, *Refactorer sans changer le comportement*, *Renforcer les tests* prompts; JNO's `Git Branches.md` and `Session Start.md`. Decisions D6, D16, D21, D27 in [decisions](../../docs/decisions.md).

## Before coding

The scope must be known. One of:

- an Analysis with the **option chosen by a human**;
- a Dev subtask whose description has the NRAD/I/NRFI/V list ([Jira guideline](../common/jira.md#dev-subtask-description));
- a simple bug whose root cause is **proven** (otherwise do work type E first).

If none applies, run a light analysis ([analysis](analysis.md), Dev subtask focus) and stop for approval.

| | B: full-AI dev | C: AI-assisted dev |
|---|---|---|
| Who codes | The AI, in its own worktree | The human; the AI codes only the batches the human asks for |
| Autonomy | The session's mode (step-by-step or autonomous) | Always step-by-step |
| Where | Git worktree (below) | The human's working copy, or the AI's worktree if the human prefers |
| Post-validation | Always | Always, on the whole change (human's and AI's) |

## Workspace

### Git

1. Get the key from the card and the trigram from the preferences; never guess either. Branch name: `feat/KUBA-xxxxx_TRI_Short-Desc`.
2. Propose the branch name and the worktree path, and wait for confirmation (both modes). Default path: next to the repository, `<repo>.wt\KUBA-xxxxx` (for example `Kuba.HAL.wt\KUBA-36929`). Never inside the repository or the user's working copy.
3. Create it from a freshly fetched trunk:

   ```powershell
   git -C <repo> fetch origin
   git -C <repo> worktree add --no-track -b <branch> <path> origin/main
   git -C <path> --no-pager branch -vv --list <branch>   # no [origin/main] upstream
   ```

4. Check `git -C <repo> status --short` and report unrelated pending changes in the user's working copy; never touch them.

Work type C in the human's own working copy: the human creates the branch with the commands the AI gives (`git switch --no-track -c <branch> origin/main`); the AI never switches there. Skill `kuba-git-branch`.

### SVN

No worktree. Check `svn status` first and report unrelated pending changes.
- If there are none, the change stays as pending changes in the user's working copy.
- If there are some, ask: work alongside them, or in a separate checkout?

Never run a command that writes to the repository URL.

## Batches

1. **Baseline**: build and run the tests on the untouched base. Record the failures that already exist, so they are never confused with yours.
2. Propose DEV IN PROGRESS ([workflows](workflows.md#jira-statuses)).
3. Follow the checklist order: NRAD, then each I.x followed by its NRFI.x, then V. A batch is at most **6 files and 1,000 diff lines, tests included** (D6); split larger items.
4. For each batch:
   1. Edit:
      - preserve the encoding, the BOM and the line endings;
      - C++, C# and project files only with `kuba-code-edit` ([file encoding](../common/file-encoding.md));
      - follow `guidelines/software/<name>/` (coding style, protected files, edit tools);
      - do not refactor anything outside the batch.
   2. Build the **whole solution**.
   3. Run the affected tests. Run new or changed tests **twice**; report any test whose result changes between runs.
   4. Write the batch in the ticket note and show the [batch report](#batch-report).
   5. Commit only if *Worktree commits* is `yes` (D16): one commit per checklist item, `[KUBA-xxxxx] I.1 : <message>`, in the worktree; never push.
5. **Step-by-step** mode: stop after each batch. **Autonomous** mode: continue. In both modes, stop when:
   - a decision is needed or the scope changes;
   - a build or a test fails and you cannot fix it within the batch;
   - an action is one that always needs approval ([workflows](workflows.md#autonomy)).
6. After the last batch: build the solution and run the whole test suite. Compare the result with the baseline.

Keep build and test output short: only errors and totals. Use filtered output or a sub-agent for long runs.

### By kind of change

| Change | Rule |
|---|---|
| Feature | Look for similar features and reuse their mechanisms. Check the impact on contracts (Stoplight), data and UI. Check every acceptance criterion |
| Bug fix | Fix the proven cause, not the symptom. Add a regression test that fails before the fix and passes after. Check the neighbouring cases exposed to the same cause |
| Refactoring | List the invariants. Add characterisation tests first (NRAD). Behaviour must not change, even implicitly |
| Tests only | Start from contracts and business scenarios. Cover edge cases, errors and plausible regressions first. Choose the level: unit, integration or user path |

## Tests

- Every added or changed behaviour has an automated test. When the repository has an API test project, the test goes there.
- Each test states **what** it checks and **how**: an explicit name, plus a short description when the name is not enough.
- Tests are deterministic and independent. Never delete or weaken a test, an assertion or a check to get a green result.
- **V (manual validation)** covers only what automated tests cannot: real hardware, the real executable and configuration, a real client, logs. List each manual test with:
  - an ID `TM-x` and a level: **Mandatory** if behaviour changes on a hardware or client path, otherwise **Recommended** or **Optional**;
  - what is tested and how to check it;
  - prerequisites, steps and the expected result (HTTP code, JSON, event, log);
  - for each API call, everything needed to run it: method, `{{baseUrl}}/…` URL, headers, the **full** JSON body with realistic values, values to adapt marked `<to adapt: why, example>`, and a ready-to-copy `curl.exe` or `Invoke-RestMethod` command.
- The AI does not run manual tests or scripted scenarios against a shared environment without the user's approval of the exact run. Scripted API scenarios: work type F (`kuba-api-scenario`, planned).

## Post-validation and hand-off

1. Run [post-validation](post-validation.md) on the whole change; fix your own findings within the scope, then check again.
2. Update the ticket note: what was done, the files, the tests and their results, the manual tests left, open points.
3. Hand over:
   - **Git, default**: the change stays uncommitted in the worktree, on its branch. The user reviews it (`git -C <path> diff`), commits and pushes from the worktree, then removes it with `git worktree remove <path>`.
   - **Git, worktree commits**: the commits stay in the worktree; the user reviews them (`git -C <path> log -p origin/main..`) and pushes.
   - **Into the user's working copy**: only on request, as a patch (below).
   - **SVN**: pending changes; the user reviews them with `svn diff` and commits.
4. Draft the Jira comment (changes, tests, manual tests left) with `kuba-jira`. Propose DEV CHECK only when post-validation passes; leaving DEV CHECK needs a human-approved check (D21).
5. End of task (skill `kuba-end-of-task`): pending changes, suggested commit message (`[KUBA-xxxxx] <code> : <message>`, one per checklist item, `<code>` being the item: `NRAD`, `I.1`, `NRFI.1`…), suggested memory and guideline updates, reusable scripts to keep or not. Then **stop**.

### Applying a patch to the user's working copy

Only when the user asks for it and approves each step. Steps for each batch:

```powershell
git -C <path> diff --binary -M origin/main > <ticket-notes>\KUBA-xxxxx-<n>.patch   # from the worktree
git -C <working-copy> apply --summary <patch>   # announce renames and deletions
git -C <working-copy> apply --check <patch>
git -C <working-copy> apply <patch>
git -C <working-copy> add -A -- "<old path>" "<new path>"   # only for each rename or deletion, so history follows
git -C <working-copy> status --short            # must match the patch
```

A patch keeps the BOM and the line endings. Never commit, switch, stash or reset in the user's working copy.

## Batch report

Shown in the chat (user's language) and summarised in the ticket note:

```markdown
### Batch <n>: <checklist items, e.g. I.1 + NRFI.1>

- Summary: <what and why, two lines>
- Files: <path> (+a −d), …
- Behaviour changes: <list, or "none">
- Build: <OK / errors> · Tests: <passed>/<total>, <failures, new vs baseline>
- Review: `git -C <path> diff` (or the commit SHA)
- Manual tests made useful: <TM-x, or "none">
- Next: <next batch, or post-validation>
```
