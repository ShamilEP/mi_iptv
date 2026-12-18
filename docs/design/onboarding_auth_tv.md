# TV Onboarding & Auth (DSN-031)

Executable UI: [`TvOnboardingAuthPage`](../../lib/features/auth/presentation/tv/tv_onboarding_auth_page.dart).

## Short steps (DoD)

1. **Register / Login** — email + password; TV OSK + **Type from your phone** (Companion text).
2. **Preferences** (TV-023 / US-09) — UI language (EN / ES / zh-CN / FR), country from MVP list (`DO`, `FR`, `ES`, `CN`, `US`, `GB`, `JP`, `BR`, `CA`, `MX`), default audio language, subtitles **Off**, autoplay next **Off**, profile name; persists via `GET/POST/PATCH /profiles` (BE-035). Applies locale locally for subsequent screens.
3. **Add source** — M3U HTTPS URL or Xtream credentials via OSK / Companion; **Validate** calls create + `POST /sources/{id}/test` (TV-024). Failures stay on the form with input preserved.
4. **Validation result** — success confirmation after a passed test.
5. **Continue later** — leave and return to login.

Global **Continue later** control on every step header. Brand lockup + overscan padding.
