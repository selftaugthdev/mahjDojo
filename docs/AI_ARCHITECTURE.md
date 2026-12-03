# AI Architecture

Conversational AI is post-core. Deterministic engines remain authoritative for rules, legality, analysis, recommendations, and fallback explanations.

When approved, the client sends a minimal structured coaching request to a server endpoint. The server verifies App Check, account/entitlement, quota, schema, and content policy; selects a provider/model via backend configuration; constrains tokens; caches safe repeated explanations; records cost metadata; and returns structured claims tied to engine evidence.

Never send entire histories when a decision summary suffices, hidden opponent information, photos without consent, secrets, or unauthorized annual-card data. Responses cannot declare hand validity or override engine results. Provider outages return deterministic explanations. Raw conversations are not analytics payloads and retention defaults to minimal.

