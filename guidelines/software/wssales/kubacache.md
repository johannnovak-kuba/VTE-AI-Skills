# WSSales KubaCache initialization

Applies to every `Init*ViaKubaCache` method of the C++ core (`Vix.Service.Sale.Core\DataIo\Lib\ERGCS\Param\GammeTarifaire.cpp` and neighbouring classes). Source: JNO's `KubaCache Init.md`, updated to the current code.

## Rule: same result as the SBI path

Each `Init<X>ViaKubaCache` reproduces the defaults, fallbacks and sentinels of its SBI counterpart `Init<X>` exactly. Loading from SBI or from KubaCache must give **identical** in-memory state (`m_*List` members of `CFareRange` and others). Any difference is a bug.

| Concept | SBI path | KubaCache path |
|---|---|---|
| BRIO null date | `01/01/1999` (`ANNEE_DATE_NULL_DE_BRIO`) | Same in-memory value as the SBI path; check how the SBI path converts it |
| `SELECT DISTINCT` | SQL removes duplicate rows | Remove duplicates of the natural key before adding |
| Nullable number | NULL leaves the C++ default | `helper.SetNullableNumber(...)`, never a default of 0 by accident |
| `INNER JOIN` on a child collection | No row when the child is missing | Skip the parent when its child collection is empty (e.g. card profiles with their media profile product lists) |

## Code pattern

The `Init*ViaKubaCache` method holds a setter lambda, a cleaner lambda and the `KUBACACHE_INIT_HELPER` macro. The setter delegates the field mapping to a static function of `KubaCacheInitMapper` (`DataIo\Lib\ERGCS\KubaCache\KubaCacheInitMapper.cpp` and `.h`):

```cpp
BOOL CFareRange::InitFooViaKubaCache(System::Collections::Generic::List<long long>^ companyIds)
{
	auto setter = [this](KubaCacheInitHelper& helper, VersionsOfCompany::Foo^ foo)
		{
			return KubaCacheInitMapper::MapFoo(helper, foo, m_fooList);
		};
	auto cleaner = [this]()
		{
			m_fooList.Clear();
		};
	return KUBACACHE_INIT_HELPER(cleaner, KubaCacheManager::GetCurrentVersionOfCompanyFoos(companyIds), setter);
}
```

In `MapFoo`, return `true` on a null source item, then copy every field the SBI query reads, in the same order, with the `KubaCacheInitHelper` setters: `SetNumber`, `SetNullableNumber`, `SetNullableNumberToOptional`, `SetNullableNumberAsString`, `SetString`, `SetOptionalString`, `SetOleDateTime`. Use `KUBACACHE_INIT_HELPER_ADDITIONNAL` when the setter needs other collections.

## When the C# model lacks a field

When a model class under `Kuba.Service.Sale.Model\RedisCache\KubaCache\` lacks a field the SBI query reads, add it to the model; do not add a compensating fetch.

1. Add the property to the existing class (a nested collection for a one-to-many join).
2. Add a new Redis domain only if the back office stores the data under its own Redis key.
3. Never join two Redis fetches in C++ unless the back office really stores them apart.

## Wiring checklist

- [ ] `GammeTarifaire.h`: declaration next to the SBI method.
- [ ] `GammeTarifaire.cpp`: setter, cleaner and `KUBACACHE_INIT_HELPER`.
- [ ] `KubaCacheInitMapper.h` and `.cpp`: the `Map<X>` function.
- [ ] `Vix.Service.Sale.Business\KubaCacheManager.cs`: `GetCurrentVersionOfCompany<X>(...)`.
- [ ] `VixBDC.Framework.Sale\KubaCache\RedisVersionsOfCompanyDomain.cs`: new domain constant, if needed.
- [ ] Model classes under `Kuba.Service.Sale.Model\RedisCache\KubaCache\`, each with its `<Compile Include>` in `Kuba.Service.Sale.Model.csproj` (classic project).
- [ ] The call in the `InitViaKubaCache` orchestrator.
- [ ] Build the whole solution in x86 and run the unit tests (`kuba-wssales-build`).

## Testing

Run the same API scenario twice on the same profile, once with the SBI path and once with the KubaCache path, and compare the JSON responses. Any difference is a mapping bug.
