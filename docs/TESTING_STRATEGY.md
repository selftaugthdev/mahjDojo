# Testing Strategy

## Test pyramid

- Pure unit/property tests: tiles, rules, reducers, patterns, scoring, RNG vectors, training evaluation, skill updates.
- Phase 1B hand evaluation tests: grammar/dataset validation, exact and partial constraint solving, joker allocation, exposure compatibility, rack permutation invariance, deterministic ranking, visible availability, contribution codes, JSON round trips, reducer integration, and XCTest timing.
- Replay/golden tests: portable JSON actions and expected snapshots/errors.
- Random simulations: invariants after every event, legal bot actions, no hidden access, termination.
- Repository tests: SwiftData migrations, offline behavior, conflicts, corruption recovery.
- Adapter tests: analytics schema, entitlements, flags, emulator-backed Firebase rules/functions.
- UI tests: first-run value, first lesson, game resume, purchase/restore, accessibility-critical flows.

Engine invariants include 152 unique physical instances, conservation of every tile, valid hand/exposure counts, one active phase/seat, monotonic sequences, no action after completion, and identical replay outputs. Property tests record failing seeds.

Phase 1A simulations use a test-only all-pass action policy, not a production bot. Each seed completes the Charleston, declines optional/courtesy passes, repeatedly chooses a legal discard, submits every claim pass, draws to exhaustion, checks conservation after every accepted action, then replays the full event log and compares state equality.

Portable fixtures under `Tests/RulesetsTests/Fixtures` freeze SplitMix64 outputs and seed-zero shuffle/deal order. They are plain JSON intended for future Kotlin/TypeScript conformance runners.

Phase 1B fixtures under `Tests/HandEvaluationTests/Fixtures` identify the educational dataset and expected semantic result. The evaluator also has a small independent reference check for a concrete pattern; production optimization is not accepted without differential coverage against an independently implemented oracle.

CI gates: formatting/static checks when adopted, `swift test`, simulator build, focused UI tests, fixture compatibility, and documentation status. Performance budgets will cover reducer latency, bot turn latency, app launch, memory during long replays, and battery-conscious simulation. Instruments validates claims; no pass is recorded without execution.
