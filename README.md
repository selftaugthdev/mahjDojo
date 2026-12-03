# MahjDojo

**Learn. Play. Master.**

MahjDojo is a native iOS/iPadOS American Mahjong school, practice platform, and deterministic single-player simulator. The repository currently contains the Phase 1A educational-practice mechanics engine and a SwiftUI shell—not a production gameplay UI or licensed annual-card implementation.

## Current state

- Minimum deployment: iOS/iPadOS 18
- Bundle identifier: `com.thierrydb.mahjcoach`
- Local Swift package: `Core`, `Domain`, `GameEngine`, `Rulesets`, `DesignSystem`
- Engine: deterministic deal, Charleston/courtesy, draw/discard/claims, structural exposures, jokers, replay, conservation, and restricted player projections
- App shell: Today, Learn, Play, Train, Profile
- External services: intentionally not configured in Phase 0
- Annual card: no official hand data is included
- Compliance: detailed rules remain under verification; this is not represented as fully NMJL-compliant

## Build

Requirements: Xcode 26-compatible toolchain and XcodeGen.

```sh
xcodegen generate
swift test
xcodebuild -project MahjDojo.xcodeproj -scheme MahjDojo \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Read `AGENTS.md` and `docs/IMPLEMENTATION_STATUS.md` before contributing.
