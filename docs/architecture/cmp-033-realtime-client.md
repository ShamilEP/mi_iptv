# CMP-033 — Companion realtime client

## Decision
Ship a **shared** authenticated WSS client aligned with BE-077 / ADR-007, wired into Companion for foreground reconnect, heartbeat, command acknowledgements, and latency probes. No new pubspec packages (`dart:io` `WebSocket`).

## Layout
| Piece | Location |
| --- | --- |
| Protocol DTOs | `lib/core/network/realtime/realtime_protocol.dart` |
| Port | `lib/core/network/realtime/realtime_client.dart` |
| Socket port | `lib/core/network/realtime/realtime_socket.dart` |
| `dart:io` adapter | `lib/core/network/realtime/io_websocket_realtime_client.dart` |
| Test fake | `lib/core/network/realtime/memory_realtime_client.dart` |
| Foreground binder | `lib/features/devices/presentation/companion/realtime_lifecycle_binder.dart` |

## Behavior
1. **Authenticated connect** — `wss://{apiHost}/realtime?deviceId=…` (+ optional `resumeToken`). Bearer access JWT via `Authorization` (never logged).
2. **Hello** — parse `{type:hello, sessionId, resumeToken, deviceChannel, serverTimestamp}`; store resume for reconnect.
3. **Heartbeat** — periodic `{type:heartbeat}` (~15s) inside the ~45s presence TTL.
4. **Latency** — `{type:ping}` → `{type:pong}` RTT via `measureLatency()`.
5. **Commands / acks** — publish `{type:event, channel:dev:{self}, payload:{kind:command|ack,…}}`; `sendCommand` waits for matching `kind:ack` and records RTT. Payload shape is a CMP-033 correlation helper until BE-079 freezes the remote schema.
6. **Foreground reconnect** — `RealtimeLifecycleBinder` calls `reconnect()` when the Companion app resumes and the socket is disconnected.

## DI
- Tests / default graph: `MemoryRealtimeClient`
- Device bootstrap: `IoWebSocketRealtimeClient` + `StoreAccessTokenSource`
- Exposed as `AppDependencies.realtime`

## Non-goals
- Full D-pad UX wiring (CMP-030)
- Backend remote-command schema validation (BE-079)
- TV-side client specifics beyond the shared port (TV-090)
