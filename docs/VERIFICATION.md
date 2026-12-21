# Verification record

Run on 21 December 2026 on the Windows build host.

## Local checks

| check | command | result |
|---|---|---|
| static analysis | `flutter analyze --no-fatal-infos` | **No issues found** |
| unit + widget suite | `flutter test --reporter compact` | **62 passed** |
| Swift syntax — app delegate | `swiftc -parse ios/Runner/AppDelegate.swift` | **exit 0** |
| Swift syntax — MusicKit bridge | `swiftc -parse ios/Runner/MusicKitBridge.swift` | **exit 0** |
| 1024 px app icon | Pillow inspection | RGB, no alpha channel |
| web preview build | `flutter build web --release` | **Built build/web** (used only as a design preview; the `web/` scaffold was removed before shipping) |

What the suite covers:

- all 36 UI Moments build, respond to a tap, expose a button label, and remain
  operable with reduced motion;
- dormancy rank, display index and the single 300-decision gate, including the
  shipped `SessionState.free_tier_exhausted` boundary;
- sync merge keeps local decisions, protection, deleted state, optional cached
  artwork/identifiers, and monotonic lifetime play history;
- a failed Spotify page aborts the library sync instead of returning a partial
  library;
- Spotify PKCE survives a cold start, the callback consumes and validates the
  state/verifier, and the token exchange persists the new tokens;
- single-flight IAP restore resolves correctly when the store reports a
  transaction while `restorePurchases()` is still awaiting, and when two restore
  taps overlap;
- every new screen renders at 390×844 with seeded data and no overflow;
- the SQLite schema, DAO ordering and decision persistence paths.

## Rattle verdict

**UNVERIFIED (Rattle toolchain absent).** The crate in `rattle/remusic_core` was
authored as the design reference, but this Windows host has no `rattle` or
`bazel` toolchain and its WSL disk is unavailable. The crate was inspected and
the Dart ports at `lib/core/motion/ui_moment.dart`,
`lib/core/utils/dormancy_formula.dart` and
`lib/core/utils/priority_formula.dart` are covered by tests. No proof claim is
made.

## Distribution

- App Store Connect API authentication succeeds, but `GET /v1/apps` returns
  `403 FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED` — "A required agreement
  is missing or has expired." The account holder must accept the outstanding
  App Store Connect agreement before the API key can manage the app or upload a
  build.
- Codemagic receives GitHub push and pull-request webhooks (GitHub records
  HTTP 202 deliveries), but this session has no Codemagic API token and the
  Codemagic web app requires an authenticated login that was not available.
  Build/log inspection and TestFlight upload therefore cannot be verified from
  this machine.
- TestFlight delivery: **BLOCKED** by the missing App Store Connect agreement,
  not PASS. The intended tester address is `ayaz10@icloud.com`.

## Pull request

https://github.com/oldpengwin/remusic/pull/1
