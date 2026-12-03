import Foundation
import Testing
import Core
import Domain
import GameEngine
@testable import Rulesets

private struct RNGFixture: Decodable {
    let seed: String
    let outputs: [String]
}

private struct InitializationFixture: Decodable {
    let seed: String
    let hands: [String: [String]]
    let wallCount: Int
    let wallPrefix: [String]
    let wallSuffix: [String]
}

private func fixtureData(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json"))
    return try Data(contentsOf: url)
}

@Test func splitMixFixtureMatchesSwiftImplementation() throws {
    let fixture = try JSONDecoder().decode(RNGFixture.self, from: fixtureData("splitmix64-v1"))
    let seed = try #require(UInt64(fixture.seed.dropFirst(2), radix: 16))
    var generator = SeededGenerator(seed: seed)
    let actual = fixture.outputs.map { _ in String(format: "0x%016llx", generator.next()) }
    #expect(actual == fixture.outputs)
}

@Test func initializationFixtureMatchesSwiftEngine() throws {
    let fixture = try JSONDecoder().decode(InitializationFixture.self, from: fixtureData("initialization-seed-0-v1"))
    let seed = try #require(UInt64(fixture.seed.dropFirst(2), radix: 16))
    let (_, state, _) = try startGame(seed: seed, dealerSelection: .fixed(.east))
    for seat in PlayerSeat.allCases {
        #expect(state.hands[seat]!.concealedTiles.map(\.id.rawValue) == fixture.hands[seat.rawValue])
    }
    #expect(state.wall.count == fixture.wallCount)
    #expect(state.wall.prefix(fixture.wallPrefix.count).map(\.id.rawValue) == fixture.wallPrefix)
    #expect(state.wall.suffix(fixture.wallSuffix.count).map(\.id.rawValue) == fixture.wallSuffix)
}
