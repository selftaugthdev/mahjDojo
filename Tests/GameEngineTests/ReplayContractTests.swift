import Foundation
import Testing
@testable import Domain
@testable import GameEngine

@Test func replayRoundTripsWithoutLosingActions() throws {
    let replay = GameReplay(
        rulesetVersion: .init(identifier: "american-practice", revision: 1),
        events: []
    )
    let data = try JSONEncoder().encode(replay)
    #expect(try JSONDecoder().decode(GameReplay.self, from: data) == replay)
}

@Test func snapshotStartsInExplicitSetupPhase() {
    let state = GameSnapshot(rulesetVersion: .init(identifier: "american-practice", revision: 1))
    #expect(state.phase == .notStarted)
    #expect(state.schemaVersion == 1)
}
