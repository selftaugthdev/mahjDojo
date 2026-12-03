import Foundation
import Core
import Domain

public struct GameConfiguration: Codable, Equatable, Sendable {
    public static let schemaVersion = 1
    public let schemaVersion: Int
    public let rulesetVersion: RulesetVersion
    public let seed: PortableUInt64
    public let dealerSelection: DealerSelection
    public let policy: EducationalPracticePolicy

    public init(
        schemaVersion: Int = Self.schemaVersion,
        rulesetVersion: RulesetVersion,
        seed: UInt64,
        dealerSelection: DealerSelection = .fixed(.east),
        policy: EducationalPracticePolicy = .phase1A
    ) {
        self.schemaVersion = schemaVersion
        self.rulesetVersion = rulesetVersion
        self.seed = PortableUInt64(seed)
        self.dealerSelection = dealerSelection
        self.policy = policy
    }
}

public enum DealerSelection: Codable, Equatable, Sendable {
    case fixed(PlayerSeat)
    case seeded
}

/// Explicit development policies for mechanics whose current official text is not
/// available in the repository. These are not represented as official NMJL rulings.
public struct EducationalPracticePolicy: Codable, Equatable, Sendable {
    public let allowsSecondCharlestonByUnanimousVote: Bool
    public let allowsCourtesyPass: Bool
    public let allowsBlindPass: Bool
    public let maximumCourtesyTiles: Int

    public init(
        allowsSecondCharlestonByUnanimousVote: Bool,
        allowsCourtesyPass: Bool,
        allowsBlindPass: Bool,
        maximumCourtesyTiles: Int
    ) {
        self.allowsSecondCharlestonByUnanimousVote = allowsSecondCharlestonByUnanimousVote
        self.allowsCourtesyPass = allowsCourtesyPass
        self.allowsBlindPass = allowsBlindPass
        self.maximumCourtesyTiles = maximumCourtesyTiles
    }

    public static let phase1A = Self(
        allowsSecondCharlestonByUnanimousVote: true,
        allowsCourtesyPass: true,
        allowsBlindPass: false,
        maximumCourtesyTiles: 3
    )
}

public enum CharlestonStage: String, Codable, CaseIterable, Sendable {
    case firstRight, firstAcross, firstLeft
    case secondLeft, secondAcross, secondRight

    public func recipient(for seat: PlayerSeat) -> PlayerSeat {
        switch self {
        case .firstRight, .secondRight: seat.advanced(by: -1)
        case .firstAcross, .secondAcross: seat.opposite
        case .firstLeft, .secondLeft: seat.next
        }
    }
}

public struct CharlestonState: Codable, Equatable, Sendable {
    public let stage: CharlestonStage
    public var pendingSelections: [PlayerSeat: [TileInstance]]

    public init(stage: CharlestonStage, pendingSelections: [PlayerSeat: [TileInstance]] = [:]) {
        self.stage = stage
        self.pendingSelections = pendingSelections
    }
}

public struct CourtesySelectionState: Codable, Equatable, Sendable {
    public let counts: [PlayerSeat: Int]
    public var pendingSelections: [PlayerSeat: [TileInstance]]

    public init(counts: [PlayerSeat: Int], pendingSelections: [PlayerSeat: [TileInstance]] = [:]) {
        self.counts = counts
        self.pendingSelections = pendingSelections
    }
}

public enum ClaimIntent: Codable, Equatable, Sendable {
    case pass
    case exposure(concealedTileIDs: [TileInstanceID])
    case mahjong(supportingTileIDs: [TileInstanceID])
}

public struct ClaimWindow: Codable, Equatable, Sendable {
    public let discardID: DiscardID
    public let discarder: PlayerSeat
    public let eligibleSeats: [PlayerSeat]
    public var responses: [PlayerSeat: ClaimIntent]

    public init(discardID: DiscardID, discarder: PlayerSeat, eligibleSeats: [PlayerSeat], responses: [PlayerSeat: ClaimIntent] = [:]) {
        self.discardID = discardID
        self.discarder = discarder
        self.eligibleSeats = eligibleSeats
        self.responses = responses
    }
}

public enum GameOutcome: Codable, Equatable, Sendable {
    case mahjong(winner: PlayerSeat, patternID: String)
    case wallExhausted
}

public enum GamePhase: Codable, Equatable, Sendable {
    case notStarted
    case charleston(CharlestonState)
    case optionalCharlestonVote([PlayerSeat: Bool])
    case courtesyNegotiation([PlayerSeat: Int])
    case courtesySelection(CourtesySelectionState)
    case awaitingDraw(PlayerSeat)
    case awaitingDiscard(PlayerSeat)
    case awaitingClaims(ClaimWindow)
    case completed(GameOutcome)
}

public struct GameSnapshot: Codable, Equatable, Sendable {
    public static let schemaVersion = 1
    public let schemaVersion: Int
    public let rulesetVersion: RulesetVersion
    public var configuration: GameConfiguration?
    public var phase: GamePhase
    public var dealer: PlayerSeat?
    public var hands: [PlayerSeat: PlayerHand]
    /// The next drawable tile is at index zero. Wall geometry is a UI concern.
    public var wall: [TileInstance]
    public var discards: [DiscardRecord]
    public var eventSequence: Int

