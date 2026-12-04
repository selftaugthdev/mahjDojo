import XCTest
import Domain
import GameEngine
import HandEvaluation
import Rulesets

final class HandEvaluationTests: XCTestCase {
    private let tiles = AmericanPracticeRuleset.standardTileSet()

    private func tile(_ identity: TileIdentity, copy: Int = 1) -> TileInstance {
        tiles.first { $0.identity == identity && $0.id.rawValue.hasSuffix("-\(copy)") }!
    }

    private func dotsStaircase() -> [TileInstance] {
        [1, 2, 3, 4].flatMap { rank in (1...3).map { tile(.suited(.dots, rank: rank), copy: $0) } } + [tile(.suited(.dots, rank: 5), copy: 1), tile(.suited(.dots, rank: 5), copy: 2)]
    }

    func testEducationalDatasetIsOriginalAndValidates() async throws {
        let provider = EducationalPracticePatternProvider()
        let patterns = try await provider.patterns()
        XCTAssertEqual(provider.provenance, .originalEducationalPractice)
        XCTAssertEqual(patterns.count, 3)
        XCTAssertNoThrow(try PatternDatasetValidator.validate(patterns))
        XCTAssertEqual(patterns.map(\.groups).map { $0.map(\.count).reduce(0, +) }, [14, 14, 14])
    }

    func testExactValidationAndRackPermutationInvariance() throws {
        let evaluator = try HandEvaluator(patterns: EducationalPracticePatternProvider.patterns)
        let hand = EvaluatableHand(concealedTiles: dotsStaircase())
        let result = try XCTUnwrap(evaluator.evaluate(hand, patternID: "practice-dots-1234-pair5").first)
        XCTAssertTrue(result.isComplete)
        XCTAssertEqual(result.missingTileCount, 0)
        XCTAssertEqual(result.matchedJokerTileIDs.count, 0)
        XCTAssertEqual(result.unmatchedTileIDs, [])
        for permutation in 0..<12 {
            let shuffled = hand.concealedTiles.sorted { (($0.id.rawValue.hashValue &+ permutation) % 7) < (($1.id.rawValue.hashValue &+ permutation) % 7) }
            XCTAssertEqual(evaluator.evaluate(EvaluatableHand(concealedTiles: shuffled), patternID: result.patternID).first, result)
        }
    }

    func testJokerCannotCompletePairButCanCompletePung() throws {
        let evaluator = try HandEvaluator(patterns: EducationalPracticePatternProvider.patterns)
        var hand = dotsStaircase()
        hand[12] = tile(.joker, copy: 1)
        XCTAssertTrue(evaluator.evaluate(EvaluatableHand(concealedTiles: hand), patternID: "practice-dots-1234-pair5").isEmpty)
        let partial = EvaluatableHand(concealedTiles: [tile(.suited(.dots, rank: 1), copy: 1), tile(.suited(.dots, rank: 1), copy: 2), tile(.joker, copy: 1)])
        let result = try XCTUnwrap(evaluator.evaluatePartial(partial, patternID: "practice-dots-1234-pair5").first)
        XCTAssertTrue(result.matchedJokerTileIDs.contains(tile(.joker, copy: 1).id))
    }

    func testSameSuitConstraintAndConcealedExposureRule() throws {
        let evaluator = try HandEvaluator(patterns: EducationalPracticePatternProvider.patterns)
        let sameSuit = [1, 2, 3, 4].flatMap { rank in (1...3).map { tile(.suited(.bams, rank: rank), copy: $0) } } + [tile(.suited(.bams, rank: 5), copy: 1), tile(.suited(.bams, rank: 5), copy: 2)]
        XCTAssertTrue(evaluator.evaluate(EvaluatableHand(concealedTiles: sameSuit), patternID: "practice-same-suit-ranks").first?.isComplete == true)
        let exposure = ExposedGroup(id: ExposedGroupID(rawValue: "g"), kind: .pung, tiles: [tile(.suited(.bams, rank: 1), copy: 1), tile(.suited(.bams, rank: 1), copy: 2), tile(.suited(.bams, rank: 1), copy: 3)], sourceSeat: .south, claimedTileID: nil)
        XCTAssertTrue(evaluator.evaluate(EvaluatableHand(concealedTiles: Array(sameSuit.dropFirst(3)), exposedGroups: [exposure]), patternID: "practice-same-suit-ranks").isEmpty)
    }

