# ReMusic

**Clean out the songs you forgot you had. Rediscover what you actually love.**

ReMusic is a Tinder-style music library cleaner for iPhone, iPad and Android. Connect your Spotify or Apple Music, swipe through forgotten tracks, and clear out years of musical clutter — one decision at a time.

---

## What it does

You've got hundreds of songs saved years ago that you'll never listen to again. ReMusic surfaces them using a dormancy ranking that finds the oldest, least-played tracks in your library first, and lets you swipe through them — keep or delete, no skipping.

Every 10 decisions, your ears get a break with an **ear bath** — a short ambient sound cleanser to reset your listening palate, like coffee grounds between perfumes. It stops decision fatigue from making you keep everything.

As you make decisions, ReMusic builds a taste profile from your keeps. The **Discover** tab uses that profile to find music you'll actually want — matched by audio features like energy, danceability, and acousticness, not just what's trending.

---

## Features

- **Swipe to clean** — keep or delete, binary choices only. No skipping, no dithering.
- **Dormancy ranking** — older saves with fewer plays surface first, with a 1–100 dormancy index
- **Nostalgia protection** — songs you keep repeatedly get flagged and protected for 30 days
- **Ear bath cleanser** — ambient sound break every 10 decisions to reset your palette
- **Taste engine** — builds an evolving audio feature profile from your decisions
- **Discovery tab** — recommends new music matched to your taste vector with adjustable sliders
- **Artist atlas** — acoustic-similarity map of your artists, with your taste point and trail
- **Motion system** — all 36 UI Moments interactions from the reference reel, live in Settings → Motion lab
- **Design system** — Monomakh display + Inter UI, separated light and dark palettes, reusable components
- **Cleaned playlist** — deleted songs go to a public "cleaned by ReMusic" playlist for SEO and visibility
- **Offline mode** — works with downloaded tracks when you have no connection
- **Privacy first** — your library, decisions and taste profile stay on this device; no ReMusic account or backend

---

## Pricing

Free to download. 300 decisions included. After that, **£5.99 one-time** for unlimited use — no subscription, no recurring charge, ever.

Ads appear only during the ear bath cleanser as an option to skip the wait. They disappear completely after the one-time purchase.

---

## Platforms

- iOS and iPadOS 15.0+ (full Apple Music library sync requires iOS 16.0+)
- Android 5.0+ (API 21+)

---

## Built with

Flutter · Riverpod · SQLite · Spotify Web API · Apple MusicKit · Last.fm · AcousticBrainz · AdMob · StoreKit 2 · App Store Connect

---

## Verification

The revamp's local checks and external blockers are recorded in
[`docs/VERIFICATION.md`](docs/VERIFICATION.md). At the time of writing:
`flutter analyze` is clean, 62 tests pass, a 1024 px opaque app icon is in
place, and both MusicKit Swift sources parse under `swiftc`.

---

## Privacy

ReMusic has no account system and no backend. Your library, decisions, and taste profile live entirely on your device. Network calls go to your connected music service (Spotify/Apple Music) to read your library and manage playlists, to Last.fm for discovery recommendations, and to Google AdMob for the optional ad-supported ear bath; ad measurement follows your iOS tracking choice. There is no ReMusic server collecting your library.

[Privacy Policy](https://oldpengwin.github.io/remusic-privacy/) · [Support](https://oldpengwin.github.io/remusic-privacy/support.html)

---

*ReMusic is not affiliated with Spotify, Apple Music, or Last.fm.*