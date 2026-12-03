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

public struct ExposedGroup: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let tiles: [TileInstance]
    public let sourceSeat: PlayerSeat?
    public init(id: UUID = UUID(), tiles: [TileInstance], sourceSeat: PlayerSeat?) {
        self.id = id
        self.tiles = tiles
        self.sourceSeat = sourceSeat
    }
}

public struct DiscardRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let tile: TileInstance
    public let seat: PlayerSeat
    public let sequence: Int
    public init(id: UUID = UUID(), tile: TileInstance, seat: PlayerSeat, sequence: Int) {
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

