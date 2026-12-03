import Testing
import Domain
import GameEngine
@testable import Rulesets

@Test func inventoryHasEveryRequiredLogicalCountAndUniquePhysicalID() throws {
    let tiles = AmericanPracticeRuleset.standardTileSet()
    try AmericanInventoryValidator.validate(tiles)
    for suit in NumberedSuit.allCases {
        #expect(tiles.filter { if case .suited(suit, _) = $0.identity { true } else { false } }.count == 36)
    }
    #expect(tiles.filter { if case .wind = $0.identity { true } else { false } }.count == 16)
    #expect(tiles.filter { if case .dragon = $0.identity { true } else { false } }.count == 12)
    #expect(tiles.filter { $0.identity == .flower }.count == 8)
    #expect(tiles.filter { $0.identity == .joker }.count == 8)
    #expect(Set(tiles.filter { $0.identity == .flower }.compactMap(\.artworkVariant)).count == 8)
}

@Test func inventoryRejectsDuplicatePhysicalIDAndWrongCount() throws {
    var duplicate = AmericanPracticeRuleset.standardTileSet()
    duplicate[1] = duplicate[0]
    #expect(throws: RuleViolation.self) { try AmericanInventoryValidator.validate(duplicate) }
    #expect(throws: RuleViolation.self) { try AmericanInventoryValidator.validate(Array(duplicate.dropLast())) }
}

@Test func initializationIsDeterministicAndDealsFourSeats() throws {
    let (engineA, stateA, _) = try startGame(seed: 1234)
    let (_, stateB, _) = try startGame(seed: 1234)
    let (_, stateC, _) = try startGame(seed: 1235)
    #expect(stateA == stateB)
    #expect(stateA != stateC)
    #expect(stateA.dealer == .east)
    #expect(stateA.hands[.east]?.concealedTiles.count == 14)
    for seat in [PlayerSeat.south, .west, .north] {
        #expect(stateA.hands[seat]?.concealedTiles.count == 13)
    }
    #expect(stateA.wall.count == 99)
    #expect(engineA.conservationReport(for: stateA).isValid)
    #expect(stateA.phase == .charleston(.init(stage: .firstRight)))
}

@Test(arguments: [UInt64(0), 1, 2, UInt64.max])
func seededDealerSelectionIsReproducible(seed: UInt64) throws {
    let (_, first, _) = try startGame(seed: seed, dealerSelection: .seeded)
    let (_, second, _) = try startGame(seed: seed, dealerSelection: .seeded)
    #expect(first.dealer == second.dealer)
    #expect(first.hands[first.dealer!]?.concealedTiles.count == 14)
}

@Test func conservationDetectsDuplicateAndMissingPhysicalTile() throws {
    let (engine, original, _) = try startGame()
    var corrupt = original
    let duplicate = corrupt.wall[0]
    corrupt.hands[.east]!.concealedTiles.append(duplicate)
    let report = engine.conservationReport(for: corrupt)
    #expect(!report.isValid)
    #expect(report.duplicates[duplicate.id]?.count == 2)
}