    func testPartialMetricsAndDeterministicRanking() throws {
        let evaluator = try HandEvaluator(patterns: EducationalPracticePatternProvider.patterns)
        let hand = EvaluatableHand(concealedTiles: Array(dotsStaircase().prefix(11)))
        let ranked = evaluator.rankCandidates(hand)
        XCTAssertFalse(ranked.isEmpty)
        XCTAssertEqual(ranked, evaluator.rankCandidates(hand))
        XCTAssertGreaterThanOrEqual(ranked[0].result.missingTileCount, 1)
        XCTAssertTrue(ranked[0].result.explanations.contains(.candidateNeedsAdditionalTiles))
    }

    func testAvailabilityAndContributionRespectVisibleInformation() throws {
        let evaluator = try HandEvaluator(patterns: EducationalPracticePatternProvider.patterns)
        let hand = EvaluatableHand(concealedTiles: dotsStaircase())
        let discard = DiscardRecord(id: DiscardID(rawValue: "d1"), tile: tile(.suited(.dots, rank: 5), copy: 3), seat: .south, sequence: 1)
        let availability = evaluator.availability(for: hand, publicDiscards: [discard])
        XCTAssertEqual(availability.remainingByIdentity["dots-5"], 1)
        let contributions = evaluator.contributions(for: EvaluatableHand(concealedTiles: Array(hand.concealedTiles.prefix(3))))
        XCTAssertFalse(contributions.isEmpty)
    }

    func testDatasetAndPatternRoundTripThroughPortableJSON() async throws {
        let data = try JSONEncoder().encode(EducationalPracticePatternProvider.patterns)
        let decoded = try JSONDecoder().decode([HandPattern].self, from: data)
        XCTAssertEqual(decoded, EducationalPracticePatternProvider.patterns)
        let dataset = try HandPatternDataset(datasetID: "test-v1", rulesetVersion: AmericanPracticeRuleset.version, provenance: .originalEducationalPractice, patterns: EducationalPracticePatternProvider.patterns)
        let datasetData = try JSONEncoder().encode(dataset)
        let provider = try JSONHandPatternProvider(data: datasetData)
        XCTAssertEqual(provider.datasetID, "test-v1")
        let loaded = try await provider.patterns()
        XCTAssertEqual(loaded, EducationalPracticePatternProvider.patterns)
    }

    func testPortableConformanceFixturesAreValidJSON() throws {
        for name in ["pattern-dots-staircase-v1", "invalid-joker-pair-v1", "partial-dots-v1", "exposure-incompatible-v1", "ranking-determinism-v1"] {
            let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json"))
            let data = try Data(contentsOf: url)
            XCTAssertNotNil(try JSONSerialization.jsonObject(with: data))
        }
    }

