import Foundation
import Domain

public enum CharlestonPass: String, Codable, Sendable {
    case firstRight, firstAcross, firstLeft
    case secondLeft, secondAcross, secondRight
    case courtesy
}

public enum TurnStage: String, Codable, Sendable {
    case awaitingDrawOrClaim
    case awaitingDiscard
    case resolvingClaims
}

public enum GamePhase: Codable, Equatable, Sendable {
    case setup
    case charleston(CharlestonPass)
    case playing(TurnStage)
    case completed(GameOutcome)
}

public enum GameOutcome: Codable, Equatable, Sendable {
    case mahjong(winner: PlayerSeat, patternID: String)
    case wallExhausted
}

public struct GameSnapshot: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public let rulesetVersion: RulesetVersion
    public let seed: UInt64
    public var phase: GamePhase
    public var activeSeat: PlayerSeat
    public var hands: [PlayerSeat: PlayerHand]
    public var wall: [TileInstance]
    public var discards: [DiscardRecord]
    public var eventSequence: Int

    public init(
        schemaVersion: Int = 1,
        rulesetVersion: RulesetVersion,
        seed: UInt64,
        phase: GamePhase = .setup,
        activeSeat: PlayerSeat = .east,
        hands: [PlayerSeat: PlayerHand] = [:],
        wall: [TileInstance] = [],
        discards: [DiscardRecord] = [],
        eventSequence: Int = 0
    ) {
        self.schemaVersion = schemaVersion
        self.rulesetVersion = rulesetVersion
        self.seed = seed
        self.phase = phase
        self.activeSeat = activeSeat
        self.hands = hands
        self.wall = wall
        self.discards = discards
        self.eventSequence = eventSequence
    }
}

public enum GameAction: Codable, Equatable, Sendable {
    case beginGame
    case selectCharlestonPass(seat: PlayerSeat, tileIDs: [TileInstanceID])
    case draw(seat: PlayerSeat)
    case discard(seat: PlayerSeat, tileID: TileInstanceID)
    case claimDiscard(seat: PlayerSeat, exposedTileIDs: [TileInstanceID])
    case passClaim(seat: PlayerSeat)
    case exchangeJoker(seat: PlayerSeat, groupID: UUID, naturalTileID: TileInstanceID)
    case declareMahjong(seat: PlayerSeat)
}

public enum GameEvent: Codable, Equatable, Sendable {
    case gameBegan
    case phaseAdvanced(from: GamePhase, to: GamePhase)
    case tilesPassed(from: PlayerSeat, to: PlayerSeat, tileIDs: [TileInstanceID])
    case tileDrawn(seat: PlayerSeat, tileID: TileInstanceID)
    case tileDiscarded(seat: PlayerSeat, tileID: TileInstanceID)
    case discardClaimed(seat: PlayerSeat, tileID: TileInstanceID)
    case jokerExchanged(seat: PlayerSeat, groupID: UUID, jokerID: TileInstanceID, naturalTileID: TileInstanceID)
    case gameCompleted(GameOutcome)
}

public struct RuleViolation: Error, Codable, Equatable, Sendable {
    public let code: String
    public let message: String
    public init(code: String, message: String) {
        self.code = code
        self.message = message
    }
}

/// Production reducers must be deterministic and side-effect free. Phase 0 defines the
/// contract only; verified American Mahjong transitions begin in Phase 2.
public protocol GameReducing: Sendable {
    func legalActions(in state: GameSnapshot, for seat: PlayerSeat) -> [GameAction]
    func events(for action: GameAction, in state: GameSnapshot) throws -> [GameEvent]
    func applying(_ event: GameEvent, to state: GameSnapshot) throws -> GameSnapshot
}
