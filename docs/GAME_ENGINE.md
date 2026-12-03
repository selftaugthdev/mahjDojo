# Game Engine

`GameEngine` is pure Swift and deterministic. It knows no UI, persistence framework, network, analytics, purchases, or AI. `Rulesets` supplies American-specific validation and scoring through reducer implementations.

## State machine

```text
setup
  → charleston(firstRight → firstAcross → firstLeft)
  → [secondLeft → secondAcross → secondRight]
  → [courtesy]
  → playing(awaitingDrawOrClaim ↔ awaitingDiscard ↔ resolvingClaims)
  → completed(mahjong | wallExhausted)
```

Transitions happen only via `GameAction → validation → [GameEvent] → GameSnapshot`. Illegal actions return stable `RuleViolation` codes and cannot mutate state. Every event increments a sequence. UI asks for legal actions and sends intent; it never predicts legality.

## Determinism and replay

- A saved game contains schema/ruleset versions, seed, ordered actions/events, and latest snapshot checksum.
- SplitMix64 is the Phase 0 candidate generator; its constants and unsigned overflow semantics must be frozen with golden vectors before gameplay.
- Random choices consume values in a documented order. Never use Swift’s randomized hashing or collection iteration as ordering.
- Replay starts from seed/configuration and revalidates the action stream. A mismatch is a compatibility error, not silently repaired.
- Portable JSON fixtures use stable string enum values and sorted/canonical output for conformance tests.

## Information boundaries

Create `PlayerViewState` before bots/analysis: own concealed hand plus public wall count, exposures, discards, turn, and rules metadata. No API given to bots may expose future wall order or opponent concealed identities.

## Phase 0 status

Domain values, snapshot/action/event/replay schemas, and reducer protocol exist. They are contracts, not a working engine. Charleston legality, claims, winning validation, scoring, persistence migration, canonical JSON, and production reducer are intentionally unimplemented.

