# Tools

Repository-level scripts (not tied to one skill). Each script resolves paths from its own location, so it runs from any folder.

| Script | Purpose | Phase |
|---|---|---|
| `Install.ps1` | Registers `skills/` (`copilot skill add`) and `instructions/` (`COPILOT_CUSTOM_INSTRUCTIONS_DIRS`); `-WhatIf`, `-Uninstall`. PowerShell 7+. See the root README | 1 (done) |
| `Test-Skills.ps1` | Validates every `skills/*/SKILL.md`: frontmatter present, `name` = folder name, naming convention, description length, relative links resolve, no secret files | 6 |
