# Companion remote (DSN-051)

Executable UI: [`CompanionRemotePage`](../../lib/features/devices/presentation/companion/companion_remote_page.dart) on `AppTheme.companionLight()`.

## Layout

1. **Target TV** — name plus Connected or Offline (icon and text).
2. **D-pad** — large Up, Down, Left, Right, and OK.
3. **Navigation** — Back and Home.
4. **Volume** — Volume down, Mute, Volume up.
5. **Transport** — Back 10 seconds, Play, Pause, Forward 10 seconds, plus a scrubber when playback duration is known.
6. **Keyboard** — text field and Send. Empty Send stays on the field and asks for text.

## Feedback

Every control press starts a platform impact haptic (DSN-054) and fills the key with the companion primary color until release. The status line names the last control, or the text that was sent. Layout uses [`CompanionPlatformShell`](../../lib/core/platform/companion_platform_shell.dart) for SafeArea and system-keyboard dismiss.

## Notes

- D-pad, OK, Back, Home, and volume keys are sent to the active TV (CMP-030) when a realtime session is up. Names stay inside the TV-016 companion key list.
- Transport play / pause / seek (±10 s and scrubber) are sent to the active TV (CMP-031) as `transport.*` with seek params `offsetMs` or `positionMs`.
- Keyboard presses stay on this screen until CMP text wiring lands.
- Volume and mute use text labels. Those glyphs are not in the icon catalog.
