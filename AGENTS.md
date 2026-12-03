# MahjDojo Agent Guide

MahjDojo is a commercial American Mahjong learning product. Preserve the product loop: **Learn → Play → Analyze → Train → Improve → Repeat**.

## Before changing code

1. Read `README.md`, `docs/IMPLEMENTATION_STATUS.md`, and `docs/DECISIONS.md`.
2. Read the documents for the affected subsystem. Architectural changes require `docs/ARCHITECTURE.md`; rules changes require `docs/RULES_REFERENCE.md` and `docs/LEGAL_AND_LICENSING.md`.
3. Inspect the repository and current tests. Do not infer implemented behavior from roadmap text.
4. Propose a coherent vertical slice, then update tests and implementation status with actual results.

## Non-negotiable constraints

- Keep `com.thierrydb.mahjcoach` unless the owner explicitly approves a change.
- `GameEngine` stays pure Swift: no SwiftUI, Firebase, RevenueCat, camera, or generative-AI dependencies.
- The engine is the only authority for legal actions. UI code never reimplements rules.
- Never scrape, transcribe, derive, bundle, or expose unlicensed NMJL annual-card combinations. Official-card functionality stays feature-flagged until written authorization and dataset provenance are recorded.
- Use only the independently authored `american-practice` patterns for development until licensing is cleared.
- Determinism is a product requirement: record ruleset/schema versions, seeds, ordered actions, and stable identifiers.
- Bots and analysis may use only information available to the relevant player at that decision time.
- Core lessons, training, and ordinary play are offline-capable and local-first. No account wall before value.
- Do not add credentials, production identifiers, or secrets. Cloud integrations require explicit setup.
- Prefer semantic design tokens, Dynamic Type, VoiceOver, 44-point minimum targets, reduced motion, and color-independent state.
- Shared schemas use portable JSON and explicit migrations; avoid Apple-only encodings for cloud or fixtures.

## Verification

Generate the project with `xcodegen generate`. Run `swift test`, then an iOS Simulator build. Never claim a build or test passed unless it ran. Record known warnings and blockers in `docs/IMPLEMENTATION_STATUS.md`.

