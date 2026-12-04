# Game Engine

`GameEngine` is pure Swift and deterministic. It knows no UI, persistence framework, network, analytics, purchases, or AI. `Rulesets` supplies American-specific validation and scoring through reducer implementations.

## State machine

```text
notStarted
  → charleston(firstRight → firstAcross → firstLeft)
  → optionalCharlestonVote → [secondLeft → secondAcross → secondRight]
  → courtesyNegotiation → [courtesySelection]
  → awaitingDiscard(dealer)
  → awaitingClaims ↔ awaitingDraw(seat) → awaitingDiscard(seat)
  → completed(mahjong | wallExhausted)
```

Transitions happen only via `GameAction → validation → [GameEvent] → GameSnapshot`. Illegal actions return stable `RuleViolation` codes and cannot mutate state. Every event increments a sequence. UI asks for legal actions and sends intent; it never predicts legality.

## Determinism and replay

- A saved game contains schema/ruleset versions, a JavaScript-safe seed, ordered event envelopes, and the snapshot.
- SplitMix64 and descending Fisher–Yates are frozen by cross-platform golden fixtures. Shuffle index selection uses unsigned output modulo the current upper bound.
- Random choices consume values in a documented order. Never use Swift’s randomized hashing or collection iteration as ordering.
- Replay starts from seed/configuration and revalidates the action stream. A mismatch is a compatibility error, not silently repaired.
- Portable JSON fixtures use stable string enum values and sorted/canonical output for conformance tests.

## Conservation and information boundaries

`GameStateInvariantValidator` accounts for every physical tile in exactly one location: wall, concealed hand, exposure, discard, or pending Charleston/courtesy transfer. Claim intents and event history reference IDs without becoming locations.

`PlayerVisibleState` contains the viewer's hand and pending pass, opponent counts/exposures, public discards, wall count, public phase, and the viewer's legal actions. It omits future wall order, opponent identities, and other players' pending selections.

## Phase 1B integration

`AmericanGameEngine.educationalPractice()` explicitly injects `EducationalWinningHandValidator`, backed by the original `mahjdojo-educational-practice-v1` dataset. A valid 14-tile practice hand produces a deterministic Mahjong completion event; invalid declarations are rejected before state mutation. The default initializer still uses `NoWinningHandValidator`, so missing, invalid, or unauthorized datasets cannot enable winning declarations accidentally.

## Phase 1A status

Implemented: inventory validation, deterministic deal, state transitions, Charleston/courtesy policy, turns, claims, structural exposure validation, joker exchanges, centralized legal-action descriptors, projections, serialization, compatibility checks, and replay. Full winning-pattern compatibility/scoring, dead-hand penalties, blind passing, and official-card data remain outside Phase 1A.

Events carry schema/ruleset versions, stable sequence/ID, actor, and payload. Replaying a contiguous compatible event stream produces the same authoritative state. Fabricated events are checked against phase, ownership, rule, priority, and validator preconditions.
