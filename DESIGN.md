# ReMusic — Visual and Motion System

**Surface mode:** Operate. The app is used one-handed, in the evening, while
listening on headphones. The user is making quick, consequential choices about
their own library. The interface should feel like a **record shop listening
desk**: tactile sleeves, a logbook of small decisions, warm paper in daylight
and a dark booth at night. It refuses the category default of a Spotify clone
with neon gradients and leaderboard cards.

**Focal moment:** the swipe decision. The sleeve leaves the stack with weight,
the edge glow answers the direction of the gesture, haptics confirm the
threshold, and the next sleeve advances into focus. Every other animation in
the app supports a real control or state change; the 36 UI Moments interactions
are implemented as a reusable vocabulary and surfaced in a Motion Lab for
inspection.

## Direction contract

- **THESIS:** A record-shop listening desk, not a streaming dashboard. Decisions
  feel tactile and consequential, and the numbers read like a private logbook.
- **OWN-WORLD:** Warm paper / dark booth surfaces; crimson in light, cyan in
  dark; Monomakh editorial display with Inter for working UI; drafted circular
  motion motifs, hairline rules, catalogue-number typography, and a persistent
  soundtrack of small interactions (orbit, dash, trace, spring).
- **STORY:** The listener arrives with a cluttered library, understands that
  each card is an old saved track, makes a keep/clear choice, feels the choice
  land, and sees the library become lighter. Discovery follows from what they
  kept, not from a generic feed.
- **FIRST VIEWPORT:** Onboarding: the three-note logo on a large warm-paper or
  dark-ink field, the headline "Give your library a second life.", a short
  promise, the "Start the cleanse" action anchored at the bottom, and a
  breathing orbit/twist motif behind the mark. No carousel cards, no step
  numbers, no hero-metric template.
- **FORM:** Code-led replacement of the incumbent Flutter surface. Direction
  seed: none (pinned by the brand doc and template craft bar).
- **FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance".

## Color

Color strategy: **Restrained** with a single semantic accent per theme, plus
the brand's supporting earth/space tones used for surfaces and data. The accent
does real work: keep/clear feedback, focus, active tab, primary action.

### Light — "paper sleeve"

| token | value | use |
|---|---|---|
| `bg` | `#F3EFE3` | app ground |
| `surface` | `#FBF8EF` | cards, sheet |
| `surfaceAlt` | `#E7E5D5` | wells, inactive tracks |
| `ink` | `#1F241C` | primary text |
| `inkMuted` | `#5F6353` | secondary text (≥4.5:1 on bg) |
| `inkFaint` | `#686B55` | tertiary (4.78:1 on bg) |
| `line` | `#1F241C` at 10% | hairlines |
| `accent` | `#A51C3E` | primary action, clear, focus |
| `accentOn` | `#FFF8F2` | text on accent |
| `sage` | `#656D4A` | keep, positive data |
| `sageSoft` | `#C2C5AA` | quiet positive fill |
| `elevation` | warm black at 12%, y=14, blur=34 | lifted sleeve |

### Dark — "dark booth"

| token | value | use |
|---|---|---|
| `bg` | `#0C1115` | app ground |
| `surface` | `#141B21` | cards, sheet |
| `surfaceAlt` | `#1D272F` | wells, elevated |
| `ink` | `#F1EEE5` | primary text |
| `inkMuted` | `#A3AFB5` | secondary text (≥4.5:1 on bg) |
| `inkFaint` | `#85939A` | tertiary (6.0:1 on bg) |
| `line` | `#F1EEE5` at 9% | hairlines |
| `accent` | `#2AC8D6` | primary action, keep, focus |
| `accentOn` | `#062126` | text on accent |
| `clear` | `#FF7F98` | clear/destructive |
| `purple` | `#574A63` | secondary data / atmosphere |
| `blue` | `#3E4C5E` | data / atlas |
| `elevation` | black at 45%, y=16, blur=40 | lifted sleeve |

No pure white or pure black text behind a gradient. No gradient text. Text on a
colored surface is tinted from that surface, never neutral grey.

## Typography

- **Display:** Monomakh 500 — onboarding headline, page titles, card title,
  large stat numbers. Tight line-height, max 3 lines.
- **UI/body:** Inter 400/500/600/700 — labels, buttons, metadata, long copy.
  Flutter maps weights to loaded static families (Inter_400Regular, etc.) so
  Android never silently falls back.
- Scale (size/line-height): 11/16, 13/18, 15/22, 17/24, 20/28, 24/32, 30/38,
  36/44. Section labels are Inter 600, 11px, 0.8 tracking, uppercase, muted.
- Body measure on wider surfaces: 60–72ch. Never use Monomakh below 15px.

## Spacing and shape

4-point rhythm: 4, 8, 12, 16, 20, 24, 32, 40. Screen gutter 20; card padding 18;
section gap 28; card gap 12. Radii: 10 small, 14 controls, 20 cards, 28 sheets,
999 pills. Minimum touch target 48dp. One solid border everywhere; never a
one-sided accent bar.

