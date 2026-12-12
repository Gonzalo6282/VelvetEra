# Velvet Era: rules for Claude

iOS app by Slice of Life Ltd. Bundle ID `com.sliceoflife.velvetera`, team RWU3CTWA22.

The brief is the build doc: https://claude.ai/artifact/26ZHTyQjMgR7Z7Mtvtwc3y. The approved design is the
mockup with the closet feature: https://claude.ai/artifact/5SVMiRVgoNRN9rJnm1Ba9e. Store setup, keys and
status live in the private repo `Gonzalo6282/VelvetEra-docs`.

## Hard rules

1. **This repo is public until launch. Never commit a secret.** `Secrets.plist`, `GoogleService-Info.plist`,
   `.p8` files and API keys live only in VelvetEra-docs `secrets/`. `.gitignore` keeps them out.
2. **Reuse SliceLibrary first** (github.com/Gonzalo6282/SliceLibrary, pinned to 0.7.1). Read its `LIBRARY.md`.
3. **Follow SliceLibrary `RELEASE.md`** before any build or release: products attached to the version,
   `onboarding_end` paywall in Superwall, RevenueCat keys added by the owner, no ads before the first real trial.
4. The owner signs in to every service and enters every key, password and payment. Never type keys into websites.
5. Swift 6 / SwiftUI, iOS 18+, iPhone and iPad (content in a readable column on iPad: `readableColumn()`). SwiftData on device; no backend, no account in v1.
8. App Store screenshots: push to the `screenshots` branch; results land on `shots-out` (see `VelvetEra/Tools/screenshots/`).
6. Content: our own words, no brands, no medical claims, no weight or diet targets (tests check this).
7. Commits end with the attribution lines the session gives.
9. **Apple Ads for Velvet Era stay paused.** Never create, switch on or resume a Velvet Era campaign, ad group or
   keyword until the owner says so in chat for that change (owner's rule, 13 Dec 2026). This also applies to
   scheduled runs and to the app-ads-daily-review skill: report, don't activate.

## Free and Pro

- Free: audit, era, era card, vision board, 3 tasks a day.
- Pro: the full daily list and own tasks, the year plan (quarters open 1 Jan/Apr/Jul/Oct), closet reset and capsule.
- Placements: `onboarding_end`, `quarter_locked`, `task_limit`, `streak_7`, `settings_upgrade`.
- Products: `com.sliceoflife.velvetera.pro.yearly` ($34.99, 3-day trial), `com.sliceoflife.velvetera.pro.weekly` ($5.99).
