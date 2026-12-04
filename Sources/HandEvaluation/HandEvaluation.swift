import Foundation
import Core
import Domain

public enum HandEvaluationError: Error, Equatable, Sendable {
    case emptyDataset
    case duplicatePatternID(String)
    case unsupportedRuleset
    case invalidPattern(String)
}

public enum HandExplanationCode: String, Codable, Equatable, Sendable {
    case validWinningHand
    case incorrectTileCount
    case missingRequiredGroup
    case insufficientNaturalTiles
    case jokerNotAllowedInPair
    case incompatibleExposedGroup
    case concealedPatternHasExposure
    case suitConstraintViolation
    case knownInventoryInsufficient
    case noMatchingPattern
    case candidateNeedsAdditionalTiles
    case physicalTileDuplicated
}

public struct EvaluatableHand: Codable, Equatable, Sendable {
    public let concealedTiles: [TileInstance]
    public let exposedGroups: [ExposedGroup]
    public let claimedTile: TileInstance?
    public init(concealedTiles: [TileInstance], exposedGroups: [ExposedGroup] = [], claimedTile: TileInstance? = nil) {
        self.concealedTiles = concealedTiles
        self.exposedGroups = exposedGroups
        self.claimedTile = claimedTile
    }
    public var tileCount: Int { concealedTiles.count + exposedGroups.reduce(0) { $0 + $1.tiles.count } + (claimedTile == nil ? 0 : 1) }
}

public struct GroupAssignment: Codable, Equatable, Sendable {
    public let patternGroupID: String
    public let tileIDs: [TileInstanceID]
    public let representedIdentity: TileIdentity?
    public let jokerIDs: [TileInstanceID]
    public init(patternGroupID: String, tileIDs: [TileInstanceID], representedIdentity: TileIdentity?, jokerIDs: [TileInstanceID]) {
        self.patternGroupID = patternGroupID; self.tileIDs = tileIDs; self.representedIdentity = representedIdentity; self.jokerIDs = jokerIDs
    }
}

public struct HandEvaluationResult: Codable, Equatable, Sendable {
    public let patternID: String
    public let isComplete: Bool
    public let matchedNaturalTileIDs: [TileInstanceID]
    public let matchedJokerTileIDs: [TileInstanceID]
    public let unmatchedTileIDs: [TileInstanceID]
    public let missingTileCount: Int
    public let assignments: [GroupAssignment]
    public let explanations: [HandExplanationCode]
    public let score: Int
    public init(patternID: String, isComplete: Bool, matchedNaturalTileIDs: [TileInstanceID], matchedJokerTileIDs: [TileInstanceID], unmatchedTileIDs: [TileInstanceID], missingTileCount: Int, assignments: [GroupAssignment], explanations: [HandExplanationCode], score: Int) {
        self.patternID = patternID; self.isComplete = isComplete; self.matchedNaturalTileIDs = matchedNaturalTileIDs; self.matchedJokerTileIDs = matchedJokerTileIDs; self.unmatchedTileIDs = unmatchedTileIDs; self.missingTileCount = missingTileCount; self.assignments = assignments; self.explanations = explanations; self.score = score
    }
}

public struct CandidateRanking: Codable, Equatable, Sendable {
    public let result: HandEvaluationResult
    public let naturalMatchCount: Int
    public let jokerMatchCount: Int
    public let assignmentCount: Int
    public let availability: AvailabilityStatus
}

public struct EducationalScore: Codable, Equatable, Sendable {
    public let patternID: String
    public let baseValue: Int
    public let declarationModifier: Int
    public let total: Int
    public init(patternID: String, baseValue: Int, declarationModifier: Int = 0) { self.patternID = patternID; self.baseValue = baseValue; self.declarationModifier = declarationModifier; self.total = baseValue + declarationModifier }
}

public protocol HandScoringPolicy: Sendable {
    func score(pattern: HandPattern, result: HandEvaluationResult) -> EducationalScore
}

