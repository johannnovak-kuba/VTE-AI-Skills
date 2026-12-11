---
name: kuba-code-edit
description: Encoding-safe edit, creation and check of C++, C# and project files (.cpp .h .hpp .inl .cs .csproj .vcxproj .props .sln) with Edit-CodeFile.ps1 and check_file_encoding.ps1, keeping Windows-1252 or UTF-8 BOM and line endings. Use for every change to such a file in a KUBA repository (ServeurVente / WSSales, TPVC, HAL...), instead of the edit or create tools, or when a file shows broken accents or U+FFFD.
---

# Code edit

## When to use

- Any change to a `.cpp` `.h` `.hpp` `.inl` `.inc` `.cs` `.csproj` `.vcxproj` `.props` or `.sln` file, including one-line, comment and temporary diagnostic changes. Never use the `edit` or `create` tools on these files.
- A diff or a file shows broken accents, `U+FFFD` or a lost BOM.

## Steps

1. Read [the file encoding guideline](../../guidelines/common/file-encoding.md) and, if it exists, `guidelines/software/<name>/encoding.md`.
2. Before the first edit of a file, check it:
   ```powershell
   & "<this skill folder>\scripts\check_file_encoding.ps1" -Path "<file>"
   ```
   If the convention is neither Windows-1252 nor UTF-8 with BOM, and the software guideline lists no exception for the file, warn the user before going on.
3. Edit with exactly this form, one call per change, code in single-quoted here-strings (closing `'@` at the start of its line):
   ```powershell
   & "<this skill folder>\scripts\Edit-CodeFile.ps1" -Path "<file>" -OldString @'
   <exact current text, unique in the file>
   '@ -NewString @'
   <new text>
   '@
   ```
   New file: `& "<this skill folder>\scripts\Edit-CodeFile.ps1" -Path "<file>" -Create -NewString @'` … `'@`.
4. Read the output. Success: `Wrote <file> (encoding=… eol=…, edit zone verified byte-safe outside match)`, `U+FFFD: 0`, and under SVN the convention, line endings and BOM unchanged. On `0 matches`, `matched 2 times` or a safety abort, nothing was written: add context to `-OldString` and run it again.
5. After the edits, check the diff (`svn diff <file>` or `git -C <repo> diff -- <file>`): only the intended lines change. If clang-format reformatted other code, redo the edit with `-NoClangFormat`.

## Rules

- Never fall back to the `edit` or `create` tools, or to a byte-level script, even after a failure.
- Never convert or normalize a file you were not asked to convert.
- Restoring a corrupted file discards all its pending changes: propose it, run it only after a yes (guideline, *Repairing a file*).

## Pitfalls

- Double-quoted strings expand `$` and backticks: C# interpolation and C++ code get mangled. Use `@'` … `'@`.
- `-NewString ''` fails: to delete a block, include a neighbouring line in both strings.
- A new `.cs` in a classic `.csproj` builds only with its `<Compile Include="...">` entry; edit the `.csproj` with this skill too.
- Under Git the script skips the base comparison: rely on `git diff --stat`; a whole-file diff means the encoding or line endings changed.