    func testEducationalValidatorIntegratesWithGameBoundary() throws {
        let validator = try EducationalWinningHandValidator()
        let winning = dotsStaircase()
        let remainder = tiles.filter { candidate in !winning.contains(where: { winningTile in winningTile.id == candidate.id }) }
        let hands = Dictionary(uniqueKeysWithValues: PlayerSeat.allCases.map { ($0, $0 == .east ? PlayerHand(concealedTiles: winning) : PlayerHand()) })
        let state = GameSnapshot(rulesetVersion: AmericanPracticeRuleset.version, phase: .awaitingDiscard(.east), hands: hands, wall: remainder)
        XCTAssertEqual(validator.patternIDForMahjong(seat: .east, claimedTile: nil, in: state), "practice-dots-1234-pair5")
        let engine = try AmericanGameEngine.educationalPractice()
        let transition = try engine.perform(.declareMahjong(seat: .east), on: state)
        let expectedPhase: GamePhase = .completed(.mahjong(winner: .east, patternID: "practice-dots-1234-pair5"))
        XCTAssertEqual(transition.state.phase, expectedPhase)
        let invalidState = GameSnapshot(rulesetVersion: AmericanPracticeRuleset.version, phase: .awaitingDiscard(.east), hands: Dictionary(uniqueKeysWithValues: PlayerSeat.allCases.map { ($0, $0 == .east ? PlayerHand(concealedTiles: Array(winning.dropLast()) + [tile(.suited(.bams, rank: 9), copy: 1)]) : PlayerHand()) }), wall: remainder)
        XCTAssertThrowsError(try engine.perform(.declareMahjong(seat: .east), on: invalidState))
    }

    func testControlledEducationalDeclarationSimulationCorpus() throws {
        let engine = try AmericanGameEngine.educationalPractice()
        let winning = dotsStaircase()
        let remainder = tiles.filter { candidate in !winning.contains(where: { winningTile in winningTile.id == candidate.id }) }
        let hands = Dictionary(uniqueKeysWithValues: PlayerSeat.allCases.map { ($0, $0 == .east ? PlayerHand(concealedTiles: winning) : PlayerHand()) })
        let validator = GameStateInvariantValidator(expectedInventory: tiles)
        for seed in 0..<25 {
            let offset = seed % remainder.count
            let wall = Array(remainder.dropFirst(offset) + remainder.prefix(offset))
            let state = GameSnapshot(rulesetVersion: AmericanPracticeRuleset.version, phase: .awaitingDiscard(.east), hands: hands, wall: wall)
            let transition = try engine.perform(.declareMahjong(seat: .east), on: state)
            XCTAssertEqual(transition.state.phase, .completed(.mahjong(winner: .east, patternID: "practice-dots-1234-pair5")))
            XCTAssertTrue(validator.tileConservation(in: transition.state).isValid)
        }
    }

    func testReferenceSolverAgreesForConcretePattern() throws {
        let evaluator = try HandEvaluator(patterns: EducationalPracticePatternProvider.patterns)
        let pattern = EducationalPracticePatternProvider.patterns[0]
        for shift in 0..<20 {
            let hand = EvaluatableHand(concealedTiles: dotsStaircase().rotated(by: shift))
            let expected = referenceDotsStaircase(hand.concealedTiles)
            XCTAssertEqual(!evaluator.evaluate(hand, patternID: pattern.id).isEmpty, expected)
        }
        var invalid = dotsStaircase()
        invalid[0] = tile(.suited(.bams, rank: 1), copy: 1)
        XCTAssertFalse(referenceDotsStaircase(invalid))
        XCTAssertTrue(evaluator.evaluate(EvaluatableHand(concealedTiles: invalid), patternID: pattern.id).isEmpty)
    }

    func testExactEvaluationBenchmark() throws {
        let evaluator = try HandEvaluator(patterns: EducationalPracticePatternProvider.patterns)
        let hand = EvaluatableHand(concealedTiles: dotsStaircase())
        measure { _ = evaluator.evaluate(hand) }
    }
}

private func referenceDotsStaircase(_ tiles: [TileInstance]) -> Bool {
    guard tiles.count == 14, Set(tiles.map(\.id)).count == 14 else { return false }
    var required: [TileIdentity: Int] = [:]
    for rank in 1...4 { required[.suited(.dots, rank: rank)] = 3 }
    required[.suited(.dots, rank: 5)] = 2
    var actual: [TileIdentity: Int] = [:]
    for tile in tiles { guard tile.identity != .joker else { return false }; actual[tile.identity, default: 0] += 1 }
    return actual == required
}


private extension Array {
    func rotated(by offset: Int) -> [Element] {
        guard !isEmpty else { return self }
        let amount = offset % count
        return Array(dropFirst(amount) + prefix(amount))
    }
}