public struct EducationalPracticeScoringPolicy: HandScoringPolicy, Sendable {
    public init() {}
    public func score(pattern: HandPattern, result: HandEvaluationResult) -> EducationalScore { EducationalScore(patternID: pattern.id, baseValue: pattern.score) }
}

public enum AvailabilityStatus: String, Codable, Sendable { case structurallyIncompatible, impossibleKnownInventory, potentiallyAchievable, unknown }

public struct VisibleTileAvailability: Codable, Equatable, Sendable {
    public let remainingByIdentity: [String: Int]
    public let potentiallyClaimableByIdentity: [String: Int]
    public let knownUnavailableByIdentity: [String: Int]
    public let status: AvailabilityStatus
    public init(remainingByIdentity: [String: Int], potentiallyClaimableByIdentity: [String: Int] = [:], knownUnavailableByIdentity: [String: Int] = [:], status: AvailabilityStatus) { self.remainingByIdentity = remainingByIdentity; self.potentiallyClaimableByIdentity = potentiallyClaimableByIdentity; self.knownUnavailableByIdentity = knownUnavailableByIdentity; self.status = status }
}

public enum TileContribution: String, Codable, Sendable { case requiredTile, usefulNatural, usefulJoker, flexible, unmatched }
public struct TileContributionResult: Codable, Equatable, Sendable {
    public let tileID: TileInstanceID
    public let contribution: TileContribution
    public let patternIDs: [String]
    public init(tileID: TileInstanceID, contribution: TileContribution, patternIDs: [String]) { self.tileID = tileID; self.contribution = contribution; self.patternIDs = patternIDs }
}

public struct PatternDatasetValidator {
    public static func validate(_ patterns: [HandPattern], rulesetVersion: RulesetVersion = AmericanPracticeRulesetVersion.value) throws {
        guard !patterns.isEmpty else { throw HandEvaluationError.emptyDataset }
        var ids = Set<String>()
        for pattern in patterns {
            guard ids.insert(pattern.id).inserted else { throw HandEvaluationError.duplicatePatternID(pattern.id) }
            guard pattern.provenance == .originalEducationalPractice else { throw HandEvaluationError.invalidPattern("unauthorized provenance") }
            guard !pattern.groups.isEmpty, pattern.groups.map(\.count).reduce(0, +) == 14 else { throw HandEvaluationError.invalidPattern(pattern.id) }
            for group in pattern.groups {
                guard group.count == group.kind.tileCount, (1...6).contains(group.count), group.minimumNaturalTiles >= 0, group.minimumNaturalTiles <= group.count else { throw HandEvaluationError.invalidPattern(pattern.id) }
                if group.count < 3, group.jokerPolicy != .prohibited { throw HandEvaluationError.invalidPattern("joker policy for \(group.id)") }
            }
        }
        _ = rulesetVersion
    }
}

public enum AmericanPracticeRulesetVersion { public static let value = RulesetVersion(identifier: "american-practice", revision: 1) }

public struct HandEvaluator: Sendable {
    public let patterns: [HandPattern]
    public init(patterns: [HandPattern]) throws { try PatternDatasetValidator.validate(patterns); self.patterns = patterns }

    public func evaluate(_ hand: EvaluatableHand, patternID: String? = nil) -> [HandEvaluationResult] {
        patterns.filter { patternID == nil || $0.id == patternID }.compactMap { solve(pattern: $0, hand: hand, partial: false) }
    }

    public func evaluatePartial(_ hand: EvaluatableHand, patternID: String? = nil) -> [HandEvaluationResult] {
        patterns.filter { patternID == nil || $0.id == patternID }.compactMap { solve(pattern: $0, hand: hand, partial: true) }
    }

