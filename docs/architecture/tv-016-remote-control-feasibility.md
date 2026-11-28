# TV-016 — Remote-control feasibility on Android TV

Depends on **BE-077** (realtime gateway).  
Refs: **FR-036**, **FR-037**, **US-08**.  
Consumers: **BE-079** (command schema), **CMP-030** (D-pad and key buttons).

## Goal

Lock which companion commands the TV app can run as a normal app on TV
minSdk **API 34**. The catalog is
[`TvRemoteCommandCatalog`](../../lib/features/devices/domain/tv_remote_command_catalog.dart).
This spike does not send commands or declare new permissions.

## Rules

1. Every command needs a **running TV process**.
2. UI commands need the Leanback activity **resumed** (`launchMode` `singleTop`).
3. Do **not** inject key events. `INJECT_EVENTS` is signature or privileged (`system.injectKey`).
4. Do **not** silent-wake. On API 34 a normal app must not call `startActivity` when the activity is stopped or the process is dead (`session.wake`).
5. **Home** is the public launcher intent (`ACTION_MAIN` + `CATEGORY_HOME`) from a resumed activity, not `KEYCODE_HOME`. The executor adds a manifest `<queries>` intent for `CATEGORY_HOME` if package visibility filters the launcher.
6. **Volume** is `AudioManager.adjustStreamVolume` on `STREAM_MUSIC` (device media volume). It is not `PlaybackAudioState` / ExoPlayer gain (TV-056). The executor must declare the normal permission `android.permission.MODIFY_AUDIO_SETTINGS` (not added here).
7. **Transport** uses `MediaPlayerController` and only while the activity is resumed, so play does not auto-resume in the background (TV-052). Remote seek applies a **10 second** step to the current position, then calls `seek` with that absolute position. `play` reuses the current request; there is no separate resume method.
8. **Text** writes the focused in-app field only.
9. **Send-to-TV** (`session.open`, FR-037) is an in-app route change while resumed. It is not a cold launch.

## Supported wire names

| Wire name | Mechanism |
|---|---|
| `dpad.up` `dpad.down` `dpad.left` `dpad.right` | Move Flutter focus one step |
| `ok` | Activate the focused control |
| `back` | Pop the in-app route |
| `home` | `ACTION_MAIN` + `CATEGORY_HOME` from the resumed activity |
| `volume.up` `volume.down` `volume.mute` | `STREAM_MUSIC` adjust / toggle mute |
| `transport.play` `transport.pause` `transport.seek` | Active `MediaPlayerController` session |
| `text` | Focused in-app editable field |
| `session.open` | In-app live or VOD route while resumed |

CMP-030 buttons are `dpad.*`, `ok`, `back`, `home`, `volume.*`.  
BE-079 also validates `transport.*` and `text`. `session.open` is the send-to-TV command, not a remote key.

## Unsupported

| Wire name | Why |
|---|---|
| `session.wake` | Background or cold `startActivity` on API 34 |
| `system.injectKey` | `INJECT_EVENTS` |
| `system.power` | Power, sleep, hardware wake |
| `system.hdmiCec` | No CEC transmit for a normal app |

## Validation

- `test/features/devices/domain/tv_remote_command_catalog_test.dart`
- `test/docs/tv_016_remote_control_feasibility_doc_test.dart`
