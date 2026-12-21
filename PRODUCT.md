# ReMusic — Product Truth

ReMusic is a local-first mobile app that helps people clean out forgotten songs
from their music library and discover new favourites from the music they
actually keep. Its core loop is a binary swipe: **keep** the song or **clear**
it. There is no skip.

## Who it is for

People with years of saved music: old downloads, once-loved albums and impulse
saves they no longer play. They want the relief of a cleaner library without
losing the music they still care about, and they want discovery that reflects
their own taste rather than a generic feed.

## What it does

1. **Connect** a music service (Spotify or Apple Music) and optionally Last.fm.
2. **Clear** a prioritised stack of tracks. Each card shows the cover, title,
   artist, play count, age saved, file size, last played and the
   nostalgia/protection state.
3. **Keep or clear** with a swipe, button or haptic decision. Clear moves a
   track into a public "cleaned by ReMusic" playlist on the connected service;
   keep updates the user's taste profile and nostalgia counter.
4. **Ear bath** after every 10 decisions: a short local ambient reset (brown
   noise and soft tones) with an ad option to skip the wait. Premium removes
   ads.
5. **Discover** recommendations scored against the user's evolving taste vector
   (valence, energy, danceability, acousticness), with adjustable weights.
6. **Artist Atlas** visualises artists by acoustic similarity, with the user's
   taste point and a trail.
7. **Your library, your data.** Library, decisions, taste profile and
   protection state live on the device in SQLite. Network calls are limited to
   connected music services and Last.fm.

## Business rules

- Free tier: 300 decisions included.
- Premium: **£5.99 one-time**, unlimited decisions, no subscription.
- Ads appear only around the ear-bath cleanser and are optional.
- A song kept five times within a month is protected for 30 days. The app shows
  the nostalgia count and the days until protection.
- Ear baths are triggered every 10 decisions; the hourly fatigue warning fires
  near 90 decisions in an hour.
- The default stack prioritises forgotten music: older saves with fewer plays
  first. Zero-play tracks are surfaced first.

## Voice

Empowering, grounded, playful, direct, transparent. Examples from the brand doc:
- "You've got 300 decisions. Let's make them count."
- "Your library is clean for now. New songs will appear as you save them."
- "Time for an ear bath. Let your ears reset."
- "You've protected this song. It'll take a break for 30 days."

Do not moralise about downloads, do not call the user lazy, and do not promise
data outcomes the app has not earned.

## Brand commitments (pinned)

- Name: **ReMusic**.
- Logo: three inward-facing eighth notes arranged as a recycling triangle.
- Light accent: **#A51C3E** crimson.
- Dark accent: **#2AC8D6** cyan.
- Light supporting palette: dark walnut `#582F0E`, camel `#A68A64`, khaki
  `#B6AD90`, dry sage `#C2C5AA`, pastel green `#A4AC86`, dusty olive `#656D4A`,
  ebony `#414833`, charcoal `#333D29`.
- Dark supporting palette: dark purple `#3A2B43`, muted purple `#574A63`, ashy
  purple `#6A687A`, rosy granite `#84828F`, muted blue-grey `#9FAEBE`, blue
  slate `#536271`, charcoal blue `#3E4C5E`, deep space blue `#2C3D55`.
- Display face: **Monomakh**. The revamp adds Inter for body/UI legibility.
- Platforms: iOS 15+, Android 5+. Portrait-first.
- Privacy policy: https://oldpengwin.github.io/remusic-privacy

## What this revamp is not

- It is not a Spotify clone or a visual analytics dashboard.
- It does not add accounts, cloud sync, subscriptions or social features.
- It does not change the core binary keep/clear contract.
