import Domain

public enum PublicGamePhase: Codable, Equatable, Sendable {
    case notStarted
    case charleston(stage: CharlestonStage, waitingFor: [PlayerSeat])
    case optionalCharlestonVote(waitingFor: [PlayerSeat])
    case courtesyNegotiation(waitingFor: [PlayerSeat])
    case courtesySelection(waitingFor: [PlayerSeat])
    case awaitingDraw(PlayerSeat)
    case awaitingDiscard(PlayerSeat)
    case awaitingClaims(discarder: PlayerSeat, waitingFor: [PlayerSeat])
    case completed(GameOutcome)
}

public struct OpponentPublicState: Codable, Equatable, Sendable {
    public let seat: PlayerSeat
    public let concealedTileCount: Int
    public let exposedGroups: [ExposedGroup]

    public init(seat: PlayerSeat, concealedTileCount: Int, exposedGroups: [ExposedGroup]) {
        self.seat = seat
        self.concealedTileCount = concealedTileCount
        self.exposedGroups = exposedGroups
    }
}

public struct PlayerVisibleState: Codable, Equatable, Sendable {
    public let viewer: PlayerSeat
    public let ownHand: PlayerHand
    public let opponents: [OpponentPublicState]
    public let discards: [DiscardRecord]
    public let wallCount: Int
    public let dealer: PlayerSeat?
    public let phase: PublicGamePhase
    public let ownPendingCharlestonTileIDs: [TileInstanceID]
    public let legalActions: [LegalActionDescriptor]

    public init(viewer: PlayerSeat, ownHand: PlayerHand, opponents: [OpponentPublicState], discards: [DiscardRecord], wallCount: Int, dealer: PlayerSeat?, phase: PublicGamePhase, ownPendingCharlestonTileIDs: [TileInstanceID], legalActions: [LegalActionDescriptor]) {
        self.viewer = viewer
        self.ownHand = ownHand
        self.opponents = opponents
        self.discards = discards
        self.wallCount = wallCount
        self.dealer = dealer
        self.phase = phase
        self.ownPendingCharlestonTileIDs = ownPendingCharlestonTileIDs
        self.legalActions = legalActions
    }
}
