# Analytics

A typed service will map domain events to Firebase Analytics names and validated parameter types. Phase 0 includes no SDK.

Initial events: `onboarding_started`, `onboarding_completed`, `first_lesson_started`, `first_lesson_completed`, `first_game_started`, `first_game_completed`, `training_completed`, `hint_requested`, `game_review_viewed`, `recommendation_accepted`, `paywall_viewed`, `purchase_started`, `purchase_completed`, `camera_scan_started`, `camera_scan_completed`, `ai_coach_requested`.

Common permitted parameters: content/ruleset version, mode, difficulty bucket, skill category, completion status, duration bucket, entitlement tier, and experiment variant. Never send photos, raw conversations, names/email, tile-rack images, full hands/replays, free text, purchase price typed by the app, or stable cross-context fingerprints.

Each event requires owner, purpose, trigger, parameters, consent classification, and retention. Development builds support a debug sink; tests verify schemas. Funnels measure activation and learning, not vanity engagement.

