# WSSales build

Applies to every build of `SaleServer.sln`. Run builds and unit tests with skill `kuba-wssales-build` (script `Build-SaleServer.ps1`). Source: JNO's `Building SaleServer.md`.

## Rules

1. Build the **whole solution** for **x86**: `Platform=x86` matches the solution's `<configuration>|x86`.
   - Not `Win32`: that is the native project's own platform name, and the C# projects fail with `BaseOutputPath not defined` (`MSB4126`).
   - Not `Any CPU`: the native core then goes to `@Compil\` and the hosts' `bin` folders keep the old one.
2. Never copy DLLs by hand between `bin` folders. Stale or mixed binaries caused `MissingMethodException`, `Launcher.Ignition(settings) != 0` and `Microsoft.Extensions.*` `FileLoadException`.
3. Stop IIS Express on the checkout before building (`Stop-Process -Id <PID>`, never by name). A running site locks the native DLLs (`MSB3027` / `MSB3021`) and the build keeps the old binary. Stop only processes you started; ask the user about the others.
4. Run the hosts with the **32-bit** IIS Express only (`${env:ProgramFiles(x86)}\IIS Express\iisexpress.exe`): `Vix.Service.Sale.Core.dll` is x86.
5. After an unexplained runtime exception, suspect stale binaries first: rebuild the whole solution before investigating.

## Visual Studio

The core uses the C++ toolset **v143**. When several Visual Studio installations exist, use one that has v143 (the script asks `vswhere` and checks each installation); an installation without it fails with `MSB8020`. The build runs in the environment of that installation's `vcvars64.bat`.

A full build takes about 2 to 4 minutes, an incremental one less. Native core only: target `Vix_Service_Sale_Core` (dots become underscores in solution targets).

## Output triage

- Real errors: `error` or `erreur` (French toolchain) followed by a code: `C2065`, `CS0103`, `LNK2019`, `MSB3030`…
- Known noise, to ignore: `LNK4075`, `LNK4099`, `C4996`, `C4793`, `MSB3270` (MSIL versus x86 reference), `MSB3247` (binding redirects).
- Report only the errors and the totals, compared with the baseline.

### MSB3030 on .bmf files

- Symptom: cannot copy `Vix.Service.Sale.Presentation\bin\Mapping\*.bmf` (older names such as `CD97_Transport.197.bmf`); `svn status` shows them as missing (`!`).
- Cause: the build replaces these tracked files with newer versions, while the branch's `.csproj` still lists the old names as `Content`. Branches whose `.csproj` already lists the new names are not affected.
- Fix, working copy only: after the user's yes, `svn revert` those files, then build again. Never trust a build that ends with `MSB3030`.

### MSB3247 stays

Many NuGet packages each need their own minimum version of shared BCL packages; aligning `packages.config` only moves the conflict. Leave it as noise. The alternative, `<AutoGenerateBindingRedirects>true</AutoGenerateBindingRedirects>` on `Vix.Service.Sale.Presentation.csproj`, writes the redirects to `Web.config` at build time: only on request.

## Unit tests

- Project `Tests\VixBDC.Framework.Sale.Test` (MSTest, x86), run with `vstest.console`. The console output is localized; read the counts from the TRX result file.
- Production code contains `Debug.Assert`. In a Debug build a failed assert opens a **modal dialog** that blocks the test run until someone clicks it. Run the tests with the assert dialog disabled (`<assert assertuienabled="false" logfilename="…"/>` in the test assembly's `.dll.config`). The script does this in a temporary copy of the test binaries and prints the assert messages.
- A failed `Debug.Assert` is a finding even when the test passes: tell the user the assert message and let the user decide.

## Code and test cycle

1. Stop IIS Express on the checkout.
2. Edit the sources with skill `kuba-code-edit`.
3. Build the whole solution and run the unit tests.
4. Start 32-bit IIS Express and run the API tests.
5. Stop IIS Express.
