import Foundation
import Testing
import Domain
import GameEngine
@testable import Rulesets

@Test func playerProjectionHidesOpponentTilesWallOrderAndOtherSelections() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 901)
    var state = initial
    var events = initialEvents
    _ = try selectFirstPass(seat: .east, count: 3, engine: engine, state: &state, events: &events)
    let southView = engine.playerVisibleState(for: .south, in: state)
    let encoded = String(decoding: try PortableGameCodec.encode(southView), as: UTF8.self)
    for seat in [PlayerSeat.east, .west, .north] {
        for tile in state.hands[seat]!.concealedTiles {
            #expect(!encoded.contains(tile.id.rawValue))
        }
    }
    for tile in state.wall {
        #expect(!encoded.contains(tile.id.rawValue))
    }
    guard case .charleston = southView.phase else { Issue.record("Expected public Charleston phase"); return }
    #expect(southView.ownPendingCharlestonTileIDs.isEmpty)
}

@Test func directExecutionAndEventReplayProduceIdenticalState() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 902)
    var state = initial
    var events = initialEvents
    try completeCharlestonWithoutSecond(engine: engine, state: &state, events: &events)
    let dealer = state.dealer!
    try apply(.discard(seat: dealer, tileID: state.hands[dealer]!.concealedTiles[0].id), engine: engine, state: &state, events: &events)
    guard case let .awaitingClaims(window) = state.phase else { Issue.record("Expected claim window"); return }
    for seat in window.eligibleSeats {
        try apply(.passClaim(seat: seat), engine: engine, state: &state, events: &events)
    }
    let replayed = try engine.replay(events)
    #expect(replayed == state)
    #expect(engine.conservationReport(for: replayed).isValid)
}

@Test func replayRejectsSequenceAndRulesetMismatches() throws {
    let (engine, _, events) = try startGame(seed: 903)
    let first = events[0]
    let wrongSequence = GameEventEnvelope(id: first.id, sequence: 2, rulesetVersion: first.rulesetVersion, actor: first.actor, payload: first.payload)
    #expect(throws: RuleViolation.self) { try engine.replay([wrongSequence]) }
    let wrongRules = GameEventEnvelope(id: first.id, sequence: 1, rulesetVersion: .init(identifier: "other", revision: 1), actor: first.actor, payload: first.payload)
    #expect(throws: RuleViolation.self) { try engine.replay([wrongRules]) }
}

@Test func snapshotAndReplayRoundTripThroughPortableJSON() throws {
    let (engine, state, events) = try startGame(seed: UInt64.max)
    let snapshotData = try PortableGameCodec.encode(state, prettyPrinted: true)
    let snapshotText = String(decoding: snapshotData, as: UTF8.self)
    #expect(snapshotText.contains("0xffffffffffffffff"))
    let restored = try engine.restore(from: snapshotData)
    #expect(restored == state)

    let replay = GameReplay(rulesetVersion: AmericanPracticeRuleset.version, events: events)
    let replayData = try PortableGameCodec.encode(replay, prettyPrinted: true)
    let decoded = try PortableGameCodec.decode(GameReplay.self, from: replayData)
    #expect(decoded == replay)
    #expect(try engine.replay(decoded.events) == state)
}

@Test func incompatibleSnapshotIsRejected() throws {
    let (engine, state, _) = try startGame(seed: 904)
    let incompatible = GameSnapshot(
        schemaVersion: 999,
        rulesetVersion: state.rulesetVersion,
        configuration: state.configuration,
        phase: state.phase,
        dealer: state.dealer,
        hands: state.hands,
        wall: state.wall,
        discards: state.discards,
        eventSequence: state.eventSequence
    )
    let data = try PortableGameCodec.encode(incompatible)
    #expect(throws: RuleViolation.self) { try engine.restore(from: data) }
}

@Test func legalActionGeneratorTracksPhaseAndPlayer() throws {
    let (engine, initial, _) = try startGame(seed: 905)
    let eastActions = engine.legalActions(in: initial, for: .east)
    #expect(eastActions.map(\.kind) == [.selectCharlestonPass])
    #expect(eastActions[0].requiredTileCount == 3)
    #expect(eastActions[0].selectableTileIDs.allSatisfy { id in initial.hands[.east]!.concealedTiles.first(where: { $0.id == id })?.identity != .joker })
}

@Test func randomizedAllPassGamesPreserveInvariantsAcrossFiftySeeds() throws {
    var totalActions = 0
    var totalEvents = 0
    for seed in UInt64(0)..<50 {
        let (engine, initial, initialEvents) = try startGame(seed: seed, dealerSelection: .seeded)
        var state = initial
        var events = initialEvents
        totalActions += 1
        totalEvents += initialEvents.count

        func run(_ action: GameAction) throws {
            let transition = try apply(action, engine: engine, state: &state, events: &events)
            totalActions += 1
            totalEvents += transition.events.count
            #expect(engine.conservationReport(for: state).isValid, "Conservation failed for seed \(seed)")
        }

        while true {
            switch state.phase {
            case let .charleston(value):
                for seat in PlayerSeat.allCases where value.pendingSelections[seat] == nil {
                    let ids = state.hands[seat]!.concealedTiles.filter { $0.identity != .joker }.prefix(3).map(\.id)
                    try run(.selectCharlestonPass(seat: seat, tileIDs: ids))
                }
            case let .optionalCharlestonVote(votes):
                for seat in PlayerSeat.allCases where votes[seat] == nil { try run(.voteForSecondCharleston(seat: seat, continuePassing: false)) }
            case let .courtesyNegotiation(proposals):
                for seat in PlayerSeat.allCases where proposals[seat] == nil { try run(.proposeCourtesyPass(seat: seat, count: 0)) }
            case let .awaitingDiscard(seat):
                try run(.discard(seat: seat, tileID: state.hands[seat]!.concealedTiles[0].id))
            case let .awaitingClaims(window):
                for seat in window.eligibleSeats where window.responses[seat] == nil { try run(.passClaim(seat: seat)) }
            case let .awaitingDraw(seat):
                try run(.draw(seat: seat))
            case .completed(.wallExhausted):
                #expect(engine.conservationReport(for: state).isValid)
                break
            case .completed:
                Issue.record("All-pass simulation should end only by wall exhaustion")
                break
            case .courtesySelection, .notStarted:
                Issue.record("Unexpected simulation phase")
                break
            }
            if case .completed = state.phase { break }
        }
        #expect(try engine.replay(events) == state)
    }
    print("PHASE1A_SIMULATION seeds=50 actions=\(totalActions) events=\(totalEvents) invariantFailures=0")
    #expect(totalActions == 26_050)
    #expect(totalEvents > totalActions)
}
