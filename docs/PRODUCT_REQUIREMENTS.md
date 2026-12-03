# Product Requirements

## Core outcomes

An unauthenticated first-time user can learn tile fundamentals, complete a meaningful interaction, and later play a full offline four-seat game. Every human decision can be reconstructed from available information and connected to lessons, training, analysis, and a transparent skill profile.

## Functional requirements

- Five-tab information architecture: Today, Learn, Play, Train, Profile.
- Data-driven, localizable 2–5 minute lessons and reusable exercise renderers.
- Guided, assisted, and independent single-player modes against three non-cheating bots.
- Deterministic game state, validation, save/resume, event replay, wall exhaustion, and scoring.
- Versioned `HandPatternProvider`; original practice patterns are the only bundled patterns until licensing.
- Targeted exercises, spaced repetition, daily challenge, mistake review, and adaptive recommendations.
- Skill observations per category with confidence and reasoned level changes.
- Post-game review based only on contemporaneously available information.
- Configurable entitlements and limits; displayed prices come from StoreKit/RevenueCat.
- Offline core operation, optional account migration, selective cloud sync, data export/deletion.

## Non-functional requirements

- iOS/iPadOS 18+, Swift 6 concurrency safety, responsive phone/tablet layouts.
- Pure Swift deterministic engine; portable JSON fixtures and schema migration.
- Dynamic Type, VoiceOver, high contrast, reduced motion, large controls, non-color feedback.
- Typed analytics without photos, conversations, hidden hands, or sensitive identifiers.
- No client secrets; sensitive entitlements and quotas verified server-side.

## Phase 0 feasibility assessment

The product is technically feasible with the proposed stack. Native SwiftUI can deliver accessible adaptive UI; a pure reducer/event-log engine can provide determinism; local structured content supports offline learning; Firebase and RevenueCat can remain adapters. The largest uncertainty is not platform capability but the correctness surface of American Mahjong rulings and legal access to annual hand data. A commercially credible MVP is a multi-phase effort requiring expert rules review and substantial simulation/testing—not a single implementation pass.

## Success measures

Activation: onboarding completion, first lesson completion, first legal game decision, first game completion, and seven-day return. Learning: lesson mastery, error recurrence, skill-confidence growth, and transfer from training to game decisions. Quality: crash-free sessions, impossible-state rate of zero in simulations, deterministic replay parity, and accessibility audit completion.

