# WSSales functional error codes

Applies to any change that adds or changes a functional error code (`SALE-XXXX-n`) of the REST API. Source: JNO's `Adding Error Codes.md`. HTTP status mapping: [REST API](rest-api.md#errors-and-http-status).

## Response format

`{ "errors": [ { "code": "SALE-INPT-25", "message": "..." } ] }`. `code` comes from `BusinessException.FunctionnalExceptionCode`. `SaleError.Check` returns any `ErrorId` starting with `SALE-` unchanged, as 400.

## Where the error is raised

| Origin | What to change |
|---|---|
| C# only (validation in `SaleFactory`, `SaleEngine`, `SalesController`…) | Throw the `BusinessException` with the code, the message and the status. No C++ change |
| C++ core (`SaleServer.cpp`, `Csc.cpp`…) | The three places below, all of them |

### C++ core: three places

1. `Vix.Service.Sale.Core\CodeError.h`: the enum value **and** its `DEF_LEGACY_ERROR_CODE` entry. Values auto-increment: append at the end of the enum.
2. `Vix.Service.Sale.Core\InterfaceDllVente.cpp`: map the C++ code to `ErrorId` and `ErrorLabel` (`SALE-...`).
3. `Kuba.Service.Sale.Wrapper\SaleError.cs`: the same value in `ErrorCodes` (same number as the C++ auto-increment) and its HTTP status.

A mismatch between steps 1 and 3 silently returns a wrong code: build the whole solution and test through the REST API.

## Setting a code from deep C++ code

- Do not change the `TARPRIX_RESULT_*` values (`Tarif.cpp`): many callers compare with `TARPRIX_RESULT_ERROR`.
- Carry the reason in the output struct instead. Example: `PriceCalculationFailedReason` in `TBILLETIQUE_OUT`, set in `Csc.cpp` and translated to a code in `SaleServer.cpp`.
- Never map a generic failure flag to a specific functional code: find the precise cause first, and keep `ERROR_UNKNOWN` as the default.

## Validation

- Build the whole solution and run the unit tests (`kuba-wssales-build`).
- One API scenario per code, run before and after the change.
- Check that an unrelated existing code (e.g. `SALE-INPT-10`) is unchanged.
- Give the documentation team a table: code, HTTP status, message, trigger, change.
