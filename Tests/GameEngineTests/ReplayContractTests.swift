import Foundation
import Testing
@testable import Domain
@testable import GameEngine

@Test func replayRoundTripsWithoutLosingActions() throws {
    let replay = GameReplay(
        rulesetVersion: .init(identifier: "american-practice", revision: 1),
        seed: 42,
        actions: [.init(sequence: 0, action: .beginGame)]
    )
    let data = try JSONEncoder().encode(replay)
    #expect(try JSONDecoder().decode(GameReplay.self, from: data) == replay)
}

@Test func snapshotStartsInExplicitSetupPhase() {
    let state = GameSnapshot(rulesetVersion: .init(identifier: "american-practice", revision: 1), seed: 7)
    #expect(state.phase == .setup)
    #expect(state.schemaVersion == 1)
}

