# Companion Explore and Send-to-TV (DSN-052 / CMP-042)

Executable UI: [`CompanionExplorePage`](../../lib/features/catalog/presentation/companion/companion_explore_page.dart) on `AppTheme.companionLight()`.

## Layout

1. **Showcase catalog** — Featured (landscape), Live channels (tiles), and Movies (posters). Browse only; no local video player.
2. **Title detail** — selected card, title, subtitle, metadata chips (year / rating / genre / duration when present), synopsis, target TV name, and favorite toggle.
3. **Reproducir en TV** — prominent Ember / companionLive CTA (`ControlEmphasis.sendToTv`). Confirms send with a status line.
4. **No player** — copy states that video does not play on the phone. There is no video stage or playback chrome.

## Mandatory surface states (CMP-045)

`CompanionExplorePage(surfaceState: …)` covers DSN-010 Loading, Empty, Error, Offline, Syncing, and Sync Conflict via `LoadingPattern`, `EmptyPattern` / `ErrorPattern` / `OfflinePattern`, `SyncingPattern`, and `SyncConflictBanner`.

## Notes

- Design shell: Send-to-TV and favorite callbacks are presentation-local until devices / sync wiring lands.
- Button fill uses `brand.live` (companionLive on light) with Cloud label text for contrast.
- Favorite uses secondary emphasis; label flips Favorite ↔ Favorited (CMP-042).
