# Legal and Licensing

This document records product constraints, not legal advice.

## Annual-card restriction

NMJL publishes annual Official Standard Hands and Rules cards. MahjDojo currently has no permission to reproduce, transcribe, scan, derive, bundle, or commercially encode those hand collections. Buying a consumer card does not establish commercial reproduction rights; NMJL’s [terms](https://www.nationalmahjonggleague.org/terms_and_privacy.aspx) state that no additional license is implied.

Therefore:

- Do not scrape or manually encode annual combinations, layouts, wording, color arrangements, or artwork.
- Do not accept user scans or crowdsourced transcription of cards.
- Do not label original patterns “official,” “NMJL,” or equivalent.
- Official-card functionality remains disabled behind a backend-controlled flag that defaults off.
- Only a provider with recorded license scope, allowed platforms/territories, term, attribution, update process, and provenance may ship official data.

Development uses independently authored, counsel-reviewed educational patterns identified as `american-practice`. Practice patterns must be created without consulting a current annual card and stored with author/date/provenance.

Phase 1A contains no winning pattern collection. Its test-only winning validator returns a synthetic identifier solely to exercise claim priority and state completion. It is not a hand definition and cannot ship as official content. The production validator rejects all Mahjong declarations until Phase 1B provides independently authored practice patterns.

## Other rights and compliance

- Tile artwork, illustrations, copy, audio, and curriculum must be original or licensed with source records.
- “MahjDojo” trademark clearance and domain/app-store naming review remain founder actions.
- Obtain privacy-policy and terms review before analytics/accounts/purchases launch.
- Camera and AI features require explicit disclosure, retention policy, vendor terms, consent, quota/abuse controls, and a prohibition on covert live-game assistance.
- App Store subscription disclosures, restoration, account deletion, and data-access processes require release review.

## Licensing gate

Before enabling an annual provider: written counsel/founder approval; signed license stored outside the repo; dataset provenance; technical validation; feature-flag rollout; rollback; expiration behavior; tests preventing data exposure when unentitled or disabled.
