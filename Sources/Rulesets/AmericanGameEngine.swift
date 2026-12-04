import Foundation
import Core
import Domain
import GameEngine

public struct AmericanGameEngine: GameReducing, Sendable {
    public let inventory: [TileInstance]
    private let invariants: GameStateInvariantValidator
    private let winningValidator: any WinningHandValidating

    public init(winningValidator: any WinningHandValidating = NoWinningHandValidator()) throws {
        let inventory = AmericanPracticeRuleset.standardTileSet()
        try AmericanInventoryValidator.validate(inventory)
        self.inventory = inventory
        invariants = GameStateInvariantValidator(expectedInventory: inventory)
        self.winningValidator = winningValidator
    }

    /// Explicit opt-in for the original educational dataset. The default initializer remains fail-closed.
    public static func educationalPractice() throws -> AmericanGameEngine {
        try AmericanGameEngine(winningValidator: EducationalWinningHandValidator())
    }

    public func emptyState() -> GameSnapshot {
        GameSnapshot(rulesetVersion: AmericanPracticeRuleset.version)
    }

    public func legalActions(in state: GameSnapshot, for seat: PlayerSeat) -> [LegalActionDescriptor] {
        switch state.phase {
        case .notStarted:
            return [.init(kind: .beginGame)]
        case let .charleston(charleston):
            guard charleston.pendingSelections[seat] == nil else { return [] }
            return [.init(
                kind: .selectCharlestonPass,
                selectableTileIDs: concealedTiles(for: seat, in: state).filter { $0.identity != .joker }.map(\.id),
                requiredTileCount: 3
            )]
        case let .optionalCharlestonVote(votes):
            return votes[seat] == nil ? [.init(kind: .voteForSecondCharleston)] : []
        case let .courtesyNegotiation(proposals):
            guard proposals[seat] == nil else { return [] }
            let maximum = state.configuration?.policy.maximumCourtesyTiles ?? 0
            return [.init(kind: .proposeCourtesyPass, allowedCounts: Array(0...maximum))]
        case let .courtesySelection(courtesy):
            let count = courtesy.counts[seat] ?? 0
            guard count > 0, courtesy.pendingSelections[seat] == nil else { return [] }
            return [.init(
                kind: .selectCharlestonPass,
                selectableTileIDs: concealedTiles(for: seat, in: state).filter { $0.identity != .joker }.map(\.id),
                requiredTileCount: count
            )]
        case let .awaitingDraw(active):
            return active == seat ? [.init(kind: .draw)] : []
        case let .awaitingDiscard(active):
            guard active == seat else { return [] }
            var actions: [LegalActionDescriptor] = [
                .init(kind: .discard, selectableTileIDs: concealedTiles(for: seat, in: state).map(\.id), requiredTileCount: 1)
            ]
            let exchangeTargets = exchangeableGroups(for: seat, in: state).map(\.id)
            if !exchangeTargets.isEmpty {
                actions.append(.init(kind: .exchangeJoker, selectableTileIDs: concealedTiles(for: seat, in: state).map(\.id), requiredTileCount: 1, targetGroupIDs: exchangeTargets))
            }
            if winningValidator.patternIDForMahjong(seat: seat, claimedTile: nil, in: state) != nil {
                actions.append(.init(kind: .declareMahjong))
            }
            return actions
        case let .awaitingClaims(window):
            guard window.eligibleSeats.contains(seat), window.responses[seat] == nil else { return [] }
            var actions: [LegalActionDescriptor] = [.init(kind: .passClaim)]
            guard let discard = discard(for: window, in: state), discard.tile.identity != .joker else { return actions }
            let matching = concealedTiles(for: seat, in: state).filter { $0.identity == discard.tile.identity || $0.identity == .joker }
            if matching.count >= 2 {
                actions.append(.init(kind: .claimExposure, selectableTileIDs: matching.map(\.id)))
            }
            if winningValidator.patternIDForMahjong(seat: seat, claimedTile: discard.tile, in: state) != nil {
                actions.append(.init(kind: .claimMahjong, selectableTileIDs: concealedTiles(for: seat, in: state).map(\.id)))
            }
            return actions
        case .completed:
            return []
        }
    }

