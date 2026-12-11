# WSSales coding style

Applies to every code change in ServeurVente. Source: JNO's `Coding Style.md`. REST rules: [REST API](rest-api.md).

## Naming

### C++ and C++/CLI

| Element | Convention | Example |
|---|---|---|
| Local variable | `camelCase`, no leading underscore (reviewers reject `_name`) | `auto productLinks = mediaProfile->MediaProfileProductLists;` |
| Member field | `m_camelCase` | `m_listeProfilCarteInfoList` |
| Field of a DB-mapped struct | `camelCase`, historical French names; do not translate | `refProfilCarte`, `codeProduit1` |
| Constant, macro | `UPPER_SNAKE_CASE` | `ANNEE_DATE_NULL_DE_BRIO`, `KUBACACHE_INIT_HELPER` |
| Type | `PascalCase`; DB-mapped structs keep the `T` prefix | `TListeProfilCarteInfo` |

### C#

- Local variables: `camelCase`, no underscore.
- Fields and properties: `PascalCase`.
- Redis domain constants: `PascalCase` name, snake_case value equal to the Redis key (`ProductIncompatibilityMatrices = "product_incompatibility_matrix"`).

## Comments and logs

- Comment **why**, not what the code obviously does.
- Keep existing French comments as they are: never translate or reflow them, never touch their whitespace.
- No ticket numbers in code or comments: describe the feature or behaviour. No author signatures or `TODO(<initials>)`.
- A temporary investigation log carries the tag `[IA-DEBUG-<feature-slug>]`, a short kebab-case slug of the behaviour under investigation (e.g. `[IA-DEBUG-functional-day-end-time]`), never a ticket number. The tag tells it apart from logs a developer left on purpose.
- Before finishing a task, search the touched files for `IA-DEBUG`, `[DEBUG]` and any log you added for investigation, and remove them. Do not rely on memory: search.

## Whitespace and diff hygiene

- Tabs in `.cpp` and `.h`; 4 spaces in `.cs`.
- No trailing whitespace on lines you add; keep the existing whitespace of lines you do not change.
- Never reformat a whole file: every changed line is intended.
- A new `.cs` file needs its `<Compile Include>` entry in classic `.csproj` files; a new C++ file needs its `<ClCompile>` or `<ClInclude>` entry in the `.vcxproj`.

## Error handling in the C++ core

- `Init*ViaKubaCache` returns `BOOL`: `FALSE` only on hard failures (missing helper, cache offline). An empty result is `TRUE`, as an empty SBI `SELECT` is.
- Do not swallow exceptions in `Init*` paths: log them with `LogC::Info` in the failure branch, as the existing methods do.

## Price calculations: C++ only

All price computations (rounding, tax, net and gross conversion, discounts) happen in the C++ engine (`SaleServer.cpp`, `SaleCycle*.cpp`, `AccountTransaction.cpp`, the `CMontant` / `CMontantEnv` helpers).

The C# code (`SaleFactory.cs`, repositories, managers) only maps values computed by C++, read from the database or from the C++/CLI bridge. No `Math.Round`, no `price / (1 + vatRate)`, no tax arithmetic.

The only accepted C# arithmetic on prices is an accounting identity between two C++ values, without rounding (`totalHT = totalTTC - totalVAT`, `unitVAT = unitTTC - unitHT`). When C# needs a value C++ does not expose, add it to the C++/CLI bridge instead of recomputing it: a C# floor division once differed from the C++ `ArrondirAffichage` by one cent.

Known debt: `MONTANT_BRUT_HT` stores the **unit** net price, while `MONTANT` and `NU_VAT_AMOUNT` store **totals**. The total net price is not stored and is derived in C# as `MONTANT - NU_VAT_AMOUNT`.
