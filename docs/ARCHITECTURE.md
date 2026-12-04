# Architecture

## Shape

The app is a thin composition root over feature modules and portable business modules.

```text
App → Features → Domain protocols
              ↘ DesignSystem
Data / Services / platform adapters → Domain protocols
Rulesets → GameEngine → Domain → Core
HandEvaluation → Domain + Core
BotEngine / AnalysisEngine / TrainingEngine / LearningEngine → Domain + engine contracts
CoachingEngine and CameraEngine → service abstractions (post-core)
```

Target boundaries:

- `App`: lifecycle, navigation, dependency composition.
- `Core`: stable IDs, deterministic utilities, portable primitives.
- `DesignSystem`: semantic tokens and accessible SwiftUI components.
- `Domain`: value models and service/provider protocols.
- `Data`: repositories, SwiftData mappings, migrations, sync policy.
- `GameEngine`: pure deterministic state transition and event replay.
- `Rulesets`: American-specific legality, scoring, patterns, configuration.
- `BotEngine`: information-scoped deterministic decisions.
- `AnalysisEngine`: decision snapshots and structured assessment.
- `TrainingEngine`, `LearningEngine`: exercises, scheduling, content progression.
- `CoachingEngine`: deterministic explanations first; remote AI adapter later.
- `CameraEngine`: capture/recognition abstraction later.
- `Features`: independently testable UI vertical slices.
- `Services`: authentication, analytics, flags, purchases, cloud adapters.
- `Resources`: localized strings, JSON content, original artwork.

Phase 1B adds `HandEvaluation`, a pure constraint solver and dataset codec depending only on `Core` and `Domain`. `Rulesets` owns the explicit adapter that injects educational validation into the reducer. `GameEngine` remains independent of pattern data and continues to fail closed by default.

## State and data flow

Views render immutable feature state and send intents. Feature models call use cases. Gameplay actions enter one ruleset reducer, which emits events applied to a snapshot and appended to an ordered log. Repositories persist versioned snapshots and logs. Analytics observes outcomes but never drives rules.

`WinningHandValidating` is injected into the reducer. The production default rejects every declaration; `AmericanGameEngine.educationalPractice()` is the explicit opt-in for the original practice dataset. This prevents unauthorized or invalid datasets from becoming a de facto annual-card evaluator.

Shared schemas use explicit `schemaVersion`, `rulesetVersion`, stable string IDs, ordered arrays, UTC timestamps, and JSON. SwiftData objects are adapter types rather than shared domain models.

## Dependency injection

The app composition root constructs protocol implementations. No global mutable service locator. Time, UUID generation, random generation, flags, entitlements, and networking are injected. SwiftUI environment values may carry feature-scoped interfaces, not hidden global business state.

## Cross-platform evaluation

| Option | Benefits | Costs and risks | Decision |
|---|---|---|---|
| Pure Swift, future Kotlin port | Best native velocity; simplest Xcode debugging; no FFI; clear MVP path | Later port requires parity fixtures and duplicate implementation | **Chosen** |
| Shared Rust engine | Strong portability and deterministic core | Early FFI/toolchain complexity, harder iOS debugging, team specialization, delays learning product | Revisit only after engine stability and funded Android commitment |
| Kotlin Multiplatform | Natural future Android sharing | Swift interop and lifecycle friction; iOS-first team pays complexity now | Not justified for Phase 0 |

Portability is protected by pure algorithms, documented RNG, JSON fixtures, stable IDs, and conformance suites. A future Kotlin port should reproduce fixture outputs byte-for-semantic-byte rather than share implementation prematurely.

## Architectural risks

- Rules ambiguity leaking into UI or fixtures: isolate in versioned rulesets and record citations/decisions.
- Annual-card data coupling: provider boundary plus hard feature flag and provenance checks.
- Event schema evolution breaking replay: migrations, golden fixtures, and retained version readers.
- SwiftData/cloud model coupling: repository mappings and portable DTOs.
- Bot/analysis hidden-information leakage: explicit player-view snapshots.
- Module explosion: add targets only with owned behavior and tests.
- Swift concurrency nondeterminism: keep reducer synchronous/pure; asynchronous orchestration cannot reorder committed actions.
