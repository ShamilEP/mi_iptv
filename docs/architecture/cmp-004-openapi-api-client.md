# CMP-004 — Generate the API client from OpenAPI

## Decision
Ship a **shared** Dart OpenAPI client (TV + Companion) from the frozen MVP contract `openapi/openapi.json` (v1.0.0 / BE-003 / BE-004). Companion and TV both consume `AppDependencies.api`.

## Layout
| Piece | Location |
| --- | --- |
| Vendored contract | `openapi/openapi.json` |
| Generator | `tool/openapi_dart/generate_client.py` |
| Generated operations (49) | `lib/core/network/openapi/generated/mi_iptv_api_operations.dart` |
| Auth DTOs + facade | `lib/core/network/openapi/` |
| HTTPS transport (`dart:io`) | `lib/core/network/http_api_client.dart` |
| Auth interceptor + 401 refresh | `lib/core/network/authenticating_api_client.dart` |
| Token refresh adapter | `lib/features/auth/data/network/session_token_refresher.dart` |

## Behavior
1. **Typed surface** — generated methods per `operationId`; auth helpers parse `LoginResponse` / `RefreshResponse`.
2. **Auth interceptor** — `AuthenticatingApiClient` attaches `Authorization: Bearer <access>` when `requiresAuth: true`.
3. **Token refresh** — on HTTP 401, rotate via `/api/v1/auth/refresh` on a **raw** (non-authenticating) client, persist via `SessionTokenStore`, retry once.
4. **Timeouts** — connect 10s / receive 30s (`ApiConfig`).
5. **TLS** — backend base URL must pass `TransportSecurityPolicy` (HTTPS only). Override with `--dart-define=API_BASE_URL=https://...`.

## Packages
No new pubspec dependencies. Transport uses `dart:io` `HttpClient` (same stance as TV-010 DNS probe). Optional later replacements behind `ApiClient`: `package:http` or Dio — **propose → approve** before adding.

## Regenerate
```powershell
# Refresh contract from backend when needed, then:
Copy-Item ..\mi-iptv-backend\openapi\openapi.json openapi\openapi.json
python tool\openapi_dart\generate_client.py
```

## Non-goals (other tasks)
Full feature repositories calling every operation and Companion login UX wiring.
TV-006 formally adopts this same shared client for Android TV (see
[tv-006-openapi-api-client.md](./tv-006-openapi-api-client.md)).
