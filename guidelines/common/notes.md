# Ticket notes

The AI keeps **one note per ticket** in the user's *Notes folder* and writes it **during** the task, so that a human, or the next session, can follow the work and pick it up. Format: an **Overview** (where the task stands, then milestones, oldest first) and a **Journal** (one entry per step, newest first) (D4). Sources: JNO's `Obsidian Notes.md` and writer script; ELE's `JOURNAL.md` and `REPRISE.md` models. Decisions D4, D20, D29 in [decisions](../../docs/decisions.md).

## Where

*Notes folder* comes from the preferences. If it is not set, use `%USERPROFILE%\.vte-ai-skills\notes\` and say so (D20). Obsidian users point it at the AI folder of their vault (for example `<vault>\IA`).

| What | Path |
|---|---|
| AI note for a ticket | `<Notes folder>\KUBA-xxxxx-IA - <card summary>.md` |
| AI note without a ticket | `<Notes folder>\<yyyy-MM-dd>-IA - <subject>.md` |
| Chantier parent note | an AI note for the parent card; each subtask note links it in its header |
| Ticket data: requests and responses, patches, scripts for this ticket only | `<Notes folder>\asset\KUBA-xxxxx\<run>\` (no `-IA`) |

- In the file name, remove the characters Windows refuses (`\ / : * ? " < > |`) and keep it under about 120 characters.
- Find the note: `Get-ChildItem -LiteralPath "<Notes folder>" -Filter "KUBA-xxxxx-IA*.md"`. If there is one, open it. If there is none, create it. If there are several, ask the user which one.

## Rules

1. Write only AI notes (`-IA` in the name) and their `asset\KUBA-xxxxx\` folder. **Never edit a note the user wrote**, even an empty one.
2. Write **during** the task:
   - create the note at the first step (usually reading the card);
   - add a Journal entry after each step or finding;
   - update **Now** and add an Overview row at each milestone.
   Never write it only at the end.
3. Write through the [writer script](#writer-script). It keeps UTF-8 without BOM and LF only, and takes the time from the clock. After an `edit` tool change, run it with `-NormalizeOnly`.
4. Write in the user's chat language. Keep the headings `## Overview`, `**Now**:` and `## Journal` exactly, and the entry heading format, so that the script and the next session find them.
5. Never delete or rewrite earlier entries. Correct one with a new entry.
6. Never write a secret, token, password, cookie, personal data or production data (see the rules).

## Format

Template: [`templates/notes/ticket-note.md`](../../templates/notes/ticket-note.md).

- **No H1**: the file name is the title. The first line is the header: Jira link, card type and, for a subtask, `Parent: [[<parent note>]]`.
- **`## Overview`**: reading it alone must tell the whole story.
  - `**Now**:` one line: where the task stands, what comes next, who has it.
  - A table `| Date | Step | Outcome |`, oldest first, with one row per milestone. Milestones: card read, analysis, option chosen, each batch, post-validation, hand-off, DevCheck verdict, status change, blocker.
- **`## Journal`**: newest first, one entry per step.
  - Entry heading: `### yyyy-MM-dd HH:mm — <step>: <summary>`.
  - Body: use `####` subsections, tables for items with the same shape (file → change), bullets for facts, numbered lists for steps, and ✅ ⚠️ ❌ for status. Write at most one connecting sentence of prose.
- One line per paragraph or bullet; never hard-wrap.
- Code fences carry a language tag (`powershell`, `cpp`, `cs`, `json`, `diff`).

What each entry contains:

| Step | Entry |
|---|---|
| Start or resume | Objective; branch or worktree and its `HEAD`; what the previous entry left open |
| Card read | Type, status, what is asked, what is missing ([Jira](jira.md)) |
| Analysis | The [analysis output](../method/analysis.md#output), or its summary with the options and the recommendation |
| Development batch | The [batch report](../method/development.md#batch-report) |
| Post-validation or DevCheck | The [report](../method/post-validation.md#report) |
| Hand-off | Pending changes, the suggested commit message, the manual tests left, the open points, the end `HEAD` |

When you copy a report template into an entry, the entry heading replaces the template's title, and its `###` headings become `####`.

| Belongs | Does not belong |
|---|---|
| The user's request (paraphrased), decisions and who made them, root cause and fix, `file:line` evidence, results, links to runs, open questions | JSON over 20 lines (link the file in `asset\` instead), copied source files (use a diff), temporary logs, secrets |

Link test data with `[[asset/KUBA-xxxxx/<run>/01-<step>-response.json]]`. If a passage is essential, quote 5 to 20 lines and link the full file.

## Resuming a ticket

1. Read the Overview and the latest Journal entry first. Read the rest only if you need it.
2. Old entries are leads, not proof: check them against the current code and branch.
3. Add a *Resume* entry: objective, branch or worktree, `HEAD`.

Notes written before this format (dated H2 sections, newest first): add the header line, `## Overview` and `## Journal` above the existing sections. Don't rewrite the old sections.

## Writer script

`skills/kuba-obsidian-note/scripts/Write-Note.ps1`. One call can create the note, replace **Now**, add an Overview row and add a Journal entry. Pass the entry body as a single-quoted here-string, so that `$` and backticks stay literal:

```powershell
& "<repository>\skills\kuba-obsidian-note\scripts\Write-Note.ps1" -Path "<Notes folder>\KUBA-12345-IA - Short title.md" `
    -Key KUBA-12345 -Type Bug `
    -Now "Analysis done; waiting for the option choice" `
    -Step "Analysis" -Outcome "Option B recommended (simple)" `
    -EntryTitle "Analysis: existing vs expected, 2 options" -EntryBody @'
#### Existing vs expected
| Item | Existing | Expected |
|---|---|---|
| ... | ... | ... |
'@
```

- `-Key`, `-Type` and `-Parent` are used only when the note is created. A new note without `-Key` gets the header "No Jira ticket".
- `-NormalizeOnly`: re-save after an `edit` tool change.
- The script reports `LF=… CRLF=0 BOM=False`. Check it.
