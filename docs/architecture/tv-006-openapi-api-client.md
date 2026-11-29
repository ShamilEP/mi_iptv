# TV-006 — Generate the API client from OpenAPI

## Decision
Android TV consumes the **shared** Dart OpenAPI client introduced for CMP-004.
There is one typed surface (`MiIptvApiClient` / generated operations), one HTTPS
transport (`HttpApiClient`), and one auth stack for TV and Companion.

## DoD mapping
| Requirement | Implementation |
| --- | --- |
| Typed client from OpenAPI | `openapi/openapi.json` → `tool/openapi_dart/generate_client.py` → `MiIptvApiOperations` / `MiIptvApiClient` |
| Auth interceptor | `AuthenticatingApiClient` attaches `Authorization: Bearer <access>` when `requiresAuth: true` |
| Token refresh on 401 | Single refresh via `/api/v1/auth/refresh` on a raw client, then one retry |
| Error mapping | `apiExceptionFromResponse` → `ApiException` (ErrorEnvelope `error` / `code` / `details` / `traceId`) |
| Sensible timeouts | `ApiConfig`: connect 10s / receive 30s |

## TV wiring
- `AppDependencies` (TV) exposes `apiClient` (`AuthenticatingApiClient`) and `api` (`MiIptvApiClient`).
- Device `bootstrap` injects `HttpApiClient` with `ApiConfig.resolve` + environment default HTTPS base.
- Unit tests keep `MemoryApiClient` so no real network I/O.

## Non-goals
Feature repositories for every operation, Live TV / catalog UX, and Companion-only
notification wiring remain other tasks. Contract regeneration still follows
`openapi/README.md`.

## See also
[cmp-004-openapi-api-client.md](./cmp-004-openapi-api-client.md)
