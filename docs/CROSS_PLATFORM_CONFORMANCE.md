# Cross-Platform Conformance

Canonical hand-pattern and evaluation fixtures use JSON, stable string IDs, explicit schema/ruleset versions, tile identity codes, ordered arrays, and fixed-width integer representations. `HandPatternDataset` is schema version 2; seeds and other 64-bit values follow `PORTABLE_GAME_FORMAT.md`.

The Phase 1B fixture set includes a valid educational pattern metadata fixture and Swift tests for dataset round trips, exact validation, joker allocation, exposure compatibility, partial metrics, ranking, availability, explanations, and reducer integration. The fixtures intentionally carry provenance and verification status so a future TypeScript or Kotlin implementation can reject unauthorized content.

Conformance implementations should compare semantic JSON after canonical sorting of physical IDs, assignments, and pattern IDs. They must reproduce the same constraint outcomes and explanation codes, but need not share Swift implementation details. No remote shared repository or platform-specific persistence format is introduced in this phase.