    public func perform(_ action: GameAction, on state: GameSnapshot) throws -> GameTransition {
        try SnapshotCompatibility.validate(state, expectedRuleset: AmericanPracticeRuleset.version)
        let payloads = try payloads(for: action, in: state)
        let actor = actor(for: action)
        var result = state
        var envelopes: [GameEventEnvelope] = []
        for payload in payloads {
            let sequence = result.eventSequence + 1
            let envelope = GameEventEnvelope(
                id: String(format: "event-%06d", sequence),
                sequence: sequence,
                rulesetVersion: AmericanPracticeRuleset.version,
                actor: actor,
                payload: payload
            )
            result = try applying(envelope, to: result)
            envelopes.append(envelope)
        }
        try invariants.validate(result)
        return GameTransition(state: result, events: envelopes)
    }

    public func replay(_ events: [GameEventEnvelope]) throws -> GameSnapshot {
        var state = emptyState()
        for event in events {
            state = try applying(event, to: state)
        }
        try invariants.validate(state)
        return state
    }

    public func restore(from data: Data) throws -> GameSnapshot {
        let state = try PortableGameCodec.decode(GameSnapshot.self, from: data)
        try SnapshotCompatibility.validate(state, expectedRuleset: AmericanPracticeRuleset.version)
        try invariants.validate(state)
        return state
    }

    public func playerVisibleState(for viewer: PlayerSeat, in state: GameSnapshot) -> PlayerVisibleState {
        let ownHand = state.hands[viewer] ?? PlayerHand()
        let opponents = PlayerSeat.allCases.filter { $0 != viewer }.map { seat in
            let hand = state.hands[seat] ?? PlayerHand()
            return OpponentPublicState(seat: seat, concealedTileCount: hand.concealedTiles.count, exposedGroups: hand.exposedGroups)
        }
        let (publicPhase, pending): (PublicGamePhase, [TileInstanceID])
        switch state.phase {
        case .notStarted:
            (publicPhase, pending) = (.notStarted, [])
        case let .charleston(value):
            (publicPhase, pending) = (
                .charleston(stage: value.stage, waitingFor: PlayerSeat.allCases.filter { value.pendingSelections[$0] == nil }),
                value.pendingSelections[viewer]?.map(\.id) ?? []
            )
        case let .optionalCharlestonVote(votes):
            (publicPhase, pending) = (.optionalCharlestonVote(waitingFor: PlayerSeat.allCases.filter { votes[$0] == nil }), [])
        case let .courtesyNegotiation(proposals):
            (publicPhase, pending) = (.courtesyNegotiation(waitingFor: PlayerSeat.allCases.filter { proposals[$0] == nil }), [])
        case let .courtesySelection(value):
            let waiting = PlayerSeat.allCases.filter { (value.counts[$0] ?? 0) > 0 && value.pendingSelections[$0] == nil }
            (publicPhase, pending) = (.courtesySelection(waitingFor: waiting), value.pendingSelections[viewer]?.map(\.id) ?? [])
        case let .awaitingDraw(seat):
            (publicPhase, pending) = (.awaitingDraw(seat), [])
        case let .awaitingDiscard(seat):
            (publicPhase, pending) = (.awaitingDiscard(seat), [])
        case let .awaitingClaims(window):
            (publicPhase, pending) = (
                .awaitingClaims(discarder: window.discarder, waitingFor: window.eligibleSeats.filter { window.responses[$0] == nil }),
                []
            )
        case let .completed(outcome):
            (publicPhase, pending) = (.completed(outcome), [])
        }
        return PlayerVisibleState(
            viewer: viewer,
            ownHand: ownHand,
            opponents: opponents,
            discards: state.discards,
            wallCount: state.wall.count,
            dealer: state.dealer,
            phase: publicPhase,
            ownPendingCharlestonTileIDs: pending,
            legalActions: legalActions(in: state, for: viewer)
        )
    }

    public func conservationReport(for state: GameSnapshot) -> TileConservationReport {
        invariants.tileConservation(in: state)
    }
}

