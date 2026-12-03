import Testing
import Domain
import GameEngine
@testable import Rulesets

@Test func firstCharlestonUsesRightAcrossLeftAndConservesTiles() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 88)
    var state = initial
    var events = initialEvents
    let expectedStages: [CharlestonStage] = [.firstRight, .firstAcross, .firstLeft]
    for expected in expectedStages {
        guard case let .charleston(before) = state.phase else { Issue.record("Expected Charleston"); return }
        #expect(before.stage == expected)
        let eastIDs = Set(try selectFirstPass(seat: .east, count: 3, engine: engine, state: &state, events: &events))
        for seat in [PlayerSeat.south, .west, .north] {
            _ = try selectFirstPass(seat: seat, count: 3, engine: engine, state: &state, events: &events)
        }
        #expect(engine.conservationReport(for: state).isValid)
        let recipient = expected.recipient(for: .east)
        #expect(eastIDs.isSubset(of: Set(state.hands[recipient]!.concealedTiles.map(\.id))))
    }
    #expect(state.phase == .optionalCharlestonVote([:]))
}

@Test func committedSelectionsStayHiddenAndTransferSimultaneously() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 19)
    var state = initial
    var events = initialEvents
    let ids = try selectFirstPass(seat: .east, count: 3, engine: engine, state: &state, events: &events)
    #expect(state.hands[.north]!.concealedTiles.allSatisfy { !ids.contains($0.id) })
    let eastView = engine.playerVisibleState(for: .east, in: state)
    let southView = engine.playerVisibleState(for: .south, in: state)
    #expect(Set(eastView.ownPendingCharlestonTileIDs) == Set(ids))
    #expect(southView.ownPendingCharlestonTileIDs.isEmpty)
    for seat in [PlayerSeat.south, .west, .north] {
        _ = try selectFirstPass(seat: seat, count: 3, engine: engine, state: &state, events: &events)
    }
    #expect(Set(ids).isSubset(of: Set(state.hands[.north]!.concealedTiles.map(\.id))))
}

@Test func CharlestonRejectsJokersDuplicateIDsAndWrongCountsWithoutMutation() throws {
    let (engine, state, _) = try startGame(seed: 4)
    let before = state
    let east = state.hands[.east]!.concealedTiles
    if let joker = east.first(where: { $0.identity == .joker }) {
        let others = east.filter { $0.identity != .joker }.prefix(2).map(\.id)
        #expect(throws: RuleViolation.self) {
            try engine.perform(.selectCharlestonPass(seat: .east, tileIDs: others + [joker.id]), on: state)
        }
    }
    let first = east.first!.id
    #expect(throws: RuleViolation.self) {
        try engine.perform(.selectCharlestonPass(seat: .east, tileIDs: [first, first, first]), on: state)
    }
    #expect(throws: RuleViolation.self) {
        try engine.perform(.selectCharlestonPass(seat: .east, tileIDs: [first]), on: state)
    }
    #expect(state == before)
}

@Test func secondCharlestonRequiresUnanimityAndUsesReverseDirections() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 5)
    var state = initial
    var events = initialEvents
    for _ in 0..<3 { try completePass(engine: engine, state: &state, events: &events) }
    for seat in PlayerSeat.allCases {
        try apply(.voteForSecondCharleston(seat: seat, continuePassing: true), engine: engine, state: &state, events: &events)
    }
    for expected in [CharlestonStage.secondLeft, .secondAcross, .secondRight] {
        guard case let .charleston(value) = state.phase else { Issue.record("Expected second Charleston"); return }
        #expect(value.stage == expected)
        try completePass(engine: engine, state: &state, events: &events)
    }
    #expect(state.phase == .courtesyNegotiation([:]))
}

@Test func courtesyPassUsesLowerOppositeProposalAndTransfersOnlyAfterBothSelections() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 6)
    var state = initial
    var events = initialEvents
    for _ in 0..<3 { try completePass(engine: engine, state: &state, events: &events) }
    for seat in PlayerSeat.allCases {
        try apply(.voteForSecondCharleston(seat: seat, continuePassing: false), engine: engine, state: &state, events: &events)
    }
    let proposals: [PlayerSeat: Int] = [.east: 3, .west: 1, .south: 2, .north: 0]
    for seat in PlayerSeat.allCases {
        try apply(.proposeCourtesyPass(seat: seat, count: proposals[seat]!), engine: engine, state: &state, events: &events)
    }
    guard case let .courtesySelection(courtesy) = state.phase else { Issue.record("Expected courtesy selection"); return }
    #expect(courtesy.counts[.east] == 1)
    #expect(courtesy.counts[.west] == 1)
    #expect(courtesy.counts[.south] == 0)
    #expect(courtesy.counts[.north] == 0)
    let eastID = try selectFirstPass(seat: .east, count: 1, engine: engine, state: &state, events: &events).first!
    #expect(!state.hands[.west]!.concealedTiles.map(\.id).contains(eastID))
    _ = try selectFirstPass(seat: .west, count: 1, engine: engine, state: &state, events: &events)
    #expect(state.hands[.west]!.concealedTiles.map(\.id).contains(eastID))
    #expect(state.phase == .awaitingDiscard(.east))
    #expect(engine.conservationReport(for: state).isValid)
}
