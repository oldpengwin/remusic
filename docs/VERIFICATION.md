# Verification record

Run on 21–24 December 2026 on the Windows build host.

## Local checks

| check | command | result |
|---|---|---|
| static analysis | `flutter analyze --no-fatal-infos` | **No issues found** |
| unit + widget suite | `flutter test --reporter compact` | **133 passed** |
| iOS simulator launch and library open | `flutter build ios --simulator --debug`; `xcrun simctl launch`; assert the process stays alive and its log contains `[startup] library ready` | **required before archive; both the launch crash and the boot-retry screen were reproduced in the Simulator** |
| scene delegate | `flutter test test/config/ios_orientation_test.dart` | **uses the framework `FlutterSceneDelegate`; no custom scene class** |
| tablet and split-view layouts | `flutter test test/widget/screens_smoke_test.dart` | **all pages at 320, 507, 744, 834, 1024, 1194 and 1366 logical px; 1.3× text; no overflow** |
| iPad orientation declaration | `flutter test test/config/ios_orientation_test.dart` | **all four iPad multitasking orientations present** |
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
- every screen renders at 390×844 with seeded data and no overflow;
- every screen renders at 320, 507, 744, 834, 1024, 1194 and 1366 logical
  widths with the iOS safe area applied, plus a 1.3× text pass at 834;
- Discover reflows to two panes on a tablet and stacks again at 507; onboarding
  moves its steps beside the story; Connect pairs the two music services;
  Swipe moves the session counter beside the sleeve; You moves its doors beside
  the logbook;
- the tablet tab dock is capped at 560 logical px and centred;
- the iPad bundle declares all four multitasking orientations;
- the SQLite schema, DAO ordering and decision persistence paths;
- listening-history mix queries (played, dormant, recent, fresh, kept and year
  rows), plus the merged-Apple-row idempotency guard and the MusicKit artwork
  fallback;
- the Discover Mixes shelf and its History Shuffle fixture;
- merged downloaded Apple rows stay eligible for the local player, while pure
  MusicKit rows stay on the streaming path;
- the duration bar updates and scrubs, and dragging it does not swipe the
  sleeve; a warming Clear screen is shown while the first account pages load;
- the Connect gate still blocks with no cache and opens once the first songs
  land;
- cold-launch routing sends a connected service or cached library straight to
  Clear and leaves a genuinely fresh install at onboarding;
- the ear-bath asset shipped in the bundle is a real 60-second MP3 payload;
- Last.fm verification classifies a valid user/key, error 10 (bad key),
  errors 6/7 (username), suspended keys and malformed entry, and the setup
  widget shows the verified username before linking ends;
- a service disconnect opens a confirmation dialog, and a disconnected service
  card reads Connect and is tappable;
- a cold first artwork lookup and a cold first preview that fail once are both
  retried, so the entry card does not remain the only blank/silent card;
- a background stack refresh never re-appends a decided kept song and is O(N)
  rather than O(N²);
- the expensive full library walk is skipped inside a 15-minute cooldown while
  the first saved page still runs, and explicit reconnect/retry forces it.
- Local library benchmark on 3,000 songs (sqflite_common_ffi): upsert_all
  unchanged at ~300ms, fetch_swipe_stack 27→25ms, sort init 28→21ms, stack
  refresh 75→22ms. The O(N²) membership check and the decided-row re-append
  are gone; the network full walk remains the dominant cost.
- The You tab no longer carries a second Settings door; Clear, Discover and
  You all put the gear in the top-right.
- Last.fm verification pings `library.getartists` (documented lowercase
  method, expected `artists` content) before falling back to `user.getinfo`;
  invalid key, missing user, suspended key, empty library and unexpected
  payloads are covered. A late Connect restore cannot overwrite a completed
  Last.fm link or disconnect, and a malformed response releases the saving
  state with a fixed error.

## Distribution

