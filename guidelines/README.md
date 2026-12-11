# Guidelines (reference text)

The single source of truth, readable by humans and by the AI. Skills and instructions point here; they do not duplicate this text.

- One concern per file, short and actionable, with concrete paths and commands.
- No ticket narrative: ticket-specific findings belong in the ticket notes, not here.
- Scripts do not live here: they belong to the skill that runs them (`skills/<name>/scripts/`).

## Layout and migration map

| Folder | Content | Migrated from |
|---|---|---|
| `common/` | [Jira](common/jira.md) (access, reading a card, card templates, drafts); [ticket notes](common/notes.md) (location, Overview and Journal, writer script); source control, file encoding, Git branches, API documentation (Stoplight), secrets, abbreviations | JNO: `Session Start.md`, `File Encoding.md`, `Obsidian Notes.md`, `Git Branches.md`, `API Documentation.md`, `Abbreviations.md`; ELE: `DECOUPAGE-JIRA`, secret rules; NDZ: `10 - Cadrage et JIRA` |
| `method/` | [workflows](method/workflows.md) (Jira types and statuses, work types, resolution flow, autonomy, post-validation), [analysis](method/analysis.md), [estimates](method/estimates.md), [development](method/development.md), [post-validation](method/post-validation.md); session modes, chantier (scoping, parent note), manual and API test scenarios, end of task | ELE: `METHODE`, `CADRAGE`, `DECOUPAGE-JIRA` (estimates), `REGLES-GENERALES`, `MODELES`; NDZ: `10` and `20` analysis prompts, `30` development prompts, `60` code review prompt |
| `tasks/` | Task families: investigation, development, API and data, frontend, review and delivery, architecture | NDZ: folders `20` to `90` |
| `software/wssales/` | Build, coding style, tests, harness, dump analysis, error codes, KubaCache, TestAuto | JNO: `WSSales\*.md` |
| `software/sbi/` | Database overview, card and profile schema | JNO: `SBI\*.md` |
| `software/tpvblack/` | Finding a dialog and its class, skin XML | JNO: `TPVC\*.md` |
| `software/hal/` | HAL / KubaPay device contract | To write |
| `software/wscustomer/` | Customer web service | To write |

Each `software/<name>/` folder starts with a `README.md` holding the repository sheet (paths, build, tests, protected files, expected local files), as in ELE's `DEPOTS.md`.
