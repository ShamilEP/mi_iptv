# Sync concurrency and conflicts (QA-030)

**Refs:** SRS §7, §22 · FR-033, FR-034 · US-22 · Depends on **BE-061**, **TV-009**  
**Executable suite:** [`test/qa/sync_concurrency_conflicts_test.dart`](../../test/qa/sync_concurrency_conflicts_test.dart)  
**Architecture:** [tv-009-offline-sync-engine.md](../architecture/tv-009-offline-sync-engine.md)

## Goal

Prove multi-device sync stays deterministic under concurrent TV + Companion edits: 60 s max-position window, `forceReset`, idempotent `clientEventId` retries, offline outbox replay, and server-clock (not device-clock) conflict rules.

## Coverage

| Scenario | Automated check |
|---|---|
| **Simultaneous TV + Companion** | Two `OfflineSyncEngine` clients share a BE-061-style hub; favorite LWW and playback max-position converge after push/pull |
| **60 s max-position** | Inside `ResolveSyncConflict.defaultPlaybackShortWindow` (60 s inclusive) higher `position` wins; beyond window uses server-time LWW |
| **forceReset** | `forceReset: true` beats a higher position inside the short window |
| **Idempotent retries** | Same `clientEventId` replayed to the hub does not double-advance version; outbox drain keeps the stable id across failure → success |
| **Offline replay** | Local-first write while push fails leaves outbox intact; later drain applies once and clears the row |
| **Clock skew** | Conflict resolution ignores wall-clock on the device; only `SyncMetadata.updatedAtServer` + `syncVersion` decide the winner |

## Notes

- Client unit / fake-hub level — no live staging multi-device farm required for this gate.
- Conflict UI notice hook remains covered by TV-009 engine tests (`conflictNotices`).
- Manual multi-device pass still useful for real network RTT (see [test_strategy.md](./test_strategy.md)).
