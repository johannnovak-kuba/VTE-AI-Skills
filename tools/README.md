# Tools

Repository-level scripts (not tied to one skill). Each script resolves paths from its own location, so it runs from any folder.

| Script | Purpose | Phase |
|---|---|---|
| `Install.ps1` | Registers `skills/` (`copilot skill add`); writes the user preferences to `%USERPROFILE%\.vte-ai-skills\`; adds `instructions/` and the preferences folder to `COPILOT_CUSTOM_INSTRUCTIONS_DIRS`; adds the read-only Jira MCP server. `-WhatIf`, `-Uninstall`, `-RemovePreferences`, preference parameters. PowerShell 7+. See the [root README](../README.md#installation) | 1-2 (done) |
| `Test-Skills.ps1` | Validates every `skills/*/SKILL.md`: frontmatter present, `name` = folder name, naming convention, description length, relative links resolve, no secret files | 6 |