private extension AmericanGameEngine {
    func payloads(for action: GameAction, in state: GameSnapshot) throws -> [GameEventPayload] {
        switch action {
        case let .beginGame(configuration):
            guard state.phase == .notStarted else { throw RuleViolation("game.already-started", "The game has already started") }
            guard configuration.rulesetVersion == AmericanPracticeRuleset.version else { throw RuleViolation("configuration.ruleset.incompatible", "Configuration uses a different ruleset") }
            guard configuration.schemaVersion == GameConfiguration.schemaVersion else { throw RuleViolation("configuration.schema.unsupported", "Unsupported configuration schema") }
            guard !configuration.policy.allowsBlindPass else { throw RuleViolation("policy.blind-pass.unsupported", "Blind passing is disabled pending authoritative verification") }
            return [.gameInitialized(configuration)]

        case let .selectCharlestonPass(seat, tileIDs):
            let required: Int
            let alreadySelected: Bool
            let willResolve: Bool
            let resolution: GameEventPayload
            switch state.phase {
            case let .charleston(charleston):
                required = 3
                alreadySelected = charleston.pendingSelections[seat] != nil
                willResolve = charleston.pendingSelections.count == 3
                resolution = .charlestonTransferResolved(stage: charleston.stage)
            case let .courtesySelection(courtesy):
                required = courtesy.counts[seat] ?? 0
                alreadySelected = courtesy.pendingSelections[seat] != nil
                let requiredSeats = PlayerSeat.allCases.filter { (courtesy.counts[$0] ?? 0) > 0 }
                willResolve = required > 0 && requiredSeats.allSatisfy { $0 == seat || courtesy.pendingSelections[$0] != nil }
                resolution = .courtesyTransferResolved
            default:
                throw RuleViolation("charleston.phase.invalid", "Tiles cannot be selected in the current phase")
            }
            guard !alreadySelected else { throw RuleViolation("charleston.selection.duplicate", "This seat already committed a selection") }
            try validateUnique(tileIDs, code: "charleston.selection.tile-duplicate")
            guard tileIDs.count == required else { throw RuleViolation("charleston.selection.count", "The pass requires exactly \(required) tiles") }
            let tiles = try ownedTiles(tileIDs, by: seat, in: state)
            guard tiles.allSatisfy({ $0.identity != .joker }) else { throw RuleViolation("charleston.joker.prohibited", "Jokers cannot be passed") }
            var values: [GameEventPayload] = [.charlestonSelectionCommitted(seat: seat, tileIDs: tileIDs)]
            if willResolve { values.append(resolution) }
            return values

        case let .voteForSecondCharleston(seat, continuePassing):
            guard case let .optionalCharlestonVote(votes) = state.phase else { throw RuleViolation("charleston.vote.phase", "No second Charleston vote is open") }
            guard votes[seat] == nil else { throw RuleViolation("charleston.vote.duplicate", "This seat already voted") }
            var values: [GameEventPayload] = [.secondCharlestonVoteRecorded(seat: seat, continuePassing: continuePassing)]
            if votes.count == 3 {
                let allVotes = votes.values.allSatisfy { $0 } && continuePassing
                values.append(.secondCharlestonVoteResolved(startSecond: allVotes))
            }
            return values

        case let .proposeCourtesyPass(seat, count):
            guard case let .courtesyNegotiation(proposals) = state.phase else { throw RuleViolation("courtesy.phase.invalid", "No courtesy negotiation is open") }
            guard proposals[seat] == nil else { throw RuleViolation("courtesy.proposal.duplicate", "This seat already proposed") }
            let maximum = state.configuration?.policy.maximumCourtesyTiles ?? 0
            guard (0...maximum).contains(count) else { throw RuleViolation("courtesy.count.invalid", "Courtesy count is outside the configured range") }
            var values: [GameEventPayload] = [.courtesyProposalRecorded(seat: seat, count: count)]
            if proposals.count == 3 {
                var completed = proposals
                completed[seat] = count
                var counts: [PlayerSeat: Int] = [:]
                for participant in PlayerSeat.allCases {
                    counts[participant] = min(completed[participant] ?? 0, completed[participant.opposite] ?? 0)
                }
                values.append(.courtesyNegotiationResolved(counts: counts))
            }
            return values

        case let .draw(seat):
            guard state.phase == .awaitingDraw(seat) else { throw RuleViolation("turn.draw.not-allowed", "It is not this player's draw") }
            guard let tile = state.wall.first else { return [.gameCompleted(.wallExhausted)] }
            return [.tileDrawn(seat: seat, tileID: tile.id)]

        case let .discard(seat, tileID):
            guard state.phase == .awaitingDiscard(seat) else { throw RuleViolation("turn.discard.not-allowed", "It is not this player's discard") }
            _ = try ownedTiles([tileID], by: seat, in: state)
            return [.tileDiscarded(seat: seat, tileID: tileID, discardID: DiscardID(rawValue: String(format: "discard-%06d", state.eventSequence + 1)))]

        case let .claimExposure(seat, concealedTileIDs):
            let window = try openClaimWindow(for: seat, in: state)
            let discard = try liveDiscard(window: window, in: state)
            guard discard.tile.identity != .joker else { throw RuleViolation("claim.joker.prohibited", "A discarded joker cannot be claimed") }
            try validateUnique(concealedTileIDs, code: "claim.tile-duplicate")
            let owned = try ownedTiles(concealedTileIDs, by: seat, in: state)
            _ = try AmericanExposureValidator.validate(tiles: owned + [discard.tile])
            return claimPayloads(seat: seat, intent: .exposure(concealedTileIDs: concealedTileIDs), window: window, state: state)

        case let .claimMahjong(seat, supportingTileIDs):
            let window = try openClaimWindow(for: seat, in: state)
            let discard = try liveDiscard(window: window, in: state)
            guard discard.tile.identity != .joker else { throw RuleViolation("claim.joker.prohibited", "A discarded joker cannot be claimed") }
            guard winningValidator.patternIDForMahjong(seat: seat, claimedTile: discard.tile, in: state) != nil else {
                throw RuleViolation("mahjong.validation.required", "No authorized pattern validator accepts this hand")
            }
            return claimPayloads(seat: seat, intent: .mahjong(supportingTileIDs: supportingTileIDs), window: window, state: state)

        case let .passClaim(seat):
            let window = try openClaimWindow(for: seat, in: state)
            return claimPayloads(seat: seat, intent: .pass, window: window, state: state)

        case let .exchangeJoker(seat, owner, groupID, naturalTileID):
            guard state.phase == .awaitingDiscard(seat) else { throw RuleViolation("joker.exchange.timing", "A joker exchange is allowed only during the player's discard phase") }
            let natural = try ownedTiles([naturalTileID], by: seat, in: state)[0]
            guard natural.identity != .joker else { throw RuleViolation("joker.exchange.natural-required", "A natural tile is required") }
            guard let group = state.hands[owner]?.exposedGroups.first(where: { $0.id == groupID }) else { throw RuleViolation("joker.exchange.group-missing", "The exposed group does not exist") }
            let represented = try AmericanExposureValidator.representedIdentity(of: group)
            guard natural.identity == represented else { throw RuleViolation("joker.exchange.identity", "The natural tile does not match the exposed group") }
            guard let joker = group.tiles.filter({ $0.identity == .joker }).sorted(by: { $0.id.rawValue < $1.id.rawValue }).first else { throw RuleViolation("joker.exchange.none", "The group contains no exchangeable joker") }
            return [.jokerExchanged(seat: seat, owner: owner, groupID: groupID, jokerID: joker.id, naturalTileID: naturalTileID)]

        case let .declareMahjong(seat):
            guard state.phase == .awaitingDiscard(seat) else { throw RuleViolation("mahjong.timing", "Mahjong cannot be declared now") }
            guard let patternID = winningValidator.patternIDForMahjong(seat: seat, claimedTile: nil, in: state) else { throw RuleViolation("mahjong.validation.required", "No authorized pattern validator accepts this hand") }
            return [.gameCompleted(.mahjong(winner: seat, patternID: patternID))]
        }
    }

