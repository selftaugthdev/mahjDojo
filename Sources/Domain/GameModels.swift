import Foundation
import Core

public enum PlayerSeat: String, Codable, CaseIterable, Sendable {
    case east, south, west, north

    public var next: PlayerSeat {
        switch self {
        case .east: .south
        case .south: .west
        case .west: .north
        case .north: .east
        }
    }

    public var opposite: PlayerSeat {
        switch self {
        case .east: .west
        case .south: .north
        case .west: .east
        case .north: .south
        }
    }

    public func advanced(by offset: Int) -> PlayerSeat {
        let seats = Self.allCases
        let index = seats.firstIndex(of: self)!
        return seats[(index + offset % seats.count + seats.count) % seats.count]
    }
}

public struct RulesetVersion: Codable, Hashable, Sendable {
    public let identifier: String
    public let revision: Int
    public init(identifier: String, revision: Int) {
        self.identifier = identifier
        self.revision = revision
    }
}

public struct PlayerHand: Codable, Equatable, Sendable {
    public var concealedTiles: [TileInstance]
    public var exposedGroups: [ExposedGroup]
    public init(concealedTiles: [TileInstance] = [], exposedGroups: [ExposedGroup] = []) {
        self.concealedTiles = concealedTiles
        self.exposedGroups = exposedGroups
    }
}

public struct ExposedGroupID: StableIdentifier {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}

public enum ExposedGroupKind: String, Codable, CaseIterable, Sendable {
    case pung, kong, quint, sextet

    public var tileCount: Int {
        switch self {
        case .pung: 3
        case .kong: 4
        case .quint: 5
        case .sextet: 6
        }
    }

    public init?(tileCount: Int) {
        guard let value = Self.allCases.first(where: { $0.tileCount == tileCount }) else { return nil }
        self = value
    }
}

public struct ExposedGroup: Codable, Equatable, Identifiable, Sendable {
    public let id: ExposedGroupID
    public let kind: ExposedGroupKind
    public let tiles: [TileInstance]
    public let sourceSeat: PlayerSeat?
    public let claimedTileID: TileInstanceID?

    public init(
        id: ExposedGroupID,
        kind: ExposedGroupKind,
        tiles: [TileInstance],
        sourceSeat: PlayerSeat?,
        claimedTileID: TileInstanceID?
    ) {
        self.id = id
        self.kind = kind
        self.tiles = tiles
        self.sourceSeat = sourceSeat
        self.claimedTileID = claimedTileID
    }
}

public struct DiscardID: StableIdentifier {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}

public struct DiscardRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: DiscardID
    public let tile: TileInstance
    public let seat: PlayerSeat
    public let sequence: Int
    public init(id: DiscardID, tile: TileInstance, seat: PlayerSeat, sequence: Int) {
        self.id = id
        self.tile = tile
        self.seat = seat
        self.sequence = sequence
    }
}

public protocol HandPatternProvider: Sendable {
    var rulesetVersion: RulesetVersion { get }
    var provenance: PatternProvenance { get }
    func patterns() async throws -> [HandPattern]
}

public enum PatternProvenance: String, Codable, Sendable {
    case originalEducationalPractice
    case licensedAnnualCard
}

public struct HandPattern: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let concealed: Bool
    public let groups: [PatternGroup]
    public let score: Int
    public init(id: String, title: String, concealed: Bool, groups: [PatternGroup], score: Int) {
        self.id = id
        self.title = title
        self.concealed = concealed
        self.groups = groups
        self.score = score
    }
}

public struct PatternGroup: Codable, Equatable, Sendable {
    public let count: Int
    public let constraint: String
    public init(count: Int, constraint: String) {
        self.count = count
        self.constraint = constraint
    }
}
