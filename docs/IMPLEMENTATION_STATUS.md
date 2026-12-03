# Implementation Status

**Phase:** 1A — Core American Mahjong rules engine
**Updated:** 2026-12-03

## Completed

- Git initialized; Phase 0 committed on `main`; development branch `feature/phase-1a-rules-engine` created.
- 152-tile inventory validation, unique physical IDs, shared flower identity/art variants, and dragon suit associations.
- Lossless `PortableUInt64`, frozen SplitMix64 output, deterministic Fisher–Yates shuffle, dealer configuration, logical deal, and four-seat state.
- Explicit Charleston passes, hidden simultaneous commitments, optional-second vote, courtesy negotiation/transfer, and joker pass rejection. Blind passing is intentionally disabled.
- Dealer first discard, draw/discard loop, wall exhaustion, explicit claim windows, all-pass advancement, structural exposures, claim priority, and draw skipping after claims.
- Joker structural restrictions, discarded-joker rejection, and exposed-joker exchange during the acting player's discard phase.
- Central legal-action descriptors and stable educational rejection codes.
- Authoritative snapshots versus restricted `PlayerVisibleState` projections.
- Tile conservation across wall, concealed hands, exposures, discards, and pending transfers.
- Versioned event envelopes, deterministic replay, compatibility validation, and portable JSON codec.
- Cross-platform RNG and seed-zero initialization fixtures.
- Rule verification matrix separating official, secondary, practice, and unresolved behavior.

## Explicitly not implemented

Full hand-pattern evaluation/scoring, official annual-card data, blind-pass semantics, dead-hand declarations/penalties, misnamed discards, physical racking timing, multiple simultaneous Mahjong tie clarification, dealer rotation across hands, production bots, gameplay UI, persistence adapters, Firebase, RevenueCat, AI, and camera recognition.

The production `NoWinningHandValidator` rejects every Mahjong declaration. Test-only validators exercise priority and completion without defining a purported official hand.

## Verification record

- Focused rules-engine suite: passed after the Phase 1A implementation, including 50 deterministic full-wall simulations.
- Observed simulation metrics: 50 seeds, 26,050 accepted actions, 31,300 events, zero invariant failures; every final event log replayed to the direct state.
- `swift test`: 35 tests passed with zero failures.
- `xcodegen generate`: passed; the generated project remains ignored as intended.
- Generic iOS Simulator build: passed with `CODE_SIGNING_ALLOWED=NO` (`** BUILD SUCCEEDED **`).
- The only emitted warning was the expected App Intents metadata skip because the shell has no App Intents dependency.

## Open rules and blockers

- Acquire and review *Mah Jongg Made Easy* revised 2024 and applicable bulletins; the detailed official text is not accessible through the official website.
- Resolve blind pass, exact courtesy availability, claim-window closure, simultaneous Mahjong ties, dead hands, exposure corrections, joker/dead-hand edges, dealer rotation, and scoring with primary sources and expert review.
- Annual-card functionality remains legally blocked until written commercial permission and dataset provenance exist.

## Recommended next phase

Phase 1B: independently authored educational-practice pattern grammar, provider implementation, hand-to-pattern evaluation, concealed/exposed compatibility, winning declarations, scoring, and expert-reviewed portable fixtures. Do not start without founder approval.