    func claimPayloads(seat: PlayerSeat, intent: ClaimIntent, window: ClaimWindow, state: GameSnapshot) -> [GameEventPayload] {
        var values: [GameEventPayload] = [.claimResponseRecorded(seat: seat, intent: intent)]
        var responses = window.responses
        responses[seat] = intent
        if window.eligibleSeats.allSatisfy({ responses[$0] != nil }) {
            values.append(.claimWindowResolved(resolveClaims(responses, window: window, state: state)))
        }
        return values
    }

    func resolveClaims(_ responses: [PlayerSeat: ClaimIntent], window: ClaimWindow, state: GameSnapshot) -> ClaimResolution {
        let ordered = window.eligibleSeats.sorted { claimDistance($0, from: window.discarder) < claimDistance($1, from: window.discarder) }
        if let winner = ordered.first(where: { if case .mahjong = responses[$0] { true } else { false } }),
           let discard = discard(for: window, in: state),
           let patternID = winningValidator.patternIDForMahjong(seat: winner, claimedTile: discard.tile, in: state) {
            return .mahjong(winner: winner, patternID: patternID)
        }
        if let winner = ordered.first(where: { if case .exposure = responses[$0] { true } else { false } }),
           case let .exposure(tileIDs) = responses[winner] {
            return .exposure(winner: winner, concealedTileIDs: tileIDs, groupID: ExposedGroupID(rawValue: String(format: "group-%06d", state.eventSequence + 2)))
        }
        return .allPassed(nextSeat: window.discarder.next)
    }

