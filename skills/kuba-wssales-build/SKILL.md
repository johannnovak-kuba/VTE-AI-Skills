---
name: kuba-wssales-build
description: Build ServeurVente / WSSales (SaleServer.sln) for x86 with the right Visual Studio and run its unit tests with Build-SaleServer.ps1, reporting only errors, unexpected warnings and totals. Use for a baseline, after code changes, for unit tests (vstest), or when a build or run fails with MSB3030 (.bmf), MSB3027/MSB3021 (locked DLL), MissingMethodException, FileLoadException or Launcher.Ignition errors.
---

# WSSales build and unit tests

## When to use

- Baseline before a change, and the build after each batch ([development](../../guidelines/method/development.md#batches)).
- Running the unit tests of `SaleServer.sln`.
- A build error, or a runtime exception that suggests stale binaries (`MissingMethodException`, `FileLoadException`, `Launcher.Ignition(settings) != 0`).

## Steps

1. Read [the WSSales build guideline](../../guidelines/software/wssales/build.md) and [the repository sheet](../../guidelines/software/wssales/README.md).
2. Check the command without running it:
   ```powershell
   & "<this skill folder>\scripts\Build-SaleServer.ps1" -Path "<checkout>" -Test -DryRun
   ```
   If it lists IIS Express processes on the checkout, stop those you started (`Stop-Process -Id <PID>`); ask the user about the others.
3. Build and test. Give the command up to 10 minutes; a full build takes about 2 to 4 minutes and the tests less than a minute:
   ```powershell
   & "<this skill folder>\scripts\Build-SaleServer.ps1" -Path "<checkout>" -Test
   ```
   Other forms: `-Rebuild`; `-Configuration "Debug REST"`; `-Target Vix_Service_Sale_Core` (native core only); `-Test -NoBuild` (tests on the existing binaries); `-TestFilter "FullyQualifiedName~CancelOrder"`.
4. Read the summary. Exit code: 0 OK, 1 build failed, 2 refused or setup error, 3 tests failed or no test result. Follow the printed `Hint:` lines. Open the log only when the summary is not enough.
5. Report only the errors and the totals, compared with the baseline: new failures versus existing ones.
6. If the summary lists `Debug.Assert hit`, tell the user each assert message, even when all tests pass: a failed assert is a finding for the user to decide on.

## Rules

- Always the whole solution in x86. Never Any CPU, never copy DLLs by hand between `bin` folders.
- Stop processes by PID only, never by name.
- `svn revert` (for example of the `.bmf` files after `MSB3030`) only after the user's yes.
- The script writes only the build outputs to the checkout; its logs and test copies go to `%TEMP%\kuba-wssales-build\` (pruned after 7 days).

## Pitfalls

- Several Visual Studio installations: the script picks the first one with the solution's C++ toolset (v143). An installation without it fails with `MSB8020`; do not override `-VsPath` to such an installation.
- `-NoBuild` tests whatever is in `Tests\bin`: check the printed build date of the test assembly.
- `Debug.Assert` opens a modal dialog that blocks a test run. The script suppresses it only in its temporary copy of the test binaries and prints the assert messages (step 6). Never run `vstest.console` on `Tests\bin` directly.
- Quote configurations with a space: `-Configuration "Debug REST"`.
