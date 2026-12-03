import Domain
import GameEngine
@testable import Rulesets

func startGame(
    seed: UInt64 = 42,
    dealerSelection: DealerSelection = .fixed(.east),
    winningValidator: any WinningHandValidating = NoWinningHandValidator()
) throws -> (AmericanGameEngine, GameSnapshot, [GameEventEnvelope]) {
    let engine = try AmericanGameEngine(winningValidator: winningValidator)
    let configuration = GameConfiguration(
        rulesetVersion: AmericanPracticeRuleset.version,
        seed: seed,
        dealerSelection: dealerSelection
    )
    let transition = try engine.perform(.beginGame(configuration), on: engine.emptyState())
    return (engine, transition.state, transition.events)
}

@discardableResult
func apply(
    _ action: GameAction,
    engine: AmericanGameEngine,
    state: inout GameSnapshot,
    events: inout [GameEventEnvelope]
) throws -> GameTransition {
    let transition = try engine.perform(action, on: state)
    state = transition.state
    events.append(contentsOf: transition.events)
    return transition
}

func selectFirstPass(
    seat: PlayerSeat,
    count: Int,
    engine: AmericanGameEngine,
    state: inout GameSnapshot,
    events: inout [GameEventEnvelope]
) throws -> [TileInstanceID] {
    let ids = (state.hands[seat]?.concealedTiles ?? [])
        .filter { $0.identity != .joker }
        .prefix(count)
        .map(\.id)
    try apply(.selectCharlestonPass(seat: seat, tileIDs: ids), engine: engine, state: &state, events: &events)
    return ids
}

func completePass(
    engine: AmericanGameEngine,
    state: inout GameSnapshot,
    events: inout [GameEventEnvelope]
) throws {
    for seat in PlayerSeat.allCases {
        _ = try selectFirstPass(seat: seat, count: 3, engine: engine, state: &state, events: &events)
    }
}

func completeCharlestonWithoutSecond(
    engine: AmericanGameEngine,
    state: inout GameSnapshot,
    events: inout [GameEventEnvelope]
) throws {
    for _ in 0..<3 { try completePass(engine: engine, state: &state, events: &events) }
    for seat in PlayerSeat.allCases {
        try apply(.voteForSecondCharleston(seat: seat, continuePassing: false), engine: engine, state: &state, events: &events)
    }
    for seat in PlayerSeat.allCases {
        try apply(.proposeCourtesyPass(seat: seat, count: 0), engine: engine, state: &state, events: &events)
    }
}

func firstExposureOpportunity(in state: GameSnapshot, requiringJoker: Bool = false) -> (PlayerSeat, PlayerSeat, TileInstance, [TileInstance])? {
    for discarder in PlayerSeat.allCases {
        for tile in state.hands[discarder]?.concealedTiles ?? [] where tile.identity != .joker {
            for claimant in PlayerSeat.allCases where claimant != discarder {
                let matches = (state.hands[claimant]?.concealedTiles ?? []).filter {
                    $0.identity == tile.identity || $0.identity == .joker
                }
                if matches.count >= 2 && (!requiringJoker || matches.contains(where: { $0.identity == .joker })) {
                    return (discarder, claimant, tile, matches)
                }
            }
        }
    }
    return nil
}

struct AcceptSeatWinningValidator: WinningHandValidating {
    let acceptedSeats: Set<PlayerSeat>
    func patternIDForMahjong(seat: PlayerSeat, claimedTile: TileInstance?, in state: GameSnapshot) -> String? {
        acceptedSeats.contains(seat) ? "test-only-practice-win" : nil
    }
}