    func applying(_ event: GameEventEnvelope, to state: GameSnapshot) throws -> GameSnapshot {
        guard event.schemaVersion == GameEventEnvelope.schemaVersion else { throw RuleViolation("replay.event-schema.unsupported", "Unsupported event schema") }
        guard event.rulesetVersion == AmericanPracticeRuleset.version else { throw RuleViolation("replay.ruleset.incompatible", "Event ruleset is incompatible") }
        guard event.sequence == state.eventSequence + 1 else { throw RuleViolation("replay.sequence.invalid", "Event sequence is not contiguous") }
        var next = state

        switch event.payload {
        case let .gameInitialized(configuration):
            guard state.phase == .notStarted else { throw RuleViolation("replay.initialization.invalid", "Initialization must be the first event") }
            guard configuration.schemaVersion == GameConfiguration.schemaVersion,
                  configuration.rulesetVersion == AmericanPracticeRuleset.version,
                  !configuration.policy.allowsBlindPass else {
                throw RuleViolation("replay.configuration.invalid", "Initialization configuration is unsupported")
            }
            var generator = SeededGenerator(seed: configuration.seed.rawValue)
            let dealer: PlayerSeat
            switch configuration.dealerSelection {
            case let .fixed(seat): dealer = seat
            case .seeded: dealer = PlayerSeat.allCases[generator.nextIndex(upperBound: PlayerSeat.allCases.count)]
            }
            var shuffled = inventory
            generator.shuffle(&shuffled)
            var hands = Dictionary(uniqueKeysWithValues: PlayerSeat.allCases.map { ($0, PlayerHand()) })
            let order = (0..<4).map { dealer.advanced(by: $0) }
            func deal(_ count: Int, to seat: PlayerSeat) {
                let dealt = Array(shuffled.prefix(count))
                shuffled.removeFirst(count)
                hands[seat]!.concealedTiles.append(contentsOf: dealt)
            }
            for _ in 0..<3 { for seat in order { deal(4, to: seat) } }
            deal(2, to: dealer)
            for seat in order where seat != dealer { deal(1, to: seat) }
            next.configuration = configuration
            next.dealer = dealer
            next.hands = hands
            next.wall = shuffled
            next.discards = []
            next.phase = .charleston(.init(stage: .firstRight))

        case let .charlestonSelectionCommitted(seat, tileIDs):
            let required: Int
            switch next.phase {
            case let .charleston(value):
                guard value.pendingSelections[seat] == nil else { throw RuleViolation("replay.charleston-selection.duplicate", "Seat already selected") }
                required = 3
            case let .courtesySelection(value):
                guard value.pendingSelections[seat] == nil else { throw RuleViolation("replay.charleston-selection.duplicate", "Seat already selected") }
                required = value.counts[seat] ?? 0
            default:
                throw RuleViolation("replay.charleston-selection.invalid", "Selection event is incompatible with phase")
            }
            try validateUnique(tileIDs, code: "replay.charleston-selection.tile-duplicate")
            guard tileIDs.count == required else { throw RuleViolation("replay.charleston-selection.count", "Selection count is invalid") }
            let selected = try ownedTiles(tileIDs, by: seat, in: next)
            guard selected.allSatisfy({ $0.identity != .joker }) else { throw RuleViolation("replay.charleston-joker.prohibited", "Jokers cannot be passed") }
            let tiles = try removeTiles(tileIDs, from: seat, in: &next)
            switch next.phase {
            case var .charleston(value):
                value.pendingSelections[seat] = tiles
                next.phase = .charleston(value)
            case var .courtesySelection(value):
                value.pendingSelections[seat] = tiles
                next.phase = .courtesySelection(value)
            default: throw RuleViolation("replay.charleston-selection.invalid", "Selection event is incompatible with phase")
            }

        case let .charlestonTransferResolved(stage):
            guard case let .charleston(value) = next.phase, value.stage == stage, value.pendingSelections.count == 4 else { throw RuleViolation("replay.charleston-transfer.invalid", "Charleston transfer cannot resolve") }
            for seat in PlayerSeat.allCases {
                let recipient = stage.recipient(for: seat)
                next.hands[recipient]!.concealedTiles.append(contentsOf: value.pendingSelections[seat] ?? [])
            }
            switch stage {
            case .firstRight: next.phase = .charleston(.init(stage: .firstAcross))
            case .firstAcross: next.phase = .charleston(.init(stage: .firstLeft))
            case .firstLeft:
                if next.configuration?.policy.allowsSecondCharlestonByUnanimousVote == true { next.phase = .optionalCharlestonVote([:]) }
                else { next.phase = phaseAfterCharleston(configuration: next.configuration, dealer: next.dealer) }
            case .secondLeft: next.phase = .charleston(.init(stage: .secondAcross))
            case .secondAcross: next.phase = .charleston(.init(stage: .secondRight))
            case .secondRight: next.phase = phaseAfterCharleston(configuration: next.configuration, dealer: next.dealer)
            }

        case let .secondCharlestonVoteRecorded(seat, vote):
            guard case var .optionalCharlestonVote(votes) = next.phase else { throw RuleViolation("replay.vote.invalid", "Vote event is incompatible with phase") }
            guard votes[seat] == nil else { throw RuleViolation("replay.vote.duplicate", "Seat already voted") }
            votes[seat] = vote
            next.phase = .optionalCharlestonVote(votes)

        case let .secondCharlestonVoteResolved(startSecond):
            guard case let .optionalCharlestonVote(votes) = next.phase, votes.count == 4 else { throw RuleViolation("replay.vote-resolution.invalid", "Vote is incomplete") }
            guard startSecond == votes.values.allSatisfy({ $0 }) else { throw RuleViolation("replay.vote-resolution.mismatch", "Vote outcome is inconsistent") }
            next.phase = startSecond ? .charleston(.init(stage: .secondLeft)) : phaseAfterCharleston(configuration: next.configuration, dealer: next.dealer)

        case let .courtesyProposalRecorded(seat, count):
            guard case var .courtesyNegotiation(proposals) = next.phase else { throw RuleViolation("replay.courtesy-proposal.invalid", "Proposal event is incompatible with phase") }
            guard proposals[seat] == nil,
                  (0...(next.configuration?.policy.maximumCourtesyTiles ?? 0)).contains(count) else {
                throw RuleViolation("replay.courtesy-proposal.invalid", "Courtesy proposal is duplicated or out of range")
            }
            proposals[seat] = count
            next.phase = .courtesyNegotiation(proposals)

        case let .courtesyNegotiationResolved(counts):
            guard case let .courtesyNegotiation(proposals) = next.phase, proposals.count == 4 else { throw RuleViolation("replay.courtesy-resolution.invalid", "Courtesy negotiation is incomplete") }
            for seat in PlayerSeat.allCases {
                guard counts[seat] == min(proposals[seat] ?? 0, proposals[seat.opposite] ?? 0) else {
                    throw RuleViolation("replay.courtesy-resolution.mismatch", "Courtesy counts do not match proposals")
                }
            }
            next.phase = counts.values.allSatisfy({ $0 == 0 }) ? .awaitingDiscard(next.dealer!) : .courtesySelection(.init(counts: counts))

        case .courtesyTransferResolved:
            guard case let .courtesySelection(value) = next.phase else { throw RuleViolation("replay.courtesy-transfer.invalid", "Courtesy transfer is incompatible with phase") }
            for seat in PlayerSeat.allCases {
                next.hands[seat.opposite]!.concealedTiles.append(contentsOf: value.pendingSelections[seat] ?? [])
            }
            next.phase = .awaitingDiscard(next.dealer!)

        case let .tileDrawn(seat, tileID):
            guard next.phase == .awaitingDraw(seat), next.wall.first?.id == tileID else { throw RuleViolation("replay.draw.invalid", "Draw event does not match the next wall tile") }
            next.hands[seat]!.concealedTiles.append(next.wall.removeFirst())
            next.phase = .awaitingDiscard(seat)

        case let .tileDiscarded(seat, tileID, discardID):
            guard next.phase == .awaitingDiscard(seat) else { throw RuleViolation("replay.discard.invalid", "Discard event is incompatible with phase") }
            let tile = try removeTiles([tileID], from: seat, in: &next)[0]
            next.discards.append(.init(id: discardID, tile: tile, seat: seat, sequence: event.sequence))
            next.phase = .awaitingClaims(.init(discardID: discardID, discarder: seat, eligibleSeats: (1...3).map { seat.advanced(by: $0) }))

        case let .claimResponseRecorded(seat, intent):
            guard case var .awaitingClaims(window) = next.phase else { throw RuleViolation("replay.claim-response.invalid", "No claim window is open") }
            guard window.eligibleSeats.contains(seat), window.responses[seat] == nil else { throw RuleViolation("replay.claim-response.duplicate", "Seat cannot respond") }
            let discard = try liveDiscard(window: window, in: next)
            switch intent {
            case .pass: break
            case let .exposure(tileIDs):
                guard discard.tile.identity != .joker else { throw RuleViolation("replay.claim-joker.prohibited", "A joker cannot be claimed") }
                try validateUnique(tileIDs, code: "replay.claim.tile-duplicate")
                _ = try AmericanExposureValidator.validate(tiles: ownedTiles(tileIDs, by: seat, in: next) + [discard.tile])
            case .mahjong:
                guard discard.tile.identity != .joker,
                      winningValidator.patternIDForMahjong(seat: seat, claimedTile: discard.tile, in: next) != nil else {
                    throw RuleViolation("replay.mahjong.invalid", "Mahjong claim is not validated")
                }
            }
            window.responses[seat] = intent
            next.phase = .awaitingClaims(window)

        case let .claimWindowResolved(resolution):
            guard case let .awaitingClaims(window) = next.phase, window.responses.count == window.eligibleSeats.count else { throw RuleViolation("replay.claim-resolution.invalid", "Claim responses are incomplete") }
            switch resolution {
            case let .allPassed(nextSeat):
                guard window.responses.values.allSatisfy({ if case .pass = $0 { true } else { false } }),
                      nextSeat == window.discarder.next else {
                    throw RuleViolation("replay.claim-resolution.mismatch", "All-pass resolution is inconsistent")
                }
                next.phase = .awaitingDraw(nextSeat)
            case let .exposure(winner, tileIDs, groupID):
                guard case let .exposure(recordedIDs) = window.responses[winner], recordedIDs == tileIDs,
                      !window.responses.values.contains(where: { if case .mahjong = $0 { true } else { false } }) else {
                    throw RuleViolation("replay.claim-resolution.mismatch", "Exposure resolution is inconsistent")
                }
                let expectedWinner = window.eligibleSeats
                    .filter { if case .exposure = window.responses[$0] { true } else { false } }
                    .min { claimDistance($0, from: window.discarder) < claimDistance($1, from: window.discarder) }
                guard expectedWinner == winner else { throw RuleViolation("replay.claim-priority.invalid", "Exposure winner violates priority") }
                let discard = try liveDiscard(window: window, in: next)
                let owned = try removeTiles(tileIDs, from: winner, in: &next)
                guard let discardIndex = next.discards.firstIndex(where: { $0.id == window.discardID }) else { throw RuleViolation("replay.discard.missing", "Claimed discard is missing") }
                next.discards.remove(at: discardIndex)
                let structural = try AmericanExposureValidator.validate(tiles: owned + [discard.tile])
                next.hands[winner]!.exposedGroups.append(.init(id: groupID, kind: structural.kind, tiles: structural.tiles, sourceSeat: window.discarder, claimedTileID: discard.tile.id))
                next.phase = .awaitingDiscard(winner)
            case let .mahjong(winner, patternID):
                guard case .mahjong = window.responses[winner],
                      let discard = discard(for: window, in: next),
                      winningValidator.patternIDForMahjong(seat: winner, claimedTile: discard.tile, in: next) == patternID else {
                    throw RuleViolation("replay.mahjong-resolution.invalid", "Mahjong resolution is inconsistent")
                }
                next.phase = .completed(.mahjong(winner: winner, patternID: patternID))
            }

        case let .jokerExchanged(seat, owner, groupID, jokerID, naturalTileID):
            guard next.phase == .awaitingDiscard(seat) else { throw RuleViolation("replay.joker-timing.invalid", "Joker exchange timing is invalid") }
            let natural = try removeTiles([naturalTileID], from: seat, in: &next)[0]
            guard let groupIndex = next.hands[owner]!.exposedGroups.firstIndex(where: { $0.id == groupID }) else { throw RuleViolation("replay.joker-group.missing", "Joker group is missing") }
            let old = next.hands[owner]!.exposedGroups[groupIndex]
            guard try AmericanExposureValidator.representedIdentity(of: old) == natural.identity else {
                throw RuleViolation("replay.joker-identity.invalid", "Natural tile does not match exposure")
            }
            guard let jokerIndex = old.tiles.firstIndex(where: { $0.id == jokerID }) else { throw RuleViolation("replay.joker.missing", "Joker is missing from group") }
            var tiles = old.tiles
            let joker = tiles[jokerIndex]
            tiles[jokerIndex] = natural
            next.hands[owner]!.exposedGroups[groupIndex] = .init(id: old.id, kind: old.kind, tiles: tiles, sourceSeat: old.sourceSeat, claimedTileID: old.claimedTileID)
            next.hands[seat]!.concealedTiles.append(joker)

        case let .gameCompleted(outcome):
            switch outcome {
            case .wallExhausted:
                guard next.wall.isEmpty else { throw RuleViolation("replay.wall-not-exhausted", "Wall exhaustion event is premature") }
            case let .mahjong(winner, patternID):
                guard winningValidator.patternIDForMahjong(seat: winner, claimedTile: nil, in: next) == patternID else {
                    throw RuleViolation("replay.mahjong.invalid", "Mahjong completion is not validated")
                }
            }
            next.phase = .completed(outcome)
        }
        next.eventSequence = event.sequence
        return next
    }