    public func rankCandidates(_ hand: EvaluatableHand, availability: VisibleTileAvailability? = nil) -> [CandidateRanking] {
        evaluatePartial(hand).map { result in
            CandidateRanking(result: result, naturalMatchCount: result.matchedNaturalTileIDs.count, jokerMatchCount: result.matchedJokerTileIDs.count, assignmentCount: result.assignments.count, availability: availability?.status ?? .unknown)
        }.sorted {
            if $0.result.missingTileCount != $1.result.missingTileCount { return $0.result.missingTileCount < $1.result.missingTileCount }
            if $0.naturalMatchCount != $1.naturalMatchCount { return $0.naturalMatchCount > $1.naturalMatchCount }
            if $0.jokerMatchCount != $1.jokerMatchCount { return $0.jokerMatchCount > $1.jokerMatchCount }
            return $0.result.patternID < $1.result.patternID
        }
    }

    public func availability(for hand: EvaluatableHand, publicDiscards: [DiscardRecord] = [], publicExposures: [ExposedGroup] = []) -> VisibleTileAvailability {
        var counts = Dictionary(uniqueKeysWithValues: TileIdentity.allKnown.map { ($0.code, 0) })
        for tile in AmericanPracticeInventory.all { counts[tile.identity.code, default: 0] += 1 }
        let discardCounts = Dictionary(grouping: publicDiscards.map(\.tile), by: \.identity.code).mapValues(\.count)
        for tile in hand.concealedTiles + hand.exposedGroups.flatMap(\.tiles) + (hand.claimedTile.map { [$0] } ?? []) + publicExposures.flatMap(\.tiles) where tile.identity != .joker { counts[tile.identity.code, default: 0] -= 1 }
        for discard in publicDiscards where discard.tile.identity != .joker { counts[discard.tile.identity.code, default: 0] -= 1 }
        let status: AvailabilityStatus = counts.values.contains(where: { $0 < 0 }) ? .impossibleKnownInventory : .potentiallyAchievable
        return VisibleTileAvailability(remainingByIdentity: counts, potentiallyClaimableByIdentity: discardCounts, status: status)
    }

    public func contributions(for hand: EvaluatableHand) -> [TileContributionResult] {
        let ranked = rankCandidates(hand)
        return (hand.concealedTiles + (hand.claimedTile.map { [$0] } ?? [])).map { tile in
            let supported = ranked.filter { $0.result.assignments.contains { $0.tileIDs.contains(tile.id) } }.map { $0.result.patternID }
            let role: TileContribution = tile.identity == .joker ? (supported.isEmpty ? .unmatched : .usefulJoker) : (supported.isEmpty ? .unmatched : supported.count > 1 ? .flexible : .usefulNatural)
            return TileContributionResult(tileID: tile.id, contribution: role, patternIDs: supported)
        }
    }

    private struct SearchResult { var assignments: [GroupAssignment]; var remaining: [TileInstance]; var bindings: [String: TileIdentity]; var missing: Int }

