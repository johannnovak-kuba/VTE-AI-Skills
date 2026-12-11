---
name: kuba-obsidian-note
description: Create, find, update or resume the AI ticket note of a KUBA task (KUBA-xxxxx-IA - title.md in the user's Notes folder, e.g. an Obsidian vault) - Overview with Now line and milestones, Journal entries newest first, written during the task with the Write-Note.ps1 script (UTF-8 without BOM, LF, timestamps from the clock). Use whenever another skill says to open or update the ticket note, or when the user asks to write, update, summarise or resume a ticket note.
---

# Ticket note

## When to use

- Another skill says "open the ticket note" or "write it in the note": card read, analysis, batch, post-validation, DevCheck, hand-off.
- The user asks to create, update, summarise or resume a note, or to pick up a ticket worked on earlier.

## Steps

1. Read [the notes guideline](../../guidelines/common/notes.md).
2. Find the note. *Notes folder* comes from the preferences; if it is not set, use `%USERPROFILE%\.vte-ai-skills\notes` and say so.
   ```powershell
   Get-ChildItem -LiteralPath "<Notes folder>" -Filter "KUBA-xxxxx-IA*.md"
   ```
   - If there is one note, read its Overview and latest Journal entry. Then add a *Resume* entry with the objective, the branch or worktree and its `HEAD`.
   - If there is none, create it in step 3 with the path `<Notes folder>\KUBA-xxxxx-IA - <card summary>.md`. Remove the characters `\ / : * ? " < > |` from the summary.
   - If there are several, ask the user which one.
3. After each step or finding, write in one call:
   ```powershell
   & "<this skill folder>\scripts\Write-Note.ps1" -Path "<note path>" `
       -Key KUBA-xxxxx -Type <card type> `
       -Now "<where the task stands; what comes next>" `
       -Step "<milestone>" -Outcome "<result>" `
       -EntryTitle "<step>: <summary>" -EntryBody @'
   #### <subsection>
   - <fact, with file:line>
   '@
   ```
   - `-Key` and `-Type` are used only when the note is created. Add `-Parent "<parent note name>"` for a chantier subtask.
   - `-Step` and `-Outcome` are only for milestones. Leave out `-Now` if nothing changed.
   - The entry body follows the guideline's table for that step (analysis output, batch report, DevCheck report, hand-off). Drop the report's title, and turn its `###` headings into `####`.
4. Check that the script printed `CRLF=0 BOM=False`. After any `edit` tool change to the note, run the script with `-Path "<note path>" -NormalizeOnly`.

## Rules

- Write only AI notes (`-IA` in the name) and their `asset\KUBA-xxxxx\` folder. Never edit a note the user wrote.
- Write during the task, never only at the end. Never delete or rewrite earlier entries: add a correcting entry instead.
- Write in the user's chat language, but keep the headings `## Overview`, `**Now**:` and `## Journal` exactly as they are.
- No secrets, tokens, personal data or production data.

## Pitfalls

- Typing the date or time yourself gives wrong or missing timestamps (an old note had `## 16:29` with no date). Let the script stamp the entry.
- A double-quoted body expands `$var` and backticks. Use a single-quoted here-string, `@'` … `'@`, with `'@` at the start of its line.
- Large JSON or logs pasted into the note make it unreadable. Save the file under `<Notes folder>\asset\KUBA-xxxxx\<run>\` and link it.
- If an older note has no `## Journal` heading, the script refuses to write. Add the header line, `## Overview` (with `**Now**:` and the table) and `## Journal` above the old sections, then call the script again.
