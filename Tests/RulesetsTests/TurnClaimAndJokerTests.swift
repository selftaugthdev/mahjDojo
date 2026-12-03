import Testing
import Domain
import GameEngine
@testable import Rulesets

@Test func dealerDiscardsBeforeDrawingThenPlayAdvancesAfterAllPass() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 77)
    var state = initial
    var events = initialEvents
    try completeCharlestonWithoutSecond(engine: engine, state: &state, events: &events)
    #expect(state.phase == .awaitingDiscard(.east))
    #expect(throws: RuleViolation.self) { try engine.perform(.draw(seat: .east), on: state) }
    let discardID = state.hands[.east]!.concealedTiles[0].id
    try apply(.discard(seat: .east, tileID: discardID), engine: engine, state: &state, events: &events)
    guard case let .awaitingClaims(window) = state.phase else { Issue.record("Expected claim window"); return }
    #expect(window.eligibleSeats == [.south, .west, .north])
    for seat in window.eligibleSeats {
        try apply(.passClaim(seat: seat), engine: engine, state: &state, events: &events)
    }
    #expect(state.phase == .awaitingDraw(.south))
    let wallBefore = state.wall.count
    try apply(.draw(seat: .south), engine: engine, state: &state, events: &events)
    #expect(state.wall.count == wallBefore - 1)
    #expect(state.phase == .awaitingDiscard(.south))
    #expect(engine.conservationReport(for: state).isValid)
}

@Test func wrongPlayerAndInvalidTileActionsAreRejected() throws {
    let (engine, initial, initialEvents) = try startGame(seed: 78)
    var state = initial
    var events = initialEvents
    try completeCharlestonWithoutSecond(engine: engine, state: &state, events: &events)
    let before = state
    #expect(throws: RuleViolation.self) { try engine.perform(.discard(seat: .south, tileID: state.hands[.south]!.concealedTiles[0].id), on: state) }
    #expect(throws: RuleViolation.self) { try engine.perform(.discard(seat: .east, tileID: state.hands[.south]!.concealedTiles[0].id), on: state) }
    #expect(state == before)
}

@Test func wallExhaustionCompletesGameAndEndedGameRejectsActions() throws {
    let (engine, initialized, _) = try startGame(seed: 79)
    var state = initialized
    let moved = state.wall
    state.wall = []
    for (index, tile) in moved.enumerated() {
        state.discards.append(.init(id: .init(rawValue: "fixture-wall-\(index)"), tile: tile, seat: .north, sequence: index))
    }
    state.phase = .awaitingDraw(.south)
    let transition = try engine.perform(.draw(seat: .south), on: state)
    #expect(transition.state.phase == .completed(.wallExhausted))
    #expect(engine.conservationReport(for: transition.state).isValid)
    #expect(throws: RuleViolation.self) { try engine.perform(.draw(seat: .south), on: transition.state) }
    #expect(engine.legalActions(in: transition.state, for: .south).isEmpty)
}

@Test func structuralExposureAcceptsMatchingGroupsAndRestrictsJokers() throws {
    let tiles = AmericanPracticeRuleset.standardTileSet()
    let fiveBams = tiles.filter { $0.identity == .suited(.bams, rank: 5) }
    let jokers = tiles.filter { $0.identity == .joker }
    let pung = try AmericanExposureValidator.validate(tiles: [fiveBams[0], fiveBams[1], jokers[0]])
    #expect(pung.kind == .pung)
    #expect(pung.representedIdentity == .suited(.bams, rank: 5))
    #expect(throws: RuleViolation.self) { try AmericanExposureValidator.validate(tiles: [fiveBams[0], jokers[0]]) }
    #expect(throws: RuleViolation.self) { try AmericanExposureValidator.validate(tiles: [jokers[0], jokers[1], jokers[2]]) }
    let other = tiles.first { $0.identity == .suited(.dots, rank: 5) }!
    #expect(throws: RuleViolation.self) { try AmericanExposureValidator.validate(tiles: [fiveBams[0], other, jokers[0]]) }
}