    private func solve(pattern: HandPattern, hand: EvaluatableHand, partial: Bool) -> HandEvaluationResult? {
        let allConcealed = hand.concealedTiles + (hand.claimedTile.map { [$0] } ?? [])
        let allIDs = allConcealed.map(\.id) + hand.exposedGroups.flatMap { $0.tiles.map(\.id) }
        guard Set(allIDs).count == allIDs.count else { return HandEvaluationResult(patternID: pattern.id, isComplete: false, matchedNaturalTileIDs: [], matchedJokerTileIDs: [], unmatchedTileIDs: allIDs, missingTileCount: 14, assignments: [], explanations: [.physicalTileDuplicated], score: pattern.score) }
        if !partial && hand.tileCount != 14 { return nil }
        if pattern.concealed && !hand.exposedGroups.isEmpty { return nil }
        let remaining = allConcealed
        guard let exposureAssignment = assignExposures(hand.exposedGroups, groups: pattern.groups, assignments: [], bindings: [:]) else { return nil }
        var assignments = exposureAssignment.assignments
        let bindings = exposureAssignment.bindings
        let usedGroupIDs = Set(assignments.map(\.patternGroupID))
        let concealedGroups = pattern.groups.filter { !usedGroupIDs.contains($0.id) }
        guard let best = search(groups: concealedGroups, tiles: remaining, bindings: bindings, partial: partial) else { return nil }
        assignments.append(contentsOf: best.assignments)
        let matchedIDs = assignments.flatMap(\.tileIDs)
        let matchedSet = Set(matchedIDs)
        let unmatched = allIDs.filter { !matchedSet.contains($0) }
        let missing = best.missing
        if !partial && (missing != 0 || !unmatched.isEmpty) { return nil }
        assignments = assignments.map { assignment in
            GroupAssignment(patternGroupID: assignment.patternGroupID, tileIDs: assignment.tileIDs.sorted { $0.rawValue < $1.rawValue }, representedIdentity: assignment.representedIdentity, jokerIDs: assignment.jokerIDs.sorted { $0.rawValue < $1.rawValue })
        }.sorted { $0.patternGroupID < $1.patternGroupID }
        let naturals = assignments.flatMap { assignment in assignment.tileIDs.filter { id in allConcealed.first(where: { $0.id == id })?.identity != .joker } }.sorted { $0.rawValue < $1.rawValue }
        let jokers = assignments.flatMap(\.jokerIDs).sorted { $0.rawValue < $1.rawValue }
        let canonicalUnmatched = unmatched.sorted { $0.rawValue < $1.rawValue }
        let explanation: [HandExplanationCode] = missing == 0 && unmatched.isEmpty ? [.validWinningHand] : [.candidateNeedsAdditionalTiles]
        return HandEvaluationResult(patternID: pattern.id, isComplete: missing == 0 && unmatched.isEmpty && hand.tileCount == 14, matchedNaturalTileIDs: naturals, matchedJokerTileIDs: jokers, unmatchedTileIDs: canonicalUnmatched, missingTileCount: missing, assignments: assignments, explanations: explanation, score: pattern.score)
    }

    private func assignExposures(_ exposures: [ExposedGroup], groups: [PatternGroup], assignments: [GroupAssignment], bindings: [String: TileIdentity]) -> (assignments: [GroupAssignment], bindings: [String: TileIdentity])? {
        guard let exposure = exposures.first else { return (assignments, bindings) }
        for group in groups where group.count == exposure.tiles.count && group.exposurePolicy == .concealedOrExposed && !assignments.contains(where: { $0.patternGroupID == group.id }) {
            guard let match = match(group: group, tiles: exposure.tiles, bindings: bindings, partial: false) else { continue }
            if let result = assignExposures(Array(exposures.dropFirst()), groups: groups, assignments: assignments + [match.assignment], bindings: match.bindings) { return result }
        }
        return nil
    }

    private func search(groups: [PatternGroup], tiles: [TileInstance], bindings: [String: TileIdentity], partial: Bool) -> SearchResult? {
        guard let group = groups.first else { return SearchResult(assignments: [], remaining: tiles, bindings: bindings, missing: 0) }
        let rest = Array(groups.dropFirst())
        var best: SearchResult?
        for subset in subsets(of: tiles, maxCount: group.count) {
            if !partial && subset.count != group.count { continue }
            guard let match = match(group: group, tiles: subset, bindings: bindings, partial: partial) else { continue }
            let unused = tiles.filter { tile in !subset.contains(where: { $0.id == tile.id }) }
            guard let tail = search(groups: rest, tiles: unused, bindings: match.bindings, partial: partial) else { continue }
            let candidate = SearchResult(assignments: [match.assignment] + tail.assignments, remaining: tail.remaining, bindings: tail.bindings, missing: match.missing + tail.missing)
            if best == nil || candidate.missing < best!.missing || (candidate.missing == best!.missing && candidate.assignments.flatMap(\.tileIDs).count > best!.assignments.flatMap(\.tileIDs).count) { best = candidate }
        }
        return best
    }

    private func subsets(of tiles: [TileInstance], maxCount: Int) -> [[TileInstance]] {
        var output: [[TileInstance]] = [[]]
        for tile in tiles { for current in output where current.count < maxCount { output.append(current + [tile]) } }
        return output
    }

