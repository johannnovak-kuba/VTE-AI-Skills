# Tools

Repository maintenance scripts (not tied to one skill). The installer, `Install.ps1`, sits at the repository root so it is the first thing you see after cloning.

| Script | Purpose | Phase |
|---|---|---|
| `Test-Skills.ps1` | Validates every `skills/*/SKILL.md`: frontmatter present, `name` = folder name, naming convention, description length, relative links resolve, no secret files | 6 |
