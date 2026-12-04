# Hand Evaluation Engine

`HandEvaluation` is a pure Swift module depending only on `Core` and `Domain`. It evaluates logical identities while preserving physical tile IDs, concealed tiles, existing exposed groups, and optional claimed tiles.

## Exact solver

The solver recursively assigns each pattern group a physical subset. It backtracks across competing joker allocations and group assignments, binds referenced suits/identities, and canonicalizes IDs before returning. Exposed groups are assigned as indivisible groups before concealed tiles; a concealed pattern rejects any exposure. A complete result requires 14 tiles, every tile assigned exactly once, all group constraints satisfied, and no unmatched tiles.

This is an exhaustive constraint search over the small American hand size. It is intentionally simple and auditable. Dataset compilation currently validates eagerly; no speculative cache or probability model is used.

## Partial evaluation and ranking

Partial evaluation allows undersized group subsets and returns matched natural/joker IDs, unmatched IDs, assignments, missing tile count, and explanation codes. “Missing tiles” means the number of group slots absent from the best current assignment; it is not a draw count or winning probability. Ranking is deterministic: fewer missing slots, more natural matches, more joker matches, then stable pattern ID.

## Availability and contributions

`VisibleTileAvailability` subtracts only the evaluator’s hand and supplied public discards/exposures from the 152-tile inventory. It never reads hidden hands or future wall order. Contributions are candidate-relative (`requiredTile`, `usefulNatural`, `usefulJoker`, `flexible`, or `unmatched`) and are not universal discard advice.

## Explanations and scoring

Results use localizable explanation codes. `HandScoringPolicy` separates pattern completion from score calculation; the current educational policy returns the pattern's original practice base value with no declaration modifier. Official scoring, payment, dead-hand penalties, and annual-card values remain unavailable and are not inferred.

The reducer opts into this validator explicitly with `AmericanGameEngine.educationalPractice()`. The default engine remains fail-closed with `NoWinningHandValidator`.