    private func match(group: PatternGroup, tiles: [TileInstance], bindings: [String: TileIdentity], partial: Bool) -> (assignment: GroupAssignment, bindings: [String: TileIdentity], missing: Int)? {
        if tiles.isEmpty && !partial { return nil }
        let jokers = tiles.filter { $0.identity == .joker }
        let naturals = tiles.filter { $0.identity != .joker }
        guard group.jokerPolicy == .groupsOfThreeOrMore || jokers.isEmpty else { return nil }
        if group.count < 3 && !jokers.isEmpty { return nil }
        guard naturals.map(\.identity).allSatisfy({ $0 == naturals.first?.identity }) else { return nil }
        let identity = naturals.first?.identity
        if !partial && naturals.count < group.minimumNaturalTiles { return nil }
        if !partial && tiles.count != group.count { return nil }
        if let identity, !constraint(group.constraint, identity: identity, bindings: bindings) { return nil }
        var next = bindings
        if let identity { next[group.id] = identity }
        let missing = max(0, group.count - tiles.count)
        let assignment = GroupAssignment(patternGroupID: group.id, tileIDs: tiles.map(\.id), representedIdentity: identity, jokerIDs: jokers.map(\.id))
        return (assignment, next, missing)
    }

    private func constraint(_ constraint: PatternConstraint, identity: TileIdentity, bindings: [String: TileIdentity]) -> Bool {
        switch constraint {
        case .exact(let expected): return identity == expected
        case .anySuited: if case .suited = identity { return true }; return false
        case .anyWind: if case .wind = identity { return true }; return false
        case .anyDragon: if case .dragon = identity { return true }; return false
        case .flower: return identity == .flower
        case .sameSuit(let ref): guard case let .suited(suit, _) = identity, case let .suited(refSuit, _) = bindings[ref] else { return false }; return suit == refSuit
        case .differentSuit(let ref): guard case let .suited(suit, _) = identity, case let .suited(refSuit, _) = bindings[ref] else { return false }; return suit != refSuit
        case .suitedRank(let rank, let ref): guard case let .suited(suit, actualRank) = identity, actualRank == rank else { return false }; if let ref { guard case let .suited(refSuit, _) = bindings[ref] else { return false }; return suit == refSuit }; return true
        case .associatedDragon(let ref): guard case let .dragon(dragon) = identity, case let .suited(suit, _) = bindings[ref] else { return false }; return dragon.associatedSuit == suit
        }
    }
}

private extension TileIdentity {
    static var allKnown: [TileIdentity] { NumberedSuit.allCases.flatMap { suit in (1...9).map { .suited(suit, rank: $0) } } + Wind.allCases.map(TileIdentity.wind) + Dragon.allCases.map(TileIdentity.dragon) + [.flower, .joker] }
}

private enum AmericanPracticeInventory { static let all = AmericanPracticeRulesetInventory.make() }
private enum AmericanPracticeRulesetInventory {
    static func make() -> [TileInstance] {
        var result: [TileInstance] = []
        func add(_ identity: TileIdentity, _ count: Int) { for i in 1...count { result.append(TileInstance(id: TileInstanceID(rawValue: "\(identity.code)-\(i)"), identity: identity)) } }
        for suit in NumberedSuit.allCases { for rank in 1...9 { add(.suited(suit, rank: rank), 4) } }
        for wind in Wind.allCases { add(.wind(wind), 4) }; for dragon in Dragon.allCases { add(.dragon(dragon), 4) }
        for i in 1...8 { result.append(TileInstance(id: TileInstanceID(rawValue: "flower-\(i)"), identity: .flower)) }; add(.joker, 8); return result
    }
}

