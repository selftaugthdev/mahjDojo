# Architecture Decision Record Index

## ADR-001 — Native SwiftUI, iOS 18+

**Decision:** Swift 6/SwiftUI with iOS/iPadOS 18 minimum.  
**Why:** matches product requirements, accessibility/native interaction, and modern concurrency.  
**Consequence:** future platforms receive their own UI and portable core conformance tests.

## ADR-002 — Pure Swift engine and future port

**Decision:** pure Swift now, no Rust/KMP infrastructure.  
**Why:** fastest path to a high-quality Apple MVP with no FFI cost; JSON fixtures preserve a realistic Kotlin port path.  
**Revisit:** funded Android commitment or proven duplicated-engine maintenance cost.

## ADR-003 — Reducer plus append-only events

**Decision:** actions validate into events applied to snapshots; replays retain seed/version/order.  
**Why:** legality, auditability, save/resume, analysis, deterministic debugging.

## ADR-004 — Local package plus generated Xcode project

**Decision:** core modules are SwiftPM products; XcodeGen creates the thin app project. Generated `.xcodeproj` is ignored.  
**Why:** readable project definition, portable tests, reduced merge churn.

## ADR-005 — Annual data behind provider and legal gate

**Decision:** `HandPatternProvider` carries ruleset version and provenance. Only original educational practice data may exist now.  
**Why:** prevents copyrighted annual-card content from becoming coupled to gameplay.

## ADR-006 — Local-first, adapters at boundaries

**Decision:** core value precedes account creation; SwiftData/Firebase/RevenueCat are adapters added in later slices.  
**Why:** offline mission, testability, account migration, and reduced lock-in.

## ADR-007 — Do not instantiate empty modules

**Decision:** document all target boundaries but add a build target only with a real vertical slice.  
**Why:** preserves separation without ceremony or misleading placeholders.

## ADR-008 — Explicit educational-practice mechanics policy

**Decision:** unresolved mechanics are disabled or named in `EducationalPracticePolicy`; blind passing is disabled in Phase 1A. Detailed secondary-supported mechanics remain traceable in the rule matrix.
**Why:** implementation can progress without representing inference as an official ruling.
**Consequence:** changing a policy requires source review, tests, and a ruleset revision.

## ADR-009 — JavaScript-safe 64-bit values

**Decision:** canonical JSON encodes seeds as fixed-width `0x` hexadecimal strings.
**Why:** JavaScript numbers cannot losslessly represent every `UInt64`.
**Consequence:** other platforms parse unsigned 64-bit strings and reproduce modulo-overflow semantics.

## ADR-010 — Explicit digital claim responses

**Decision:** all three eligible opponents respond to a discard before deterministic resolution; Mahjong outranks exposure, then counterclockwise seat distance applies.
**Why:** networking/UI timing must never decide priority.
**Status:** collection of explicit responses and equal-claim tie handling are educational-practice synchronization policies pending primary-source review.

## ADR-011 — Pure HandEvaluation module

**Decision:** hand grammar, dataset validation, exact/partial solver, ranking, availability, and contribution analysis live in a pure `HandEvaluation` target depending only on `Core` and `Domain`; the reducer receives an injected adapter.
**Why:** keeps mathematical evaluation portable and testable while preventing pattern data from coupling into state transitions or UI.
**Consequence:** official providers remain a separate legal/licensing decision; the default reducer validator remains fail-closed.

## ADR-012 — Exhaustive small-hand constraint search

**Decision:** Phase 1B uses deterministic backtracking over physical tile subsets with canonical output rather than a premature optimized solver.
**Why:** American hands contain only 14 tiles, and auditable exact joker allocation is more important than speculative throughput.
**Consequence:** benchmarked partial evaluation may need memoization after larger datasets exist; any optimization requires differential tests.
