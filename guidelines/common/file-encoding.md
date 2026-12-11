# File encoding

How to read, edit and create C++, C# and project files without corrupting their encoding, BOM or line endings. Skill: `kuba-code-edit`, which holds the two scripts. Sources: JNO's `File Encoding.md`, `Edit-CodeFile.ps1` and `check_file_encoding.ps1`. Software-specific exceptions live in `guidelines/software/<name>/` (for example [WSSales](../software/wssales/encoding.md)).

**Applies to:** `.cpp` `.h` `.hpp` `.inl` `.inc` `.cs` `.csproj` `.vcxproj` `.props` `.sln`, in every repository (Git or SVN).

## Rules

1. **Never** edit or create these files with the CLI `edit` or `create` tools, or with a hand-made byte-splice script. **Always** use `Edit-CodeFile.ps1`, even for a one-line change, a comment or temporary diagnostic code.
2. Only two encodings are accepted: **UTF-8 with BOM** and **Windows-1252**, unless the software's guideline lists an exception. Warn the user about any other encoding before going on.
3. Keep the file's encoding, BOM and line endings. Never "normalize" a file you were not asked to convert.
4. If a file was ever written another way, run `check_file_encoding.ps1` on it at once. If it is corrupted, see [Repairing a file](#repairing-a-file).

## Why

The CLI `edit` tool rewrites the **whole file** as UTF-8. In a Windows-1252 file, every untouched `é` (byte `0xE9`) becomes `U+FFFD`, and a UTF-8 BOM is dropped. Nothing fails: the damage survives builds and only shows in diffs. It happened three times in WSSales (2026-09-03/04) before the script existed.

## Edit-CodeFile.ps1

| Behaviour | Detail |
|---|---|
| Encoding detection | Strict UTF-8 decode, otherwise Windows-1252; keeps the BOM |
| Line endings | Detected and kept; `-OldString` and `-NewString` are converted to them |
| Safety | `-OldString` must match exactly once; nothing is written if any byte outside the edit zone would change |
| After writing | Runs `check_file_encoding.ps1`, with a comparison to the SVN base when the file is under SVN |
| New file (`-Create`) | Encoding, BOM and line endings chosen from the extension (table below) |
| clang-format | `.cpp` `.h` `.hpp` `.inl` `.inc`: formats the edited lines only, with the nearest `.clang-format` up the folders, else the file named by the optional environment variable `VTE_CLANG_FORMAT_STYLE`; skipped when none is found or when the edit touches the leading `#include` block. `-NoClangFormat` turns it off |

Practical notes:

- 0 or 2+ matches, or a safety abort: add context to `-OldString`. Never fall back to the `edit` tool.
- Pass code as **single-quoted here-strings** (`@'` … `'@`, closing `'@` at the start of its line): in double quotes, PowerShell expands `$` and backticks found in C# and C++ code.
- `-NewString ''` fails (PowerShell binding). To delete a block, include a neighbouring line in both strings.
- Chain several edits with `$ErrorActionPreference = 'Stop'`; each needs its own unique `-OldString`.
- The warning "Could not find clean re-alignment after edit" is harmless when the same file is edited several times; confirm with the diff.
- clang-format can reformat untouched code on the edited lines. Check the diff; use `-NoClangFormat` where that noise matters.
- A new `.cs` file in a classic (non-SDK) `.csproj` needs a `<Compile Include="...">` entry.

## Conventions per file type

| Extension | Encoding | BOM | Line endings |
|---|---|---|---|
| `.cpp` `.h` `.hpp` `.inl` | Windows-1252 | no | CRLF |
| `.cs` `.csproj` `.vcxproj` `.props` `.sln` | UTF-8 | **yes** | CRLF |
| `.xml` `.config` | UTF-8 | keep | CRLF |
| `.json` | UTF-8 | no | keep |
| `.md` | UTF-8 | no | LF |

These are the defaults for new files. For an existing file, what the file has wins: check it first. `.csproj` files often have no final newline: don't add one.

## Checking a file

```powershell
& "<kuba-code-edit skill folder>\scripts\check_file_encoding.ps1" -Path "<file>"
```

It reports the BOM, the line endings, the accents found (Windows-1252 single bytes or UTF-8 sequences), the convention, the `U+FFFD` count and, under SVN, the comparison with the base. Healthy: convention, line endings and BOM unchanged, `U+FFFD = 0`. Under Git, the base comparison is skipped: use `git -C <repo> diff --stat -- <file>`; a whole-file diff means the encoding or line endings changed.

Quick manual check: count the bytes `0xE9` (Windows-1252 `é`) and `0xC3` (UTF-8 lead byte). Many `0xE9` and no `0xC3` means Windows-1252; the opposite means UTF-8.

## Repairing a file

1. Preferred: restore the file and replay the edits with `Edit-CodeFile.ps1`. Restoring discards **every** pending change in the file: propose `svn revert <file>` or `git -C <repo> restore -- <file>` to the user, and run it only after a yes. In your own worktree, follow the autonomy mode.
2. If restoring is impossible: read the file as UTF-8, replace each `U+FFFD` with the right accented character (from the context or the base), write it back with `[Text.Encoding]::GetEncoding(1252)` (no BOM), then check it again.
