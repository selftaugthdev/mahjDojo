# Portable Game Format

Phase 1A canonical data is JSON encoded with sorted keys for fixture stability. Swift type synthesis is not itself the compatibility contract; schema versions and the fixtures are. A future schema revision must retain a reader or provide a migration.

## Identifiers and values

- Physical tile IDs are stable strings such as `bams-5-3`, `wind-east-2`, `flower-7`, and `joker-4`.
- Logical tile codes are `dots|bams|craks-1...9`, `wind-east|south|west|north`, `dragon-red|green|white`, `flower`, or `joker`.
- Flower artwork variant is optional presentation metadata; all flowers share logical code `flower`.
- Rulesets are `{identifier, revision}`. Current: `american-practice`, revision 1.
- Seeds are strings `0x` plus exactly sixteen lowercase hexadecimal digits. Never encode them as JSON numbers.
- Event IDs are `event-` plus a zero-padded sequence; discard/group IDs follow the same stable sequence convention.

## Ordering

- Seat order is east, south, west, north; `next` advances in that order.
- Wall index zero is the next drawable tile.
- Events are contiguous, one-based, and applied in sequence order.
- SplitMix64 uses unsigned modulo-2^64 overflow. Shuffle is descending Fisher–Yates; index is `nextUInt64 % (i + 1)`.
- Fixed dealer selection consumes no random value. Seeded dealer selection consumes one value before shuffle.
- Deal order starts at dealer and follows seat order: four tiles per seat for three rounds, then two to dealer and one to each other seat.

## Comparison and compatibility

State equivalence is semantic equality after decoding. JSON byte equality is not required except for golden fixture generation. Readers reject unsupported snapshot/configuration/event schema versions, ruleset mismatches, noncontiguous events, and invariant failures.

Fixtures in `Tests/RulesetsTests/Fixtures` define RNG outputs and complete seed-zero starting hands plus wall prefix/suffix. Future TypeScript/Kotlin implementations must pass these before replay fixture expansion.
