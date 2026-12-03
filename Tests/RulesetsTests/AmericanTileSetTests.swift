import Testing
@testable import Domain
@testable import Rulesets

@Test func standardAmericanPlayingSetHasExpectedCounts() {
    let tiles = AmericanPracticeRuleset.standardTileSet()
    #expect(tiles.count == 152)
    #expect(Set(tiles.map(\.id)).count == 152)
    #expect(tiles.filter { $0.identity == .joker }.count == 8)
    #expect(tiles.filter { if case .flower = $0.identity { true } else { false } }.count == 8)
}
