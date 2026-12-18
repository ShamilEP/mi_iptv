# Test data & stream fixtures (QA-003)

**Refs:** SRS §22 · Depends on **INF-011** (lab / staging reachability elsewhere)  
**Executable suite:** [`test/qa/test_data_stream_fixtures_test.dart`](../../test/qa/test_data_stream_fixtures_test.dart)  
**Catalog API:** [`test/qa/stream_test_fixtures.dart`](../../test/qa/stream_test_fixtures.dart)  
**On-disk pack:** [`test/qa/fixtures/`](../../test/qa/fixtures/)  
**Related:** [test_strategy.md](./test_strategy.md), [client_security_checklist.md](../security/client_security_checklist.md) (SEC-C02)

## Goal

Provide **synthetic, secret-free** source and stream fixtures so parsers, adapters, player sniffers, and negative-path tests share one catalog — without committing real M3U/Xtream credentials or pirate playlists.

## Pack inventory

| Family | Scenario | Artifact | Notes |
|---|---|---|---|
| M3U | Valid small | `fixtures/m3u/valid_small.m3u` | EXTINF + HTTPS placeholder URLs |
| M3U | Malformed | `fixtures/m3u/malformed_*.m3u` | Missing `#EXTINF`, broken URL line |
| M3U | Huge | Generated via `StreamTestFixtures.generateHugeM3u` | Default 10 000 entries — not committed |
| M3U | Slow | `fixtures/m3u/slow_fetch.meta.json` | Simulated fetch latency for mock HTTP |
| Xtream | Valid (auth + live sample) | `fixtures/xtream/valid_*.json` | Synthetic `player_api` shapes |
| Xtream | Bad credentials | `fixtures/xtream/auth_failed.json` | `auth: 0` response only — **no password fields** |
| Proprietary | Mock catalog | `fixtures/proprietary/mock_catalog.json` | Canonical-ish content list for adapters |
| Streams | HLS / DASH / TS / unstable | `fixtures/streams/profiles.json` | Placeholder HTTPS URIs + stability tags |

All stream hosts use the non-routable lab domain `https://fixtures.mi-iptv.test/…`.

## Security bar

1. **No real credentials** — no JWT, refresh tokens, or Xtream/M3U passwords in files or Dart strings.
2. Bad-credentials coverage is **response-shaped** (`auth: 0`), not a password dump.
3. URLs must be HTTPS placeholders; scrub any token-bearing query if someone pastes a lab capture.
4. Fixtures are for unit/widget/mock-HTTP tests — never point CI at production CDNs with embedded secrets.

## How to use

```dart
import 'package:flutter_test/flutter_test.dart';
import 'stream_test_fixtures.dart';

final m3u = StreamTestFixtures.loadM3u(StreamM3uFixture.validSmall);
final huge = StreamTestFixtures.generateHugeM3u(entryCount: 10_000);
final catalog = StreamTestFixtures.loadProprietaryCatalog();
final hls = StreamTestFixtures.streamProfile(StreamProfileId.hlsStable);
```

Future source adapters (`M3uSourceAdapter`, `XtreamSourceAdapter`, `ProprietaryCatalogAdapter`) and player format sniffing should consume this pack instead of inventing one-off playlists.

## Coverage (automated)

| Check | Suite |
|---|---|
| Required fixture files exist + non-empty | `test_data_stream_fixtures_test.dart` |
| Catalog enumerates all DoD scenarios | same |
| Huge generator produces expected entry count | same |
| No forbidden secret substrings under `fixtures/` | same |
| Stream profiles cover HLS, DASH, TS, unstable | same |
| Doc ↔ suite linkage | `test/docs/qa_003_test_data_stream_fixtures_doc_test.dart` |

## Lab notes

- Physical soak / device streams still use staging accounts per [live_playback_soak.md](./live_playback_soak.md) — those credentials stay out of git.
- “Slow” fixtures declare `simulatedLatencyMs` for mock transports; they do not sleep the CI wall clock unless a test opts in with a short bound.
