# WSSales (ServeurVente)

Sale web service: a C++/CLI sale engine behind a REST API and a SOAP API. Sources: JNO's `WSSales\*.md` notes, checked against the trunk.

## Repository sheet

| Item | Value |
|---|---|
| Source control | SVN. Trunk `^/2.0.0/trunk`; release branches `^/2.0.0/KP_yymm` (e.g. `KP_2610`). One checkout per branch, usually `<root>\ServeurVente\2.0.0\<branch>` |
| Solution | `SaleServer.sln`: C++/CLI core `Vix.Service.Sale.Core` (toolset v143, x86), C# projects on .NET Framework 4.8 |
| Configurations | `Debug`, `Release`, `Debug REST`, `Release REST`; always platform `x86` |
| Build and unit tests | Skill `kuba-wssales-build` ([build](build.md)) |
| Unit tests | `Tests\VixBDC.Framework.Sale.Test` (MSTest, x86), output `Tests\bin\<configuration>\` |
| Hosts | REST `Kuba.Service.Sale.API` on `localhost:43248`; SOAP `Vix.Service.Sale.Presentation` on `localhost:2473`; 32-bit IIS Express only |
| Log | `%ProgramData%\VixTechnology\Log\WS_Vente\Sale-<yyyy-MM-dd>.log` (REST and SOAP; read it with `FileShare.ReadWrite` while IIS runs) |
| Edits | C++, C# and project files only with skill `kuba-code-edit` ([encoding](encoding.md)) |
| Related repository | `KubaPayCDK` (Git): AWS API Gateway routes of the REST API ([REST API](rest-api.md#new-endpoint-checklist)) |

### Protected files

Never edit or commit:

- `@Externals\`: SVN externals (status `X`).
- `Vix.Service.Sale.Presentation\bin\Mapping\*.bmf`: deployed by the build. Restore them with `svn revert` only after the user's yes ([build](build.md#msb3030-on-bmf-files)).
- `Kuba.Service.Sale.API\Web.Local.config` and `.vs\SaleServer\config\applicationhost.config`: machine-specific (AWS profile, IIS sites).

### Expected local files

`svn status` shows these on a normal checkout; they are not pending changes:

| Status | Files |
|---|---|
| `?` | `.clang-format` (local copy, not in every checkout), `vc140.pdb`, `Vix.Service.Sale.Presentation\bin\Mapping\*.bmf` (new names), `bin\*.dll.config`, `*.bak` |
| `I` | `bin\`, `obj\`, `@Compil\`, `.vs\`, `*.csproj.user`, `Kuba.Service.Sale.API\Web.Local.config` |
| `X` | `@Externals\` |

A release checkout needs `Kuba.Service.Sale.API\Web.Local.config` copied from the trunk, otherwise the REST site uses the wrong AWS profile and answers 500.

## Guidelines

| File | Content |
|---|---|
| [build.md](build.md) | Build rules, output triage, known errors, unit tests |
| [coding-style.md](coding-style.md) | Naming, comments, temporary logs, whitespace, diff hygiene, price calculations |
| [rest-api.md](rest-api.md) | Error to HTTP status mapping, new endpoint checklist (CDK, `ModelState`) |
| [error-codes.md](error-codes.md) | Functional `SALE-` error codes, from C# or from the C++ core |
| [kubacache.md](kubacache.md) | `Init*ViaKubaCache`: same behaviour as the SBI path, wiring checklist |
| [dump-analysis.md](dump-analysis.md) | w3wp dump analysis and concurrency pitfalls |
| [encoding.md](encoding.md) | File encoding exceptions |
