# ReMusic

Rejuvenate your music palette. Clean out the forgotten, rediscover what you love.

---

## Tech Stack

- **Flutter 3.22** — single codebase, iOS + Android
- **Riverpod 2** — state management
- **SQLite (sqflite)** — local persistence
- **flutter_secure_storage** — Keychain / Android Keystore
- **StoreKit 2 / Google Play Billing** — one-time IAP
- **AdMob** — interstitial ads (cleanser skip)
- **just_audio** — preview playback + ear bath ambient
- **Spotify Web API + Apple MusicKit** — library sync
- **Last.fm API** — discovery recommendations
- **Musicae/Apify** — audio feature scraping
- **Codemagic** — CI/CD, both stores

---

## Prerequisites

Before your first build, complete every item in this section. Nothing will compile or run correctly until all of these are done.

### 1. Accounts to create

| Service | URL | Cost | Notes |
|---|---|---|---|
| Apple Developer Program | developer.apple.com | £99/yr | Required for iOS builds |
| Google Play Console | play.google.com/console | $25 one-time | Required for Android |
| Spotify Developer | developer.spotify.com | Free | Get Client ID |
| AdMob | admob.google.com | Free | Get App IDs + unit IDs |
| Apify | apify.com | Free tier | Get API token |
| Codemagic | codemagic.io | Free tier | CI/CD |

### 2. Flutter environment

```bash
# Install Flutter for Windows (or Mac/Linux)
# https://docs.flutter.dev/get-started/install

flutter --version   # must be >= 3.22.0
flutter doctor      # fix any issues shown

# Install build_runner globally
dart pub global activate build_runner
```

### 3. Drop in the assets

These four files are referenced in `pubspec.yaml` but not included in the repo. Add them before running:

```
assets/fonts/monomakh_regular.ttf     ← from fonts.google.com/specimen/Monomakh
assets/images/logo_light.png          ← your light mode logo (any size, square)
assets/images/logo_dark.png           ← your dark mode logo (any size, square)
assets/audio/ear_bath_ambient.mp3     ← ~2MB, brown noise + rain, 60s minimum
```

For `acoustic_brainz_subset.db` — this is a pre-built SQLite file from the AcousticBrainz dataset. For v1 launch, create an empty SQLite database with the correct schema and ship it as the asset. The app falls back to the Musicae API for all cache misses.

Minimum `acoustic_brainz_subset.db` schema:
```sql
CREATE TABLE spotify_to_mbid (
  spotify_id TEXT PRIMARY KEY,
  mbid       TEXT NOT NULL
);
CREATE TABLE acousticbrainz (
  mbid         TEXT PRIMARY KEY,
  valence      REAL,
  energy       REAL,
  danceability REAL,
  acousticness REAL,
  bpm          REAL,
  key          INTEGER
);
```

### 4. Replace placeholder values

Search the codebase for every `YOUR_` prefix and replace:

| File | Placeholder | Replace with |
|---|---|---|
| `lib/data/remote/spotify_api_service.dart` | `YOUR_SPOTIFY_CLIENT_ID` | Spotify Developer dashboard → Client ID |
| `lib/data/remote/musicae_api_service.dart` | `YOUR_APIFY_TOKEN` | Apify → Settings → Integrations → API token |
| `ios/Runner/Info.plist` | `ca-app-pub-3940256099942544~1458002511` | Your real AdMob iOS App ID |
| `android/app/src/main/AndroidManifest.xml` | `ca-app-pub-3940256099942544~3347511713` | Your real AdMob Android App ID |
| `lib/services/ad_service.dart` | `ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY` | Your real AdMob iOS interstitial unit ID |
| `lib/services/ad_service.dart` | `ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ` | Your real AdMob Android interstitial unit ID |
| `codemagic.yaml` | `YOUR_APP_STORE_APP_ID` | App Store Connect → App → General → Apple ID |
| `codemagic.yaml` | `your@email.com` | Your email address |

### 5. Add the crypto package (required — PKCE + Last.fm signature)

Add to `pubspec.yaml` dependencies:
```yaml
crypto: ^3.0.3
```

Then in `lib/data/remote/spotify_api_service.dart`, replace the `_generate_code_challenge` placeholder body with:
```dart
import 'package:crypto/crypto.dart';
// inside _generate_code_challenge:
final digest = sha256.convert(utf8.encode(verifier));
return base64UrlEncode(digest.bytes).replaceAll('=', '');
```

### 6. App Store Connect setup

