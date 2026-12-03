# MahjDojo

**Learn. Play. Master.**

MahjDojo is a native iOS/iPadOS American Mahjong school, practice platform, and deterministic single-player simulator. The repository currently contains the Phase 0 architecture, product documentation, a SwiftUI shell, and foundational pure-Swift contracts—not a playable game.

## Current state

- Minimum deployment: iOS/iPadOS 18
- Bundle identifier: `com.thierrydb.mahjcoach`
- Local Swift package: `Core`, `Domain`, `GameEngine`, `Rulesets`, `DesignSystem`
- App shell: Today, Learn, Play, Train, Profile
- External services: intentionally not configured in Phase 0
- Annual card: no official hand data is included

## Build

Requirements: Xcode 26-compatible toolchain and XcodeGen.

```sh
xcodegen generate
swift test
xcodebuild -project MahjDojo.xcodeproj -scheme MahjDojo \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Read `AGENTS.md` and `docs/IMPLEMENTATION_STATUS.md` before contributing.

