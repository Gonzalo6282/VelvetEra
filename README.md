# Velvet Era: Glow Up Planner (iOS)

A glow-up planner by Slice of Life Ltd: a 7-area life audit, pick your era, a year plan in quarters
and a short daily list (skincare AM/PM, make-up, body, mind, money), a vision board, and a closet
reset that becomes a 30-outfit era capsule in Q2.

Public while building, private at ship. Secrets live in the private repo `Gonzalo6282/VelvetEra-docs`.

- `CLAUDE.md`: rules for building (read first)
- `VelvetEra/App`: the SwiftUI app (folder-synced in Xcode, so new files need no project edits)
- `VelvetEra/Packages/VelvetKit`: plan logic and content, with tests (`swift test --package-path VelvetEra/Packages/VelvetKit`)
- `VelvetEra/Tools/genproj.py`: writes `VelvetEra.xcodeproj` (run it after changing targets or packages)

## Run it

1. Copy `secrets/Secrets.plist` and `secrets/GoogleService-Info.plist` from VelvetEra-docs into `VelvetEra/App/`
   (both are git-ignored). Without them the app still runs: StoreKit directly, the app's own paywall, no analytics.
2. Open `VelvetEra/VelvetEra.xcodeproj` in Xcode 26.1+, pick your iPhone, Run.

Launch arguments: `-premium` treats you as subscribed (screenshots, UI checks).