    func phaseAfterCharleston(configuration: GameConfiguration?, dealer: PlayerSeat?) -> GamePhase {
        if configuration?.policy.allowsCourtesyPass == true { return .courtesyNegotiation([:]) }
        return .awaitingDiscard(dealer ?? .east)
    }

    func actor(for action: GameAction) -> PlayerSeat? {
        switch action {
        case .beginGame: nil
        case let .selectCharlestonPass(seat, _), let .voteForSecondCharleston(seat, _), let .proposeCourtesyPass(seat, _), let .draw(seat), let .discard(seat, _), let .claimExposure(seat, _), let .claimMahjong(seat, _), let .passClaim(seat), let .exchangeJoker(seat, _, _, _), let .declareMahjong(seat): seat
        }
    }

    func concealedTiles(for seat: PlayerSeat, in state: GameSnapshot) -> [TileInstance] { state.hands[seat]?.concealedTiles ?? [] }

    func ownedTiles(_ ids: [TileInstanceID], by seat: PlayerSeat, in state: GameSnapshot) throws -> [TileInstance] {
        let byID = Dictionary(uniqueKeysWithValues: concealedTiles(for: seat, in: state).map { ($0.id, $0) })
        return try ids.map { id in
            guard let tile = byID[id] else { throw RuleViolation("tile.not-owned", "The selected tile is not in this player's concealed hand") }
            return tile
        }
    }

