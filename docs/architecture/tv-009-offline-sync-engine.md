# TV-009 — Offline-first sync engine

**Status:** Implemented (shared domain; TV + Companion).  
**Refs:** SRS §7; FR-033, FR-034; BE-061 / BE-062 / BE-067; tracker TV-009.

## Goal

Local-first mutations with an outbox (`clientEventId`), a background worker with exponential backoff, server delta apply, and a Sync Conflict notice hook — without blocking UI or playback.

## Layout

| Piece | Location |
|---|---|
| Engine | [`OfflineSyncEngine`](../../lib/features/sync/domain/services/offline_sync_engine.dart) |
| Delta applier | [`SyncDeltaApplier`](../../lib/features/sync/domain/services/sync_delta_applier.dart) |
| Outbox codec | [`SyncOutboxPayloadCodec`](../../lib/features/sync/domain/services/sync_outbox_payload_codec.dart) |
| Backoff | [`SyncBackoffPolicy`](../../lib/features/sync/domain/services/sync_backoff_policy.dart) |
| Remote port | [`SyncRemoteGateway`](../../lib/features/sync/domain/repositories/sync_remote_gateway.dart) |
| OpenAPI adapter | [`ApiSyncRemoteGateway`](../../lib/features/sync/data/gateways/api_sync_remote_gateway.dart) |
| Test fake | [`MemorySyncRemoteGateway`](../../lib/features/sync/data/gateways/memory_sync_remote_gateway.dart) |
| Conflict notice | [`SyncConflictNotice`](../../lib/features/sync/domain/entities/sync_conflict_notice.dart) |
| DI | [`AppDependencies.offlineSyncEngine`](../../lib/app/di/app_dependencies.dart) |

## Behavior

1. **Local-first write** — `upsertPlaybackLocally` / `upsertFavoriteLocally` / `removeFavoriteLocally` write `LocalMediaStore`, enqueue `SyncOutboxEntry` whose `id` is the stable `clientEventId`, then return. Network is fire-and-forget via `tick()`.
2. **Outbox drain** — `POST /api/v1/sync/events` (max 100). Successful/idempotent replies remove the row and refresh local `syncVersion` / server timestamp. `conflict` payloads emit on `conflictNotices`.
3. **Delta pull** — `GET /api/v1/sync/state?cursor=` using setting key `sync.change_seq_cursor`. Applies playback / favorite / source changes (credentials stripped from source URLs). Skips entities with a pending outbox row.
4. **409 full resync** — advances cursor to `tombstoneFloor` and retries once.
5. **Backoff** — failed ticks set `_nextAttemptAt` via exponential policy (1s → 2m default). Periodic `start()` never blocks the UI isolate beyond local IO.
6. **Conflicts** — uses [`ResolveSyncConflict`](../../lib/features/sync/domain/usecases/resolve_sync_conflict.dart) (60s playback window aligned with BE-061).

## Non-goals

- Companion-specific UI wiring (CMP-007)
- Starting the worker from splash / auth screens (call `offlineSyncEngine.start()` when session is ready)
- Batched push for settings/sources (outbox kinds reserved; MVP batch = playback + favorites)
