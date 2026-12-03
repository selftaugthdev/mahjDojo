# Data Model

## Local-first ownership

Detailed replays, lesson payloads, exercise state, and current games live locally. Cloud sync stores minimum portable summaries needed across devices; it does not automatically upload full event histories.

Candidate aggregate roots: `UserProfile`, `UserSettings`, `LearningProgress`, `SkillProfile`, `TrainingAttempt`, `GameSummary`, `Achievement`, `EntitlementSnapshot`, and `UsageQuota`. Every synced record carries stable ID, schema version, owner ID, updated-at timestamp, and conflict metadata.

Firestore proposal (to validate in its implementation phase):

```text
users/{uid}
  settings/current
  learningProgress/{lessonID}
  skillProfiles/{skillID}
  trainingHistory/{attemptID}
  gameSummaries/{gameID}
  achievements/{achievementID}
  usageQuotas/{periodID}
```

Prefer user subcollections for ownership rules and bounded documents. Authentication begins locally/anonymous and links to a durable account without changing domain IDs. Conflicts: settings use field-specific last-write policy; progress is monotonic where possible; attempts append; skill profiles are recomputed from observations; replays remain device-local unless explicitly opted in.

SwiftData models are persistence adapters. Shared DTOs are JSON, not archived Swift objects. Security rules deny by default, enforce `request.auth.uid == uid`, validate fields/sizes, and are emulator-tested. Account deletion removes server data and local credentials; export uses documented portable formats.