    public init(
        schemaVersion: Int = Self.schemaVersion,
        rulesetVersion: RulesetVersion,
        configuration: GameConfiguration? = nil,
        phase: GamePhase = .notStarted,
        dealer: PlayerSeat? = nil,
        hands: [PlayerSeat: PlayerHand] = [:],
        wall: [TileInstance] = [],
        discards: [DiscardRecord] = [],
        eventSequence: Int = 0
    ) {
        self.schemaVersion = schemaVersion
        self.rulesetVersion = rulesetVersion
        self.configuration = configuration
        self.phase = phase
        self.dealer = dealer
        self.hands = hands
        self.wall = wall
        self.discards = discards
        self.eventSequence = eventSequence
    }
}

public enum GameAction: Codable, Equatable, Sendable {
    case beginGame(GameConfiguration)
    case selectCharlestonPass(seat: PlayerSeat, tileIDs: [TileInstanceID])
    case voteForSecondCharleston(seat: PlayerSeat, continuePassing: Bool)
    case proposeCourtesyPass(seat: PlayerSeat, count: Int)
    case draw(seat: PlayerSeat)
    case discard(seat: PlayerSeat, tileID: TileInstanceID)
    case claimExposure(seat: PlayerSeat, concealedTileIDs: [TileInstanceID])
    case claimMahjong(seat: PlayerSeat, supportingTileIDs: [TileInstanceID])
    case passClaim(seat: PlayerSeat)
    case exchangeJoker(seat: PlayerSeat, owner: PlayerSeat, groupID: ExposedGroupID, naturalTileID: TileInstanceID)
    case declareMahjong(seat: PlayerSeat)
}

public enum ClaimResolution: Codable, Equatable, Sendable {
    case allPassed(nextSeat: PlayerSeat)
    case exposure(winner: PlayerSeat, concealedTileIDs: [TileInstanceID], groupID: ExposedGroupID)
    case mahjong(winner: PlayerSeat, patternID: String)
}

public enum GameEventPayload: Codable, Equatable, Sendable {
    case gameInitialized(GameConfiguration)
    case charlestonSelectionCommitted(seat: PlayerSeat, tileIDs: [TileInstanceID])
    case charlestonTransferResolved(stage: CharlestonStage)
    case secondCharlestonVoteRecorded(seat: PlayerSeat, continuePassing: Bool)
    case secondCharlestonVoteResolved(startSecond: Bool)
    case courtesyProposalRecorded(seat: PlayerSeat, count: Int)
    case courtesyNegotiationResolved(counts: [PlayerSeat: Int])
    case courtesyTransferResolved
    case tileDrawn(seat: PlayerSeat, tileID: TileInstanceID)
    case tileDiscarded(seat: PlayerSeat, tileID: TileInstanceID, discardID: DiscardID)
    case claimResponseRecorded(seat: PlayerSeat, intent: ClaimIntent)
    case claimWindowResolved(ClaimResolution)
    case jokerExchanged(seat: PlayerSeat, owner: PlayerSeat, groupID: ExposedGroupID, jokerID: TileInstanceID, naturalTileID: TileInstanceID)
    case gameCompleted(GameOutcome)
}

public struct GameEventEnvelope: Codable, Equatable, Identifiable, Sendable {
    public static let schemaVersion = 1
    public let schemaVersion: Int
    public let id: String
    public let sequence: Int
    public let rulesetVersion: RulesetVersion
    public let actor: PlayerSeat?
    public let payload: GameEventPayload

    public init(schemaVersion: Int = Self.schemaVersion, id: String, sequence: Int, rulesetVersion: RulesetVersion, actor: PlayerSeat?, payload: GameEventPayload) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.sequence = sequence
        self.rulesetVersion = rulesetVersion
        self.actor = actor
        self.payload = payload
    }
}

public enum LegalActionKind: String, Codable, Sendable {
    case beginGame, selectCharlestonPass, voteForSecondCharleston, proposeCourtesyPass
    case draw, discard, claimExposure, claimMahjong, passClaim, exchangeJoker, declareMahjong
}

public struct LegalActionDescriptor: Codable, Equatable, Sendable {
    public let kind: LegalActionKind
    public let selectableTileIDs: [TileInstanceID]
    public let requiredTileCount: Int?
    public let allowedCounts: [Int]
    public let targetGroupIDs: [ExposedGroupID]

    public init(kind: LegalActionKind, selectableTileIDs: [TileInstanceID] = [], requiredTileCount: Int? = nil, allowedCounts: [Int] = [], targetGroupIDs: [ExposedGroupID] = []) {
        self.kind = kind
        self.selectableTileIDs = selectableTileIDs
        self.requiredTileCount = requiredTileCount
        self.allowedCounts = allowedCounts
        self.targetGroupIDs = targetGroupIDs
    }
}

public struct RuleViolation: Error, Codable, Equatable, Sendable {
    public let code: String
    public let message: String
    public init(_ code: String, _ message: String) { self.code = code; self.message = message }
}

public struct GameTransition: Equatable, Sendable {
    public let state: GameSnapshot
    public let events: [GameEventEnvelope]
    public init(state: GameSnapshot, events: [GameEventEnvelope]) { self.state = state; self.events = events }
}

public protocol WinningHandValidating: Sendable {
    func patternIDForMahjong(seat: PlayerSeat, claimedTile: TileInstance?, in state: GameSnapshot) -> String?
}

public struct NoWinningHandValidator: WinningHandValidating {
    public init() {}
    public func patternIDForMahjong(seat: PlayerSeat, claimedTile: TileInstance?, in state: GameSnapshot) -> String? { nil }
}

public protocol GameReducing: Sendable {
    func legalActions(in state: GameSnapshot, for seat: PlayerSeat) -> [LegalActionDescriptor]
    func perform(_ action: GameAction, on state: GameSnapshot) throws -> GameTransition
    func replay(_ events: [GameEventEnvelope]) throws -> GameSnapshot
}