1. Create app with Bundle ID `com.remusic.app`
2. Create IAP product:
   - Type: Non-Consumable
   - Product ID: `com.remusic.app.unlimited`
   - Price: £5.99 (Tier 5 or equivalent)
3. Request MusicKit capability (Certificates, IDs & Profiles → Capabilities)
4. Add Privacy Nutrition Label — declare IDFA for advertising only, nothing else
5. Create App Store Connect API key (Users & Access → Keys) — needed for Codemagic

### 7. Swift MusicKit bridge

Copy the Swift implementation from the comment block at the bottom of `lib/data/remote/apple_music_service.dart` into a new file: `ios/Runner/MusicKitBridge.swift`

Then register it in `ios/Runner/AppDelegate.swift`:
```swift
import Flutter
import UIKit

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    // Register MusicKit bridge
    let controller = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(
      name: "com.remusic.app/musickit",
      binaryMessenger: controller.binaryMessenger
    )
    // MusicKitBridge handles all calls
    _ = MusicKitBridge()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

### 8. Android keystore

Generate an upload keystore for Google Play:
```bash
keytool -genkey -v \
  -keystore android/app/remusic_upload_key.jks \
  -alias upload \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

Create `android/key.properties` (never commit this file):
```
storePassword=your_keystore_password
keyPassword=your_key_password
keyAlias=upload
storeFile=remusic_upload_key.jks
```

Add `android/key.properties` and `android/app/*.jks` to `.gitignore`.

### 9. Privacy policy

Host your privacy policy before submitting to the App Store. The easiest method:

1. Create a GitHub repository called `remusic-privacy`
2. Create `index.html` with the privacy policy content from `AppStrings.privacy_*` constants
3. Enable GitHub Pages on the repo
4. Your policy URL: `https://yourusername.github.io/remusic-privacy`
5. Add this URL in App Store Connect → App Privacy

---

## First build

```bash
# 1. Install dependencies
flutter pub get

# 2. Generate code (Riverpod providers, JSON serialisation)
flutter pub run build_runner build --delete-conflicting-outputs

# 3. Generate OSS NOTICES file (MIT/BSD compliance)
flutter pub run oss_licenses

# 4. Run tests
flutter test

# 5. Android debug build (no Mac needed)
flutter build apk --debug
flutter install   # installs to connected Android device

# 6. iOS — push to GitHub, Codemagic builds it
git add .
git commit -m "Initial build"
git push origin main
# Codemagic picks up the push, builds the IPA, uploads to TestFlight
```

---

## Codemagic setup

1. Sign up at codemagic.io, connect your GitHub repo
2. Add environment variable groups in Codemagic dashboard:

**Group: `app_store_credentials`**
- `APP_STORE_CONNECT_PRIVATE_KEY` — contents of your .p8 API key file
- `APP_STORE_CONNECT_KEY_IDENTIFIER` — 10-character key ID
- `APP_STORE_CONNECT_ISSUER_ID` — UUID from App Store Connect

**Group: `ios_signing`**
- `CM_CERTIFICATE` — base64-encoded .p12 distribution certificate
- `CM_CERTIFICATE_PASSWORD` — .p12 password
- `CM_PROVISIONING_PROFILE` — base64-encoded .mobileprovision

**Group: `google_play_credentials`**
- `GCLOUD_SERVICE_ACCOUNT_CREDENTIALS` — JSON service account key

**Group: `android_signing`**
- `CM_KEYSTORE` — base64-encoded .jks file (`base64 -i remusic_upload_key.jks`)
- `CM_KEYSTORE_PASSWORD` — keystore password
- `CM_KEY_ALIAS` — `upload`
- `CM_KEY_PASSWORD` — key password

---

## Submission sequence

### iOS — App Store

1. Codemagic builds and uploads to TestFlight automatically on push to `main`
2. TestFlight review: 1–2 days (internal testers available immediately)
3. Test the full flow on your iPhone:
   - Connect Spotify → swipe 10 songs → cleanser → ad (ATT prompt fires) → swipe to 300 → paywall → IAP → premium confirmation
4. When stable, set `submit_to_app_store: true` in `codemagic.yaml` or submit manually via App Store Connect
5. App Store review: 2–3 days. Common first-rejection reasons:
   - IAP must work end-to-end in the submitted build
   - ATT prompt must appear before the first ad, not on launch
   - Reviewer needs to be able to test without a real Spotify account — add a demo mode or test credentials in the review notes

### Android — Google Play