- App Store Connect app `6850462641` exists for bundle `com.remusic.music`. The
  current team API key reaches it. The earlier 403 belonged to the old ReMusic
  team key and is no longer the blocker.
- The first full iOS build (workflow run `50965846484`) compiled, archived,
  exported and signed. Altool delivered it, but the service rejected the bundle
  for iPad multitasking orientation support; the workflow's upload step
  incorrectly reported success. No build reached TestFlight.
- The upload step now treats altool's "Failed to upload package" and validation
  messages as failures. The iPad orientation list now includes all four
  orientations. A new macOS build is required to upload the corrected IPA.
- Tester `ayaz10@icloud.com` is in both the internal and external TestFlight
  groups. The internal invite API always returned 201 but never sent an email
  (Apple's new-account TestFlight fault). The external beta review was approved
  on 23 December, which makes the public link
  `https://testflight.apple.com/join/EgeGG3sj` the working install path.
- Build `51150562695` reached the phone and crashed at launch in UIKit's
  `_UIApplicationMainPreparations`. The simulator reproduced the abort and
  logged its cause: `Unable to instantiate the UIApplication subclass instance.
  No class named FlutterApplication is loaded.` `Info.plist` still named the
  removed `FlutterApplication` as `NSPrincipalClass`. That key is gone, so
  UIApplication is used; the UIScene manifest points at the framework
  `FlutterSceneDelegate`. The simulator launch gate runs before every archive
  and now blocks the upload when the app does not stay alive.
- The workflow builds, gates and uploads automatically on every push to `main`
  that touches app code, so subsequent fixes do not wait for a manual dispatch.
- Build `51445874227` fixed the launch crash; the process stayed alive, but the
  phone then showed the library retry screen. The Simulator reproduced the
  second failure in `DatabaseHelper._on_open`:
  `DatabaseException(Error Domain=SqfliteDarwinDatabase Code=0 "not an error")
  sql 'PRAGMA journal_mode=WAL;'`. `PRAGMA journal_mode` returns a result row,
  and sqflite_darwin reports a result-returning `execute` as an error. The WAL
  pragma was removed; the app uses a single connection, so the default rollback
  journal is sufficient.
- Build `51475467386` is the shipped library fix. The Simulator gate now requires
  the `[startup] library ready` marker as well as a live process, and it passed
  before the archive. App Store Connect reports the build `VALID`, beta review
  `APPROVED`, both TestFlight groups `IN_BETA_TESTING`, `autoNotifyEnabled` true,
  and the tester `INSTALLED` in both groups.
- After `51475467386` the app opened, but the user reported the library did not
  sync. The reported screen showed the connect page with no service connected.
  `app_links`' iOS setup requires the app to forward the initial scene URL on a
  cold start, and Flutter's default deep linking must be off. Build
  `51589326828` adds a custom `SceneDelegate` that forwards the initial URL to
  `AppLinks`, sets `FlutterDeepLinkingEnabled` to false, and migrates the Spotify
  playlist writes to the February 2026 endpoints (`/me/playlists` and
  `/playlists/{id}/items`). The onboarding logo is now concentric with its orbit
  ring; a widget test compares their centres. The Simulator gate passed
  (`ReMusic launched, stayed running and opened its library`), the upload
  succeeded, and App Store Connect reports the build `VALID`, beta review
  `APPROVED`, both groups `IN_BETA_TESTING`, `autoNotifyEnabled` true.
- On 24 December the user sent a recording of SongSweep (the competitor) and
  one of ReMusic. The ReMusic recording showed the Motion Lab, a Clear card
  whose album-cover slot was empty on the downloaded Apple Music path, and a
  continuous full-screen custom-paint backdrop with decorative loop glyphs.
- Build `51614725891` is the redesign. The new `Library` tab is the home:
  Today's album-art collage, Years, Recently Added and the library counters.
  The app opens there from onboarding and from a saved library. The Motion Lab
  screen, its Settings/Your entries and its route are removed; `flutter_animate`
  and the unused utility/codegen packages are gone; the decorative loop glyphs
  and the full-screen animated backdrop are gone; the tab-bar backdrop blur and
  the artist-atlas pulse are gone. The 36-glyph vector painter remains as the
  internal icon implementation used by the few remaining toggles, but its
  catalog screen no longer ships.
- Downloaded Apple Music tracks now store `mpmedia://<persistentID>` instead of
  no artwork URL. `MusicKitBridge.fetchArtwork` resolves the image for the
  visible tile; local mapping happens off the main thread and only visible
  covers decode. `ArtworkImage` handles both local and network covers; the
  Clear card and Library tiles share one static placeholder. The Clear card
  now shows the cover on the front of the tile.
- Startup and sync are cached-first. `sync_library` falls back to local Apple
  Music downloads before failing, no longer throws when one of two sources
  succeeds, and offline with a local library uses it. The onboarding view model
  adopts an existing MusicKit grant and skips onboarding when songs are already
  saved; the connect screen can open the saved library even when a refresh
  failed; a first sync from onboarding opens the Library directly. A background
  bootstrapper refreshes connected services after the first frame. The 28MB
  acoustic database is copied after the first frame and opened lazily; session
  state is one query, the decision-resume check is one set query instead of an
  N+1, and a refresh merges the current song so its new cover appears without a
  relaunch. Build `51614725891` passed 96 tests, analyzer clean, and the
  Simulator gate; App Store Connect reports it `VALID`, beta review `APPROVED`,
  both groups `IN_BETA_TESTING`, `autoNotifyEnabled` true. Its What to Test
  localisation was set on the build.
- Follow-up commit `cdd0a83` (run `51616787515`) adds the keychain-resilient
  Library home and its test. The run passed the full suite and the Simulator
  gate and uploaded successfully (delivery UUID
  `0ea67ccc-16f3-418d-b4c4-7dcf06a1ceeb`), but Apple had still not returned the
  build to the App Store Connect build list when the 30-minute processing wait
  expired, so the assign and beta-review steps did not run. It remained in Apple
  processing; the installable update is `51614725891`. The final tree has 97
  tests and an analyzer-clean checkout.
- `tools/assign_build.py` now PATCHes an existing
  `betaBuildLocalizations` record instead of POSTing a duplicate. TestFlight
  creates that record during processing, so the old POST returned 409 and
  silently left every build without a What to Test note. The fix was verified
  against `51614725891` and pushed with `[skip ci]` so the release-note fix did
  not spend another iOS build.
- The user rejected the Library home as a one-for-one competitor copy and asked
  for the old ReMusic shell back, lighter motion, the dynamic strands, and
  auto-playing sleeve previews. Commit `b1a9897` removes the Library screen,
  tab, route and its Library-only queries; restores the Clear/Discover/You dock
  and the landing path; and brings back the motion signature at a slower weight:
  three 26-second backdrop strands, the onboarding hero orbit, the Connect
  constellation, the Discover taste ring and atlas breath, and the ear-bath
  orbit/twist. Motion Lab remains deleted, the functional loaders remain, and
  the frosted three-tab dock is back. The backdrop painter now repaints from the
  clock instead of rebuilding a widget tree, and the Discover layout is computed
  once per build rather than once per frame.
- Commit `f4723ae` adds the sleeve autoplay. The Clear screen starts the current
  song after a 250ms appearance delay, keyed to the song and audio source, and
  starts again for the next card after a swipe. A manual pause survives a
  settings round trip. The Clear provider stops audio when the page is disposed
  and the app pauses; the Settings Auto-play switch updates a live Clear
  provider. Network previews use the existing 30-second preview URL; downloaded
  Apple Music items with `mpmedia://` art use
  `MPMusicPlayerController` via `playLocal`, with native stop/pause/resume and a
  30-second cap. The sleeve now shows a compact waveform while playing and
  drives its play icon from the shared active-preview notifier. Previews switch
  the audio session to playback with ducking and restore the ambient mixing
  session after; the ear bath keeps its ambient session. The waveform painter
  is shared and repaints from its clock without rebuilding the widget tree.
- Build `51635622871` is the shipped revision containing the restored shell and
  autoplay. The 101-test suite passed, the analyzer was clean, and the Simulator
  gate passed; the archive, export and TestFlight upload succeeded, and the run
  assigned both groups, wrote the new What to Test, and submitted beta review.
  App Store Connect reports the build `VALID`, beta review `APPROVED`, both
  groups `IN_BETA_TESTING`, `autoNotifyEnabled` true, and the tester-facing
  What to Test note set. It supersedes `51614725891`.
- Build `51651822128` (App Store Connect build
  `0f92a392-74b0-46d8-bad9-6fb564a03541`) is the shipped revision for the
  linked-account covers, MusicKit playback, offline-fallback semantics and
  history Mixes. It passed the 104-test suite, the analyzer, both simulator and
  unsigned-release builds, the serial archive, export, upload, assignment and
  beta review. App Store Connect reports `VALID`, both groups
  `IN_BETA_TESTING`, beta review `APPROVED`, `autoNotifyEnabled` true and the
  new What to Test note. It supersedes `51635622871`.
  The root cause of the reported "no cover / no preview" was the old Offline
  Mode: while on, it skipped both connected-account syncs and only read local
  Apple Music. The setting is now Offline fallback and only applies without a
  connection. Covers resolve from MusicKit/Spotify artwork with a title+artist
  MusicKit catalog fallback, and playback uses the linked MusicKit account via
  `ApplicationMusicPlayer`, with preview and downloaded-media fallbacks.
  Discover now generates History Shuffle, Dormant, On Repeat, Recently Played,
  Fresh Press, Nostalgia and year mixes, each with a playable auto-advancing
  sheet.
  What the user saw in the preview screenshot was a synthetic test cover, not
  device artwork; the old device build showed the static placeholder because
  the account sync had been skipped. The orbit fallback remains for tracks whose
  art cannot resolve even through the catalog.
- Build `51746856249` (App Store Connect build
  `73b3ac59-6652-43b8-9fdd-d0f01acdb6b0`) is the shipped revision for full
  playback, seek bars and first-songs early loading. It passed the 107-test
  suite, the analyzer, the simulator gate on the preceding attempt of the same
  app commit, the release build, archive and export; the final manual dispatch
  skipped only the already-passed simulator step before upload, assignment and
  beta review. App Store Connect reports `VALID`, both groups
  `IN_BETA_TESTING`, beta review `APPROVED`, `autoNotifyEnabled` true and the
  new What to Test note.
  The sleeve and Mix sheet now expose MusicKit/local playhead state and a
  draggable seek bar; MusicKit and downloaded copies play full tracks instead of
  the old 30-second app timer, and Mixes advance on track completion. A Spotify
  30-second preview remains only where no full source plays.
  First Apple/Spotify library pages upsert and bump the revision immediately,
  Connect unlocks as soon as those songs exist, and Clear shows a warming loader
  instead of claiming an empty library while the full sync continues.
  Release path notes: `macos-15` runner acquisition failed repeatedly, so the
  build moved to `macos-15-intel`. That image's `brew install openssl@3` then
  blocked the signing step; the workflow now uses an installed Homebrew OpenSSL
  3 or macOS OpenSSL, no brew install. A unique concurrency group per run stops
  a canceled/stuck runner from blocking the next build, and the job timeout is
  180 minutes; the manual dispatch input `skip_simulator` is only used after
  the same app commit has passed the simulator gate.
- Build `51807679341` (App Store Connect build
  `22789c7c-24f1-4cbd-982d-74d44ed7d090`) is the shipped revision for cold
  launch, auto-play, the audible ear bath, verified Last.fm linking and
  recoverable service connections. The same app commit `9e245d4` passed the
  121-test suite, analyzer and simulator launch gate on run `51799709280`; the
  final dispatch skipped only that already-passed simulator step, then passed
  release, archive, export, upload, tester assignment and beta submission.
  App Store Connect reports `VALID`, both groups `IN_BETA_TESTING`, beta review
  `APPROVED`, `autoNotifyEnabled` true and the new What to Test note. This
  supersedes `51746856249`.
  Cold launch now goes directly to Clear with no onboarding loader; the ambient
  session is configured before the first frame and audio-session changes are
  serialised, so the first preview cannot be switched back to ambient. The ear
  bath now uses the foreground playback route and the bundled 60-second MP3
  asset (verified by a bundled-asset test). Last.fm checks the key and username
  against `user.getInfo` before storing them, shows which half failed, and
  displays the canonical username in the setup flow, Connect and Settings.
  Disconnects require confirmation, disconnected service cards read Connect,
  Connect refreshes a stale connection state when opened, and an explicit Apple
  Music disconnect is no longer undone by the MusicKit adoption probe.
- Build `51816296133` (App Store Connect build
  `17abcf87-0887-4223-8fba-7ddba68c68ea`) is the first-card cold-start fix. The
  first sleeve's cover, MusicKit catalog lookup, playback and auto-play are now
  retried when the very first request fails while later cards succeed; network
  covers retry with a fresh cache key, the native catalog search and play are
  retried in Swift, MusicKit status is warmed before the first frame, and a
  failed first auto-play has a bounded retry that still respects a manual
  pause. The 123-test suite includes first-artwork and first-preview fail-once
  regressions. This commit passed the full simulator launch gate (not skipped);
  the workflow now shuts the simulator down before the release build, and the
  whole run completed in 40m44s. App Store Connect reports `VALID`, both groups
  `IN_BETA_TESTING`, beta review `APPROVED`, and `autoNotifyEnabled` true.
- Build `51823739171` (App Store Connect build
  `1bfacae3-1c40-4f26-9e41-9eca51ce530f`) is the loading performance pass. The
  full library walk is skipped inside a 15-minute cooldown (the newest saved
  page still runs every launch; Connect/reconnect and retries force it), the
  swipe stack refresh is O(N) and no longer re-appends decided rows, revision
  bursts and library syncs are coalesced, and MusicKit warmup, audio-session
  setup, the 28MB acoustic copy/feature prefetch, StoreKit and the ad SDK are
  off the first-card path. The 128-test suite passed, the simulator gate ran
  and passed, and release/archive/export/upload plus assignment and beta
  submission completed in 40m40s. App Store Connect reports `VALID`, both
  groups `IN_BETA_TESTING`, beta review `APPROVED`, and `autoNotifyEnabled`
  true.
- Build `52040500910` (App Store Connect build
  `c45ced6b-1323-4868-8947-eefdd17f1304`) removes the duplicate Settings door
  from the You tab and makes the top-right action a gear on Clear, Discover and
  You. Last.fm linking now pings the account's own library
  (`library.getartists`, documented lowercase request) and accepts expected
  `artists` content, even for an empty library, before falling back to
  `user.getinfo`; key/user errors, suspended keys and unexpected payloads are
  distinguished, a malformed response always releases the saving state, and a
  late Connect restore can no longer overwrite a completed link or disconnect.
  The 133-test suite passed, the simulator gate ran and passed, and release,
  archive, export, upload, assignment and beta submission completed in 32m24s.
  App Store Connect reports `VALID`, both groups `IN_BETA_TESTING`, beta review
  `APPROVED`, and `autoNotifyEnabled` true.
- Codemagic is no longer part of the release path; its automatic triggers are
  disabled.

## Pull request

https://github.com/oldpengwin/remusic/pull/1