## Components

- **Button:** 52dp tall, 14 radius, four variants (primary, tonal, outline,
  danger). Press scale 0.98 with 90ms in / 180ms out, no bouncy overshoot.
- **Sleeve card:** full-bleed art, dark ink panel, title in Monomakh, metadata
  in Inter, subtle drape of the artwork into the panel, 28 radius. The sleeve is
  the hero; metadata never competes with it.
- **Sheet:** 28 top radius, drag handle, 200ms backdrop, spring in (damping 22,
  stiffness 260) and faster close. Escape/backdrop dismiss.
- **Tab bar:** glass dock on iOS only (edge-to-edge on phones, capped at 560dp
  and centred on tablet windows), solid ink surface on Android; 64dp bar,
  40×3 active indicator, 52dp min target. Three tabs: Clear, Discover, You.
- **Stat card:** the number is the hero, the label is small and quiet, the trend
  is a sentence — not a stock icon tile grid. One accent data color per chart.
- **Charts:** drawn in Flutter `CustomPainter`, one hue per series, no 3D, no
  pie charts with more than 3 slices, labeled axes only where needed. Numbers
  are tabular figures. No gradient bars.

## Motion grammar

Motion is feedback and continuity, never scenery. It follows the 36 UI Moments
vocabulary: orbit pairs, switches, like bursts, play/pause, check draws, dash
rings, send/submit, segments, bookmark, search, menu, copy, sliders, dark-mode
morph, wire cube, add-to-cart, follow, pendulum, download, twist lines,
favorites, dot rings, mute, steppers, page dots, star traces, notifications,
refresh, locks, dot grids, add, constellations, pins, thumbs-up and square
traces. Each is a reusable widget with an idle/active state and semantics.

- **Timing ladder:** 70–120ms immediate feedback; 160–220ms routine; 240–360ms
  state change; 380–650ms authored entrance/decision. Exits are faster than
  entrances.
- **Easing:** exponential ease-out `Curves.easeOutCubic` / `easeOutQuart` for
  arrivals; springs only where the object has weight, never by reflex. No
  default elasticOut on every button.
- **Focal swipe:** card follow + rotation, threshold haptic at 100px, red/clear
  and green/keep edge glow driven by drag progress, fly-out 280ms easeOutCubic,
  next card scales from 0.96 to 1.0 with 220ms easeOut.
- **Ambient:** the Twist Lines / Dot Grid texture runs at <= 12fps logical
  motion or only on the first screen; stop under Reduce Motion and when hidden.
- **Reduce Motion:** `MediaQuery.disableAnimations` / platform accessibility
  features: opacity/color meaning is preserved, spatial loops stop, durations
  become 1ms, and state remains explicit.
- **Haptics:** keep/clear on threshold, protection milestone, a 1-minute
  "still deciding" nudge.

## States and edge cases

Every async surface has loading (skeleton or explicit spinner), empty, error
with retry, and offline states. Empty is never disguised as data. The swipe
stack distinguishes: truly clean library, no services connected, sync in
progress and failed sync. The free-tier counter never lets a 301st decision
through silently; it presents the gate and keeps the card. The empty artist
atlas withholds the "you" marker, so the empty-state sentence owns the canvas
until artist nodes exist.

## iPad and large-screen adaptation

ReMusic is the same product on phone and tablet; there is no separate tablet
app and no phone layout merely stretched to fill the screen.

- Breakpoints are window widths, not device models: below 800dp one column;
  800dp and above two panes. The 800dp threshold also reflows iPad Split View
  and Stage Manager windows back to the phone structure.
- `ReMusicPageScaffold` keeps the backdrop full bleed while centring the page
  content at a readable measure: 760dp for settings and connection, 640dp for
  the paywall, 680dp for privacy, 1000dp for the logbook and 1100dp for the
  Motion Lab.
- Swipe moves the sleeve and the session counter/actions into two panes;
  Discover puts taste and sliders beside the atlas and recommendations; You
  puts the logbook summary beside its doors; Onboarding puts the story beside
  the steps and CTA; Connect puts Spotify and Apple Music side by side.
- iPad declares all four multitasking orientations. Safe areas are honoured at
  every size. Every page is laid out at 320, 507, 744, 834, 1024, 1194 and 1366
  logical widths, including both iPad orientations, with an additional 1.3×
  text pass.
- The floating tab dock remains the brand's dock, capped at 560dp and centred
  on tablet windows, above the bottom safe area.

## Accessibility

- All controls expose a semantic label, role and state. Icon-only buttons have
  spoken labels. Chart values are repeated in text.
- 48dp minimum hit targets; the only exception is the 36 motion tiles in the
  Motion Lab, which are still ≥44dp and labelled.
- Body text contrast ≥4.5:1; large text ≥3:1. Focus order follows reading order.
- Reduce Motion is honored. Haptics can be turned off in Settings.
- Copy names the action: "Keep song", "Clear song", "Open Discover", "Send
  invite". Errors name the problem and the recovery.