public struct EducationalPracticePatternProvider: HandPatternProvider, Sendable {
    public let datasetID = "mahjdojo-educational-practice-v1"
    public let rulesetVersion = AmericanPracticeRulesetVersion.value
    public let provenance: PatternProvenance = .originalEducationalPractice
    public init() {}
    public func patterns() async throws -> [HandPattern] { Self.patterns }
    public static let patterns: [HandPattern] = [
        HandPattern(id: "practice-dots-1234-pair5", title: "Dots Staircase", concealed: false, groups: [
            PatternGroup(id: "g1", count: 3, constraint: .exact(.suited(.dots, rank: 1))), PatternGroup(id: "g2", count: 3, constraint: .exact(.suited(.dots, rank: 2))), PatternGroup(id: "g3", count: 3, constraint: .exact(.suited(.dots, rank: 3))), PatternGroup(id: "g4", count: 3, constraint: .exact(.suited(.dots, rank: 4))), PatternGroup(id: "g5", count: 2, constraint: .exact(.suited(.dots, rank: 5)), jokerPolicy: .prohibited)
        ], score: 25, educationalDescription: "Four consecutive dot pungs and a natural five-dot pair.", skillTags: ["groups", "dots"]),
        HandPattern(id: "practice-dragons-winds", title: "Dragons and Winds", concealed: false, groups: [
            PatternGroup(id: "red", count: 3, constraint: .exact(.dragon(.red))), PatternGroup(id: "green", count: 3, constraint: .exact(.dragon(.green))), PatternGroup(id: "white", count: 3, constraint: .exact(.dragon(.white))), PatternGroup(id: "east", count: 3, constraint: .exact(.wind(.east))), PatternGroup(id: "pair", count: 2, constraint: .exact(.wind(.south)), jokerPolicy: .prohibited)
        ], score: 30, educationalDescription: "Three dragon pungs, an east pung, and a natural south pair.", skillTags: ["honors", "jokers"]),
        HandPattern(id: "practice-same-suit-ranks", title: "Same-Suit Ranks", concealed: true, groups: [
            PatternGroup(id: "one", count: 3, constraint: .suitedRank(rank: 1, referenceGroupID: nil)), PatternGroup(id: "two", count: 3, constraint: .suitedRank(rank: 2, referenceGroupID: "one")), PatternGroup(id: "three", count: 3, constraint: .suitedRank(rank: 3, referenceGroupID: "one")), PatternGroup(id: "four", count: 3, constraint: .suitedRank(rank: 4, referenceGroupID: "one")), PatternGroup(id: "pair", count: 2, constraint: .suitedRank(rank: 5, referenceGroupID: "one"), jokerPolicy: .prohibited)
        ], score: 35, educationalDescription: "A concealed one-through-five same-suit structure.", difficulty: "developing", skillTags: ["suits", "concealed"])
    ]
}

public struct HandPatternDataset: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public let datasetID: String
    public let rulesetVersion: RulesetVersion
    public let provenance: PatternProvenance
    public let licenseRecordID: String?
    public let patterns: [HandPattern]
    public init(schemaVersion: Int = 2, datasetID: String, rulesetVersion: RulesetVersion, provenance: PatternProvenance, licenseRecordID: String? = nil, patterns: [HandPattern]) throws {
        guard schemaVersion == 2 else { throw HandEvaluationError.invalidPattern("schema version") }
        if provenance == .licensedAnnualCard && licenseRecordID == nil { throw HandEvaluationError.invalidPattern("licensed dataset requires license record") }
        try PatternDatasetValidator.validate(patterns, rulesetVersion: rulesetVersion)
        self.schemaVersion = schemaVersion; self.datasetID = datasetID; self.rulesetVersion = rulesetVersion; self.provenance = provenance; self.licenseRecordID = licenseRecordID; self.patterns = patterns
    }
}

public struct JSONHandPatternProvider: HandPatternProvider, Sendable {
    public let datasetID: String
    public let rulesetVersion: RulesetVersion
    public let provenance: PatternProvenance
    private let dataset: HandPatternDataset
    public init(data: Data) throws {
        let decoded = try JSONDecoder().decode(HandPatternDataset.self, from: data)
        self.dataset = decoded; datasetID = decoded.datasetID; rulesetVersion = decoded.rulesetVersion; provenance = decoded.provenance
    }
    public init(dataset: HandPatternDataset) { self.dataset = dataset; datasetID = dataset.datasetID; rulesetVersion = dataset.rulesetVersion; provenance = dataset.provenance }
    public func patterns() async throws -> [HandPattern] { dataset.patterns }
}
