# Companion login and TV pairing (DSN-050)

Executable UI: [`CompanionLoginPairingPage`](../../lib/features/auth/presentation/companion/companion_login_pairing_page.dart) on `AppTheme.companionLight()`.

## Layout

1. **Sign in** — email and password for the account, then **Log in**. Empty fields stay on this step and ask for both.
2. **Account** — the signed-in email stays visible with the TV list.
3. **Linked TVs** — one row per TV. Each row shows a labeled connection state: **Connected** or **Offline** (icon plus text).
4. **Active TV** — tap a row to choose the client-preferred active TV (CMP-022; local preference only).
5. **Rename** — **Rename** under a row opens a dialog; name is saved via `PATCH /api/v1/devices/{id}`.
6. **Empty list** — “No linked TVs on this account.” Pairing-code entry for a new TV is a separate Release 2 flow — see [pairing_code.md](./pairing_code.md) (DSN-071).

## Notes

- Companion light surface (`cloud` background, `ink` text, companion lockup).
- Host chrome uses [`CompanionPlatformShell`](../../lib/core/platform/companion_platform_shell.dart) (SafeArea, system keyboard dismiss — DSN-054).
- Product shell: [`CompanionLinkedTvsBinder`](../../lib/features/devices/presentation/companion/companion_linked_tvs_binder.dart) loads TVs after sign-in. Login credentials remain a design-shell gate until CMP-020/CMP-024.
