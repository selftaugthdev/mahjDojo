# Implementation Status

**Phase:** 0 — Foundation  
**Updated:** 2026-12-03

## Completed

- Repository inventory confirmed an empty starting directory with no Xcode project or Git history.
- Product, architecture, engine, rules, legal, data, AI, monetization, analytics, testing, curriculum, training, design, roadmap, and agent guidance documented.
- Cross-platform options evaluated; pure Swift selected for the Apple MVP.
- XcodeGen app definition set to iOS 18 and `com.thierrydb.mahjcoach`.
- Swift package foundations added: Core, Domain, GameEngine contracts, Rulesets tile set, DesignSystem.
- SwiftUI five-tab shell and accessible original programmatic tile representation added.
- Foundational domain, replay, state-schema, tile-count, and deterministic-utility test surfaces added.

## Explicitly not implemented

Production rules reducer, annual hand dataset, bots, gameplay, lessons/onboarding, persistence, Firebase, RevenueCat, StoreKit flows, remote config, analytics SDK, AI, and camera recognition. Placeholder tabs communicate scope and contain no fake working controls.

## Verification record

- `xcodegen generate`: succeeded; generated `MahjDojo.xcodeproj` from `project.yml`.
- `swift test`: succeeded on Swift 6.2/macOS host; 6 tests passed, including tile counts, schema round-trip, and the SplitMix64 golden vector.
- `xcodebuild -project MahjDojo.xcodeproj -scheme MahjDojo -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/MahjDojoDerivedData CODE_SIGNING_ALLOWED=NO build`: succeeded.
- Observed non-project warnings: Xcode reported an iOS 26 simulator runtime duplicate-class warning and skipped App Intents metadata because the app has no App Intents dependency. Neither failed validation. The AppIcon set is intentionally empty and requires production artwork.

## Open decisions and blockers

- Obtain and review the current official NMJL rulebook/bulletins; resolve the ambiguity list with an expert.
- Seek legal counsel/licensor response for annual-card rights; official functionality remains off.
- Confirm whether the founder wants XcodeGen retained long-term and whether generated projects should remain uncommitted.
- Provide Apple team, Firebase project, RevenueCat offerings/product IDs, and policies only in their approved phases.
- Commission/approve production vector tile artwork and trademark clearance.

## Recommended next phase

Phase 1: a no-account onboarding choice plus one polished, JSON-driven tile-recognition lesson that persists locally and ends with a genuine success moment. Do not begin until Phase 0 approval.