@Test func validDiscardClaimCreatesExposureAndSkipsDraw() throws {
    var found: (AmericanGameEngine, GameSnapshot, PlayerSeat, PlayerSeat, TileInstance, [TileInstance])?
    for seed in UInt64(0)..<100 where found == nil {
        let (engine, state, _) = try startGame(seed: seed)
        if let opportunity = firstExposureOpportunity(in: state) {
            found = (engine, state, opportunity.0, opportunity.1, opportunity.2, opportunity.3)
        }
    }
    guard let (engine, initial, discarder, claimant, tile, matches) = found else { Issue.record("No deterministic claim fixture found"); return }
    var state = initial
    var events: [GameEventEnvelope] = []
    state.phase = .awaitingDiscard(discarder)
    try apply(.discard(seat: discarder, tileID: tile.id), engine: engine, state: &state, events: &events)
    try apply(.claimExposure(seat: claimant, concealedTileIDs: Array(matches.prefix(2).map(\.id))), engine: engine, state: &state, events: &events)
    guard case let .awaitingClaims(window) = state.phase else { Issue.record("Expected claims"); return }
    for seat in window.eligibleSeats where seat != claimant {
        try apply(.passClaim(seat: seat), engine: engine, state: &state, events: &events)
    }
    #expect(state.phase == .awaitingDiscard(claimant))
    #expect(state.hands[claimant]!.exposedGroups.count == 1)
    #expect(state.hands[claimant]!.exposedGroups[0].tiles.count == 3)
    #expect(!state.discards.contains(where: { $0.tile.id == tile.id }))
    #expect(engine.conservationReport(for: state).isValid)
}

@Test func mahjongClaimHasPriorityOverExposureUsingInjectedTestValidator() throws {
    for seed in UInt64(0)..<200 {
        let validator = AcceptSeatWinningValidator(acceptedSeats: [.west])
        let (engine, initialized, _) = try startGame(seed: seed, winningValidator: validator)
        guard let opportunity = firstExposureOpportunity(in: initialized), opportunity.1 != .west, opportunity.0 != .west else { continue }
        let (discarder, exposureSeat, tile, matches) = opportunity
        var state = initialized
        var events: [GameEventEnvelope] = []
        state.phase = .awaitingDiscard(discarder)
        try apply(.discard(seat: discarder, tileID: tile.id), engine: engine, state: &state, events: &events)
        try apply(.claimExposure(seat: exposureSeat, concealedTileIDs: Array(matches.prefix(2).map(\.id))), engine: engine, state: &state, events: &events)
        try apply(.claimMahjong(seat: .west, supportingTileIDs: []), engine: engine, state: &state, events: &events)
        guard case let .awaitingClaims(window) = state.phase else { continue }
        for seat in window.eligibleSeats where window.responses[seat] == nil {
            try apply(.passClaim(seat: seat), engine: engine, state: &state, events: &events)
        }
        #expect(state.phase == .completed(.mahjong(winner: .west, patternID: "test-only-practice-win")))
        return
    }
    Issue.record("No deterministic priority fixture found")
}

