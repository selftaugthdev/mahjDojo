# American Mahjong Rules Reference

**Status:** Phase 1A educational-practice mechanics implemented; not official-compliance certified.
**Ruleset:** `american-practice`, revision 1.  
**Reviewed:** 2026-12-03.

## Phase 1B evaluation boundary

Secondary references consistently describe a winning American hand as exactly 14 tiles and prohibit jokers in singles and pairs; these remain secondary-supported in the matrix ([AMJA FAQ](https://www.americanmahjonggassociation.com/faq), accessed 2026-12-04). Phase 1B implements those mechanics only in original educational patterns. Group sizes, suit/identity relationships, exposure policy, and educational scores are dataset declarations, not claims about any annual card.

## Source hierarchy

1. National Mah Jongg League (NMJL), current *Mah Jongg Made Easy* and official annual bulletins/cards, acquired lawfully.
2. Written responses from NMJL to submitted edge-case questions.
3. Secondary rule companions only as cross-checks; conflicts remain unresolved until confirmed by level 1–2 evidence.

Research links:

- [NMJL: The League](https://nationalmahjonggleague.org/league.aspx) states that NMJL publishes the American rules, annual standard-hands card, and arbitrates questions.
- [NMJL services](https://nationalmahjonggleague.org/services.aspx) provides its rules-question process.
- [NMJL terms](https://www.nationalmahjonggleague.org/terms_and_privacy.aspx) grants no implied product/content license.
- [American Mah-Jongg Association rules](https://www.americanmahjonggassociation.com/american-mah-jongg-rules) and its [Charleston guide](https://guide.americanmahjonggassociation.com/how-to-play-american-mah-jongg/the-charleston/) are secondary working references, not authority over NMJL play.

Detailed traceability is maintained in `RULE_VERIFICATION_MATRIX.md`. The official website confirms that *Mah Jongg Made Easy* was revised in 2024, but detailed current rule text was not accessible during Phase 1A. Secondary citations are not silently promoted to official status.

## Implemented Phase 1A mechanics

- The common playing set has 152 tiles: four each of 1–9 in dots, bams, and craks; four each of four winds and three dragons; eight flowers; eight jokers.
- Four seats play counterclockwise. East begins with 14 tiles; other players begin with 13.
- The first Charleston is three simultaneous three-tile passes: right, across, left. Jokers may not be passed. A second left/across/right Charleston is optional by table agreement; a courtesy pass may follow under applicable rules.
- Ordinary turns draw then discard. A permitted discard claim interrupts order and requires the applicable exposure; singles/pairs are not claimed except when completing Mahjong.
- Jokers substitute only in eligible identical-tile groupings of three or more, not singles or pairs. A discarded joker cannot be claimed. A matching natural tile may exchange for an exposed joker during the exchanger’s turn, subject to timing rules.
- A concealed hand cannot expose intermediate groupings; its final winning tile may be called when the pattern permits.
- A win is exactly a valid, authorized pattern under the selected provider/ruleset. Wall exhaustion completes the hand without a winner.

The engine additionally implements deterministic logical dealing, simultaneous Charleston commitments, an explicit optional-second vote, courtesy negotiation, structural claims, joker exchange, state conservation, restricted player projections, and event replay. Full winning validation is injected; the production default rejects all declarations until Phase 1B.

These are secondary-supported or educational-practice mechanics pending direct review of the current official rulebook by a qualified American Mahjong rules expert. No official annual winning patterns are recorded here.

## Ambiguities requiring authoritative resolution

- Exact deal/wall-break procedure needed for a digital simulation versus outcome-equivalent dealing.
- Second Charleston agreement timing, stopping behavior, blind-pass mechanics, and courtesy-pass quantities.
- Precise claim window closure, simultaneous claim priority, and tie resolution among multiple Mahjong calls.
- Joker-exchange timing, multiple exchanges, locked exposures, dead-hand interactions, and self-exchange details.
- Misnamed discards, exposure correction, dead-hand detection/penalties, and whether social play should enforce every physical-table penalty.
- Dealer rotation and scoring/payment behavior across hands.
- Sextets and pattern constructs only if present in an authorized provider.
- Current rulebook revision and changes introduced by annual bulletins.

Phase 1A disables blind passing rather than guessing at its exact information flow. Dead hands, physical call-window timing, misnamed discards, exposure correction, multiple simultaneous Mahjong ties, and scoring remain unimplemented.

## Standard versus house/tournament rules

House conventions (wall construction rituals, table etiquette, betting, informal take-backs) and tournament penalties must be separate configurations, never silently described as standard rules. The MVP targets documented NMJL-style social rules with digital-only adaptations explicitly listed. Tournament behavior is out of scope unless later approved.

## Required sign-off before Phase 2 completion

Acquire the current official rulebook and relevant bulletins; create a rule-by-rule traceability matrix with page/ruling references; send unresolved cases to NMJL; obtain review from at least one experienced independent instructor; encode each resolved rule as tests before production use.
