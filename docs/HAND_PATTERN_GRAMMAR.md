# Hand Pattern Grammar

Phase 1B introduces a versioned, JSON-compatible grammar for original MahjDojo practice patterns. It describes structural requirements; it does not reproduce an NMJL annual card.

## Dataset envelope

`HandPatternDataset` contains `schemaVersion` 2, a stable `datasetID`, `rulesetVersion`, `provenance`, optional `licenseRecordID`, and ordered `patterns`. A licensed provider must carry a license record; the educational provider is the only active production dataset.

## Pattern and group model

Each pattern has a stable ID, educational metadata, concealed/exposed policy, score policy value, provenance, and groups. Groups declare an ID, size/kind (`single`, `pair`, `pung`, `kong`, `quint`, `sextet`), constraint, joker policy, exposure policy, and minimum natural count. Group sizes must agree and sum to exactly 14 for a winning pattern.

Constraints currently supported are exact identities, any suited/wind/dragon, flowers, same/different suit references, fixed suited ranks with optional suit references, and associated-dragon references. References are group IDs and are resolved in declaration order. The grammar intentionally has no annual-card notation or copied presentation layer.

Jokers are prohibited in singles and pairs. `groupsOfThreeOrMore` permits joker substitution only inside an identical group and never relaxes physical tile ownership or natural-tile minima.

## Validation

Dataset validation rejects duplicate IDs, malformed sizes, contradictory joker policies, non-14-tile patterns, unauthorized provenance, and missing license records for licensed datasets. JSON uses stable string enum values and the portable tile codes documented in `PORTABLE_GAME_FORMAT.md`.

## Original practice patterns

The provider ships three independently authored examples: a dots staircase, dragons and winds, and a concealed same-suit rank structure. They are teaching fixtures, not official annual hands, and their educational scores are not NMJL point values.
