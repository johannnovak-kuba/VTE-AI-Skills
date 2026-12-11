# Guidelines (reference text)

The single source of truth, readable by humans and by the AI. Skills and instructions point here; they do not duplicate this text.

- One concern per file, short and actionable, with concrete paths and commands.
- No ticket narrative: ticket-specific findings belong in the ticket notes, not here.
- Scripts do not live here: they belong to the skill that runs them (`skills/<name>/scripts/`).

## Layout and migration map

| Folder | Content | Migrated from |
|---|---|---|
| `common/` | [Jira](common/jira.md) (access, reading a card, card templates, drafts); source control, file encoding, Obsidian notes, Git branches, API documentation (Stoplight), secrets, abbreviations | Johann: `Session Start.md`, `File Encoding.md`, `Obsidian Notes.md`, `Git Branches.md`, `API Documentation.md`, `Abbreviations.md`; Eloi: `DECOUPAGE-JIRA`, secret rules; Nico: `10 - Cadrage et JIRA` |
| `method/` | [workflows](method/workflows.md) (Jira types and statuses, work types, resolution flow, autonomy, post-validation), [analysis](method/analysis.md), [estimates](method/estimates.md), [development](method/development.md), [post-validation](method/post-validation.md); session modes, chantier (scoping, parent note), manual and API test scenarios, end of task | Eloi: `METHODE`, `CADRAGE`, `DECOUPAGE-JIRA` (estimates), `REGLES-GENERALES`, `MODELES`; Nico: `10` and `20` analysis prompts, `30` development prompts, `60` code review prompt |
| `tasks/` | Task families: investigation, development, API and data, frontend, review and delivery, architecture | Nico: folders `20` to `90` |
| `software/wssales/` | Build, coding style, tests, harness, dump analysis, error codes, KubaCache, TestAuto | Johann: `WSSales\*.md` |
| `software/sbi/` | Database overview, card and profile schema | Johann: `SBI\*.md` |
| `software/tpvblack/` | Finding a dialog and its class, skin XML | Johann: `TPVC\*.md` |
| `software/hal/` | HAL / KubaPay device contract | To write |
| `software/wscustomer/` | Customer web service | To write |

Each `software/<name>/` folder starts with a `README.md` holding the repository sheet (paths, build, tests, protected files, expected local files), as in Eloi's `DEPOTS.md`.