    func removeTiles(_ ids: [TileInstanceID], from seat: PlayerSeat, in state: inout GameSnapshot) throws -> [TileInstance] {
        let tiles = try ownedTiles(ids, by: seat, in: state)
        let idSet = Set(ids)
        state.hands[seat]!.concealedTiles.removeAll { idSet.contains($0.id) }
        return tiles
    }

    func validateUnique(_ ids: [TileInstanceID], code: String) throws {
        guard Set(ids).count == ids.count else { throw RuleViolation(code, "The same physical tile cannot be selected twice") }
    }

    func openClaimWindow(for seat: PlayerSeat, in state: GameSnapshot) throws -> ClaimWindow {
        guard case let .awaitingClaims(window) = state.phase else { throw RuleViolation("claim.window.closed", "No claim window is open") }
        guard window.eligibleSeats.contains(seat), window.responses[seat] == nil else { throw RuleViolation("claim.response.not-allowed", "This player cannot respond to the claim window") }
        return window
    }

    func liveDiscard(window: ClaimWindow, in state: GameSnapshot) throws -> DiscardRecord {
        guard let value = discard(for: window, in: state) else { throw RuleViolation("claim.discard.missing", "The live discard is unavailable") }
        return value
    }

    func discard(for window: ClaimWindow, in state: GameSnapshot) -> DiscardRecord? {
        state.discards.last(where: { $0.id == window.discardID })
    }

    func claimDistance(_ seat: PlayerSeat, from discarder: PlayerSeat) -> Int {
        (1...3).first(where: { discarder.advanced(by: $0) == seat }) ?? 4
    }

    func exchangeableGroups(for seat: PlayerSeat, in state: GameSnapshot) -> [ExposedGroup] {
        let identities = Set(concealedTiles(for: seat, in: state).map(\.identity).filter { $0 != .joker })
        return PlayerSeat.allCases.flatMap { state.hands[$0]?.exposedGroups ?? [] }.filter { group in
            guard group.tiles.contains(where: { $0.identity == .joker }),
                  let represented = try? AmericanExposureValidator.representedIdentity(of: group) else { return false }
            return identities.contains(represented)
        }
    }
}