1. Codemagic builds `.aab` and uploads to the internal track
2. Test on a physical Android device via the internal track
3. Promote: internal → closed testing (alpha) → open testing (beta) → production
4. Android review: 1–3 days, less strict than Apple

---

## Architecture overview

```
lib/
├── core/           Constants, theme, router, utilities
├── data/           Models, local DAOs, remote API services, secure storage
├── domain/         Repositories (single source of truth), domain services
├── features/       One folder per screen — screen + view model + widgets
├── services/       App-level services (IAP, ATT, AdMob, notifications)
└── shared/         Reusable widgets used across multiple features
```

**Data flow:**
```
Screen → watches Riverpod provider
Provider → holds ViewModel (AsyncNotifier / Notifier)
ViewModel → calls Repository
Repository → calls DAO (local) or API Service (remote)
DAO → SQLite via DatabaseHelper
API Service → HTTP via Dio → Keychain for tokens
```

**Decision flow:**
```
User swipes → SwipeScreen → SwipeViewModel.on_delete() / on_keep()
→ PrioritySortService.process_delete() / process_keep()
  → DecisionDao.insert()           (record decision)
  → SongDao.mark_deleted()         (update song state)
  → DecisionDao.save_session_state() (persist counters)
→ TasteEngineService.on_keep()     (update EMA taste vector)
→ SongRepository.delete_song()     (add to playlist — async)
→ SwipeResult returned to screen   (triggers cleanser/paywall if needed)
```

---

## Key constants (all in one place)

All tunable values live in `lib/core/constants/app_dimensions.dart`:

| Constant | Value | Description |
|---|---|---|
| `swipe_threshold` | 100px | Drag distance to commit a swipe |
| `minute_toast_ms` | 30,000ms | Still-deciding toast delay |
| `cleanser_duration_s` | 60s | Ear bath countdown |
| `ad_skip_delay_s` | 5s | Seconds before ad skip button activates |
| `songs_per_session` | 10 | Songs before cleanser triggers |
| `nostalgia_protect_cap` | 5 | Keeps before song is protected |
| `protect_duration_days` | 30 | Protection window in days |
| `free_tier_limit` | 300 | Decisions before paywall |
| `max_songs_per_hour` | 100 | Fatigue warning threshold |

All user-facing strings live in `lib/core/constants/app_strings.dart`.
All colours live in `lib/core/constants/app_colors.dart`.
Never hardcode any of these values elsewhere.

---

## Pre-submission checklist

- [ ] All `YOUR_` placeholders replaced
- [ ] `crypto: ^3.0.3` added to pubspec.yaml, PKCE SHA-256 implemented
- [ ] `monomakh_regular.ttf` in `assets/fonts/`
- [ ] `logo_light.png` + `logo_dark.png` in `assets/images/`
- [ ] `ear_bath_ambient.mp3` in `assets/audio/`
- [ ] `acoustic_brainz_subset.db` in `assets/data/`
- [ ] MusicKitBridge.swift added to `ios/Runner/`
- [ ] AppDelegate.swift updated to register MusicKit bridge
- [ ] IAP product created in App Store Connect (`com.remusic.app.unlimited`)
- [ ] MusicKit entitlement requested in App Store Connect
- [ ] AdMob app IDs + interstitial unit IDs replaced (both platforms)
- [ ] Real AdMob App ID in `Info.plist` + `AndroidManifest.xml`
- [ ] Keystore generated and `android/key.properties` created
- [ ] Privacy policy hosted at GitHub Pages
- [ ] Privacy policy URL added in App Store Connect
- [ ] App Store Connect: Privacy Nutrition Label filled in
- [ ] App Store Connect: age rating set to 4+
- [ ] App Store Connect: category set to Music
- [ ] App icon exported at 1024×1024, no alpha channel, no rounded corners
- [ ] Screenshots prepared: 6.7" (iPhone 15 Pro Max), 5.5" (iPhone 8 Plus)
- [ ] `aps-environment` changed to `production` in Xcode before archive
- [ ] `submit_to_app_store: false` in codemagic.yaml until fully tested
- [ ] `flutter test` passes with zero failures
- [ ] `flutter analyze` passes with zero errors
- [ ] Full E2E flow tested on physical iPhone: connect → swipe → cleanser → ad → paywall → IAP
- [ ] Restore Purchases tested: buy on one device, restore on same device after reinstall
- [ ] Dark mode tested: all screens, both platforms
- [ ] Offline mode tested: WiFi off, only downloaded songs shown
- [ ] VoiceOver tested: delete/keep buttons announce correctly
- [ ] Google Play internal track tested on physical Android device