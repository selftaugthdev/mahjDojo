# Implementation Status

**Phase:** 1B — Hand evaluation and pattern intelligence
**Updated:** 2026-12-04
**Branch:** `feature/phase-1b-hand-evaluation`

## Completed

- Pure `HandEvaluation` SwiftPM module with no UI, cloud, or persistence dependencies.
- Versioned pattern grammar with group kinds, exact identities, suit references, associated dragons, exposure policy, joker policy, natural minima, provenance, and educational metadata.
- Dataset validation and JSON loading through `HandPatternDataset` / `JSONHandPatternProvider`.
- Original `mahjdojo-educational-practice-v1` provider with three independently authored patterns. No annual-card content is present.
- Exhaustive deterministic exact solver over physical tile subsets with canonical output.
- Exact joker allocation: jokers are forbidden in singles/pairs and only substitute within eligible groups of three or more.
- Existing exposure compatibility and concealed-pattern restrictions.
- Partial evaluation with missing-slot, matched-natural, matched-joker, unmatched-tile, and explanation metrics.
- Deterministic candidate ranking, visible-tile availability bounds, and candidate-relative tile contribution analysis.
- Educational winning validator and explicit `AmericanGameEngine.educationalPractice()` integration. Default engine remains fail-closed.
- Portable schema v2, metadata fixture, JSON round trips, rack permutation invariance, independent reference checks, and benchmark coverage.

## Explicitly not implemented

- Official annual-card provider or annual combinations.
- Official scoring, payment, dead-hand penalties, declaration penalties, or expert sign-off.
- Probability of winning, draw-count prediction, production discard strategy, bot policy, or strategic recommendation.
- Pattern notation copied from any commercial card.
- Optimized/memoized solver; the current exhaustive search is intentionally small-hand and auditable.

## Verification record

- Phase 1A baseline before changes: 35 tests passed; 50 seeds, 26,050 actions, 31,300 events, zero invariant failures.
- Phase 1B focused suite: 10 tests passed with zero failures, including XCTest exact-evaluation benchmark.
- Observed exact benchmark: 0.007 seconds average over 10 measured iterations on the managed Apple Silicon development host; see `HAND_EVALUATION_BENCHMARKS.md`.
- Full Swift package suite: 47 tests passed with zero failures (35 Phase 1A regression tests plus 12 Phase 1B tests).
- Controlled declaration corpus: 25 conserved educational states, 25 accepted Mahjong completions, zero invariant failures.
- `xcodegen generate`: passed.
- Generic iOS Simulator build: passed with `CODE_SIGNING_ALLOWED=NO` (`** BUILD SUCCEEDED **`). Warnings were the expected App Intents metadata skip and a simulator runtime duplicate-class diagnostic.

## Rules and licensing boundary

The evaluator uses only original educational practice patterns. Secondary sources support exactly-14-tile wins and the no-joker-single/pair rule, but detailed official pattern/scoring behavior remains unavailable for release certification. Written NMJL authorization and provenance are still required before an official provider can exist.

## Recommended next phase

Phase 2A: deterministic information-scoped computer opponents over `PlayerVisibleState`, using the legal-action generator and the Phase 1B candidate metrics. Do not add annual-card content or cloud services without separate approval.
