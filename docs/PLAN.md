# ReMusic Revamp Plan

**Goal.** Turn the old ReMusic Flutter client into a cohesive, motion-led product at the 8x template's craft bar, implementing all 36 interactions from the referenced X post as reusable controls and shipping a verified TestFlight build.

**Assumptions (the brief is explicit about outcomes; these fill gaps):**
- Keep the existing Flutter application, native bridges, SQLite schema, providers, and purchase/ads plumbing. Do not migrate to React Native: the template is the craft bar, not a request to discard working native integration.
- Keep the brand commitments in `03_projects/3.05_ReMusic`: ReMusic name and logo, light-mode crimson `#A51C3E`, dark-mode cyan `#2AC8D6`, earthy light palette, deep blue/purple dark palette.
- Retain Monomakh for display/editorial voice; add Inter for body/UI legibility, matching the template's type quality without losing the brand face.
- The X post's motion vocabulary is the 36 interactions shown in its UI Moments video. Every one ships as a named widget, and the app exposes them in a Motion Lab plus uses them in real flows.
- Fix defects that block the requested outcomes (broken Spotify interpolation, sync overwriting decisions, uninitialised IAP/ads, empty tests). Do not redesign unrelated domain logic.
- TestFlight is shipped through the repo's existing Codemagic pipeline; GitHub work is done with local git + `gh`, never GitHub Actions.

## Status — 21 December 2026

- Steps 0–8 are complete. Final evidence is in `docs/VERIFICATION.md`:
  `flutter analyze` clean, 62 tests passing, Swift syntax parsed on both
  MusicKit sources, and a 1024 px opaque app icon.
- The Rattle crate covers the 36-moment catalog, free-tier gate, clamps and
  forgotten-library ranking. Verdict: **UNVERIFIED (Rattle toolchain absent)**.
  The glyph's press/active animation state lives in its Flutter animation
  controller; the crate does not claim a motion-state port.
- Step 9: the branch and PR are pushed, and Codemagic receives the GitHub
  webhooks. TestFlight delivery is **BLOCKED**: App Store Connect returns
  `403 FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED` for the API key, so the
  account holder must accept the outstanding agreement. This is recorded as
  BLOCKED, not PASS. The build also cannot be observed from this host because no
  Codemagic API token/login was available.

## Baseline observed before edits

- Repo `oldpengwin/remusic` clean at `55d514c`; `flutter` 3.41.6 at
  `C:\Users\ayaz1\Documents\flutter`; `gh` 2.97.0 authenticated as `oldpengwin`.
- `flutter test` fails to load all 4 test files: "Missing definition of `main`".
- `flutter analyze` reports 0 errors, 23 warnings, 28 deprecations.
- The committed `ios/` tree lacked Runner.xcodeproj, Runner.xcworkspace,
  Assets.xcassets, storyboards, RunnerTests and SceneDelegate; the git-tracked
  `codemagic.yaml` pins Flutter 3.22.0 while the lockfile needs 3.38+.
- Platform scaffolding restored from the local Flutter 3.41.6 skeleton with the
  MusicKit bridge re-attached; bundle id changed to `com.remusic.app`, deployment
  target to 15.0.

## Steps and acceptance checks

0. **Platform setup + recovery point.** Restore missing iOS/web scaffolding,
   reattach MusicKit, correct Flutter version in CI, and capture the baseline.
   Check: `flutter analyze` runs; Xcode project, workspace, storyboards, assets,
   SceneDelegate and MusicKit source all exist; CI YAML uses 3.41.6.
1. **Recovery point + product contracts.** Back up the old local app; write `PRODUCT.md` and `DESIGN.md`; record a baseline of the repo. Check: files exist, baseline commit hash and current test result captured.
2. **Rattle reference crate.** Design the motion state machine, 36-moment catalog, and priority/taste pure behaviour in `rattle/remusic_core/` with `src/*.rt`, `specs/*.antt`, `proofs/*.antt`, `BUILD.bazel`. Check: crate present; verdict recorded as `UNVERIFIED (Rattle toolchain absent)` if Bazel remains unavailable.
3. **Design system.** Replace the ad-hoc theme with semantic light/dark tokens, Inter + Monomakh typography, spacing/radius/motion constants, and restyle shared widgets. Check: `flutter analyze` has no errors; token file compiles; contrast checks pass for primary body/secondary text.
4. **UI Moments library + Motion Lab.** Implement 36 uniquely named interactive widgets (one per interaction), a shared state/controller, reduced-motion support, semantics, and a Motion Lab route. Check: widget test pumps all 36, taps each, asserts state change; 36 count test passes.
5. **Shell + entry flows.** Add the third "You" tab, floating-dock tab bar, redesigned onboarding, connect, and swipe screens. Check: web build boots to onboarding; each tab reachable; no overflow at 390x844 and 360x800.
6. **Discover, stats, settings, paywall, cleanser, privacy.** Rebuild each on the new system, add a real taste chart and stats graph, integrate motion controls into their real actions, preserve provider APIs. Check: screens render with seeded demo data; chart painters have unit tests for bounds/values.
7. **Correctness fixes.** Fix Spotify URL interpolation and 401 retry cap, preserve local song state during sync, initialise IAP/ads safely (non-web), enforce free-tier gate at 300, and add real assertions to the existing test tree. Check: new tests fail on purpose against the old behaviour then pass; analyzer clean.
8. **Run and look.** Run tests, analyzer, and production web build; serve it; capture onboarding, swipe, discover, stats/you, settings, paywall, cleanser and Motion Lab at phone sizes; inspect screenshots and fix material UI defects once. Check: screenshots open and show expected content; `flutter test` and `flutter analyze` pass.
9. **Individual commits + push.** Commit each logical slice separately, push each with `gh`/git (no GitHub Actions), then trigger/observe Codemagic iOS release and TestFlight. Check: remote log contains each commit; Codemagic build succeeds; build appears in TestFlight; tester `ayaz10@icloud.com` invited. If Apple agreements or credentials block distribution, mark the delivery BLOCKED, not PASS, and record the exact blocker in place.

## Non-goals

- Rebuilding the app in React Native or changing the product's core swipe/keep/delete model.
- Changing pricing or adding subscriptions.
- New backend services or cloud data collection.
- Publishing to the public App Store (TestFlight only).
