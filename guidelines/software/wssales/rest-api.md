# WSSales REST API

Applies to `Kuba.Service.Sale.API`. Source: JNO's `Coding Style.md`, checked against the trunk. Functional error codes: [error codes](error-codes.md).

## Errors and HTTP status

- The engine throws `BusinessException(message, ExceptionCode.X)`. `Tool\ExceptionManager.cs`, method `GetActionResultException`, is the **only** place that maps an `ExceptionCode` to an HTTP status.
- Mapped codes: `BadRequest` 400, `Unauthorized` 401, `Forbidden` 403, `NotFound` 404, `Conflict` 409, `BadGateway` 502. Any other code gives 500.
- A new `ExceptionCode` value needs its `case` in `GetActionResultException`, otherwise it silently answers 500.

| Situation | Status |
|---|---|
| Invalid payload | 400, with a functional `SALE-` code when one applies |
| Missing requestor or equipment header fields (`HeadersManager`) | 401, plain message, no functional code (`"code": null`) |
| A downstream service (data integration) fails | 502 |

Answer as the reference API (UDM) does when the specification is silent.

## Success responses

When the specification says 202 with a `Response<>` wrapper: `return Content(HttpStatusCode.Accepted, new Response<T>() { ... });`.

## New endpoint checklist

1. Controller action in `Controllers\SalesController.cs` with `[Route]`, `[CallingTrace]` and `[AuthorizePolicy]`; engine method in `ISaleEngine` and `SaleEngine`.
2. New `.cs` files get their `<Compile Include>` entry in the classic `.csproj` files.
3. A `[FromBody]` action checks `ModelState.IsValid` when `request != null`, and throws `BusinessException(..., ExceptionCode.BadRequest)` (example: `CloseService`). The global `ValidateModelAttribute` filter answers 400 only for `JsonSerializationException` and `FormatException`. A non-integer or out-of-range number for an integer property (`1.5`, `2147483648`) raises a reader error the filter ignores: the property stays null and the call would succeed.
4. Register the route in the CDK, otherwise the endpoint works locally but answers 404 or 403 through the AWS API Gateway. Repository `KubaPayCDK` (Git), file `stacks\Domains\Sale\constructs\SaleApiGateway.ts` (CRLF): add `this.CreateVPCLinkMethod(this._restApi, HttpMethod.<VERB>, '<Sale/Route>', '', true, requestAuthorizer);` in `CreateSalePublicApiMethods()`, next to `Sale/RegisterRefund` and `Sale/Service/Close`. The stack must then be deployed: tell the user.
5. Document the endpoint in Stoplight (`kuba-api-docs`, planned).
6. When the change also goes to a release branch (`KP_yymm`), tell the user which merge and which CDK change are needed. Never commit.
