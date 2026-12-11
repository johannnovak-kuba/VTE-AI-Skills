# WSSales file encoding exceptions

ServeurVente (WSSales) follows the [file encoding guideline](../../common/file-encoding.md), with these exceptions. Source: JNO's `File Encoding.md`.

## UTF-8 without BOM

Check these files before editing one that contains accents:

| File | Line endings |
|---|---|
| `Vix.Service.Sale.Core\SaleServer.cpp` | LF |
| `InterfaceDllVente.cpp` | keep |
| `DataIo\Lib\ERGCS\Param\ErgString.h` | keep |
| `DataIo\Lib\ERGCS\Param\KubaCacheInitHelper.h` | keep |
| `LibVente\Helpers\GenerationHelperContractRequest.cpp` | CRLF |

Some other C++ files use LF too: keep what the file has.

## Reference files

| Convention | File |
|---|---|
| Windows-1252, CRLF | `Vix.Service.Sale.Core\DataIo\Lib\ERGCS\Param\GammeTarifaire.cpp` |
| UTF-8 without BOM, LF | `Vix.Service.Sale.Core\SaleServer.cpp` |
| UTF-8 with BOM | `Kuba.Service.Sale.Model\Kuba.Service.Sale.Model.csproj` |

## Repository specifics

- `.clang-format` is a local, unversioned file: some checkouts have it (the trunk usually does), release checkouts do not. Without it, `Edit-CodeFile.ps1` uses `VTE_CLANG_FORMAT_STYLE`, or skips formatting and says so (`No .clang-format style found`).
- clang-format can expand unrelated one-liners on the edited lines (for example `GetContract()` in `SaleCycleBaseReload.h`): check `svn diff` and use `-NoClangFormat` on such files.
- Most C# projects are classic (non-SDK) `.csproj`, where a new `.cs` file needs its `<Compile Include="...">` entry. Only `Vix.EntityFramework` and `Kuba.Service.Sale.Wrapper.Test` are SDK-style (files included automatically).