@Test func competingExposureClaimsResolveByCounterclockwiseSeatOrder() throws {
    for seed in UInt64(0)..<1_000 {
        let (engine, initialized, _) = try startGame(seed: seed)
        for discarder in PlayerSeat.allCases {
            for tile in initialized.hands[discarder]!.concealedTiles where tile.identity != .joker {
                let eligible = (1...3).map { discarder.advanced(by: $0) }
                let candidates = eligible.compactMap { seat -> (PlayerSeat, [TileInstance])? in
                    let matches = initialized.hands[seat]!.concealedTiles.filter { $0.identity == tile.identity || $0.identity == .joker }
                    return matches.count >= 2 ? (seat, matches) : nil
                }
                guard candidates.count >= 2 else { continue }
                var state = initialized
                var events: [GameEventEnvelope] = []
                state.phase = .awaitingDiscard(discarder)
                try apply(.discard(seat: discarder, tileID: tile.id), engine: engine, state: &state, events: &events)
                for candidate in candidates.prefix(2) {
                    try apply(.claimExposure(seat: candidate.0, concealedTileIDs: Array(candidate.1.prefix(2).map(\.id))), engine: engine, state: &state, events: &events)
                }
                guard case let .awaitingClaims(window) = state.phase else { continue }
                for seat in window.eligibleSeats where window.responses[seat] == nil {
                    try apply(.passClaim(seat: seat), engine: engine, state: &state, events: &events)
                }
                let expected = candidates.prefix(2).map(\.0).min { lhs, rhs in
                    let lhsDistance = (1...3).first(where: { discarder.advanced(by: $0) == lhs })!
                    let rhsDistance = (1...3).first(where: { discarder.advanced(by: $0) == rhs })!
                    return lhsDistance < rhsDistance
                }!
                #expect(state.phase == .awaitingDiscard(expected))
                #expect(state.hands[expected]!.exposedGroups.count == 1)
                return
            }
        }
    }
    Issue.record("No deterministic competing-claim fixture found")
}

@Test func jokerExchangeMovesNaturalTileIntoExposureAndJokerIntoHand() throws {
    for seed in UInt64(0)..<500 {
        let (engine, initialized, _) = try startGame(seed: seed)
        guard let opportunity = firstExposureOpportunity(in: initialized, requiringJoker: true) else { continue }
        let (discarder, claimant, tile, matches) = opportunity
        let jokers = matches.filter { $0.identity == .joker }
        let naturals = matches.filter { $0.identity == tile.identity }
        guard let joker = jokers.first, naturals.count >= 2 else { continue }
        var state = initialized
        var events: [GameEventEnvelope] = []
        state.phase = .awaitingDiscard(discarder)
        try apply(.discard(seat: discarder, tileID: tile.id), engine: engine, state: &state, events: &events)
        try apply(.claimExposure(seat: claimant, concealedTileIDs: [joker.id, naturals[0].id]), engine: engine, state: &state, events: &events)
        guard case let .awaitingClaims(window) = state.phase else { continue }
        for seat in window.eligibleSeats where seat != claimant {
            try apply(.passClaim(seat: seat), engine: engine, state: &state, events: &events)
        }
        let group = state.hands[claimant]!.exposedGroups[0]
        try apply(.exchangeJoker(seat: claimant, owner: claimant, groupID: group.id, naturalTileID: naturals[1].id), engine: engine, state: &state, events: &events)
        #expect(state.hands[claimant]!.concealedTiles.contains(where: { $0.id == joker.id }))
        #expect(state.hands[claimant]!.exposedGroups[0].tiles.allSatisfy { $0.identity == tile.identity })
        #expect(engine.conservationReport(for: state).isValid)
        return
    }
    Issue.record("No deterministic joker-exchange fixture found")
}

@Test func discardedJokerCannotBeClaimed() throws {
    for seed in UInt64(0)..<100 {
        let (engine, initialized, _) = try startGame(seed: seed)
        guard let seat = PlayerSeat.allCases.first(where: { initialized.hands[$0]!.concealedTiles.contains(where: { $0.identity == .joker }) }),
              let joker = initialized.hands[seat]!.concealedTiles.first(where: { $0.identity == .joker }) else { continue }
        var state = initialized
        var events: [GameEventEnvelope] = []
        state.phase = .awaitingDiscard(seat)
        try apply(.discard(seat: seat, tileID: joker.id), engine: engine, state: &state, events: &events)
        guard case let .awaitingClaims(window) = state.phase, let claimant = window.eligibleSeats.first else { return }
        #expect(engine.legalActions(in: state, for: claimant).map(\.kind) == [.passClaim])
        #expect(throws: RuleViolation.self) { try engine.perform(.claimExposure(seat: claimant, concealedTileIDs: []), on: state) }
        return
    }
    Issue.record("No joker fixture found")
}
