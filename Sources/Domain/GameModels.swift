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
    var datasetID: String { get }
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
    public let educationalDescription: String
    public let difficulty: String
    public let skillTags: [String]
    public let concealed: Bool
    public let groups: [PatternGroup]
    public let score: Int
    public let provenance: PatternProvenance
    public init(
        id: String,
        title: String,
        concealed: Bool,
        groups: [PatternGroup],
        score: Int,
        educationalDescription: String = "",
        difficulty: String = "beginner",
        skillTags: [String] = [],
        provenance: PatternProvenance = .originalEducationalPractice
    ) {
        self.id = id
        self.title = title
        self.educationalDescription = educationalDescription
        self.difficulty = difficulty
        self.skillTags = skillTags
        self.concealed = concealed
        self.groups = groups
        self.score = score
        self.provenance = provenance
    }
}

public enum PatternGroupKind: String, Codable, CaseIterable, Sendable {
    case single, pair, pung, kong, quint, sextet
    public init?(tileCount: Int) {
        switch tileCount { case 1: self = .single; case 2: self = .pair; case 3: self = .pung; case 4: self = .kong; case 5: self = .quint; case 6: self = .sextet; default: return nil }
    }
    public var tileCount: Int {
        switch self { case .single: 1; case .pair: 2; case .pung: 3; case .kong: 4; case .quint: 5; case .sextet: 6 }
    }
}

public enum PatternConstraint: Codable, Equatable, Sendable {
    case exact(TileIdentity)
    case anySuited
    case anyWind
    case anyDragon
    case flower
    case sameSuit(referenceGroupID: String)
    case differentSuit(referenceGroupID: String)
    case suitedRank(rank: Int, referenceGroupID: String?)
    case associatedDragon(referenceGroupID: String)

    private enum CodingKeys: String, CodingKey { case type, identity, referenceGroupID, rank }
    private enum Kind: String, Codable { case exact, anySuited, anyWind, anyDragon, flower, sameSuit, differentSuit, suitedRank, associatedDragon }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        switch try c.decode(Kind.self, forKey: .type) {
        case .exact: self = .exact(try c.decode(TileIdentity.self, forKey: .identity))
        case .anySuited: self = .anySuited
        case .anyWind: self = .anyWind
        case .anyDragon: self = .anyDragon
        case .flower: self = .flower
        case .sameSuit: self = .sameSuit(referenceGroupID: try c.decode(String.self, forKey: .referenceGroupID))
        case .differentSuit: self = .differentSuit(referenceGroupID: try c.decode(String.self, forKey: .referenceGroupID))
        case .suitedRank: self = .suitedRank(rank: try c.decode(Int.self, forKey: .rank), referenceGroupID: try c.decodeIfPresent(String.self, forKey: .referenceGroupID))
        case .associatedDragon: self = .associatedDragon(referenceGroupID: try c.decode(String.self, forKey: .referenceGroupID))
        }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .exact(let identity): try c.encode(Kind.exact, forKey: .type); try c.encode(identity, forKey: .identity)
        case .anySuited: try c.encode(Kind.anySuited, forKey: .type)
        case .anyWind: try c.encode(Kind.anyWind, forKey: .type)
        case .anyDragon: try c.encode(Kind.anyDragon, forKey: .type)
        case .flower: try c.encode(Kind.flower, forKey: .type)
        case .sameSuit(let ref): try c.encode(Kind.sameSuit, forKey: .type); try c.encode(ref, forKey: .referenceGroupID)
        case .differentSuit(let ref): try c.encode(Kind.differentSuit, forKey: .type); try c.encode(ref, forKey: .referenceGroupID)
        case .suitedRank(let rank, let ref): try c.encode(Kind.suitedRank, forKey: .type); try c.encode(rank, forKey: .rank); try c.encodeIfPresent(ref, forKey: .referenceGroupID)
        case .associatedDragon(let ref): try c.encode(Kind.associatedDragon, forKey: .type); try c.encode(ref, forKey: .referenceGroupID)
        }
    }
}

public enum JokerPolicy: String, Codable, Sendable { case prohibited, groupsOfThreeOrMore }
public enum ExposurePolicy: String, Codable, Sendable { case concealedOrExposed, concealedOnly }

public struct PatternGroup: Codable, Equatable, Sendable {
    public let id: String
    public let count: Int
    public let kind: PatternGroupKind
    public let constraint: PatternConstraint
    public let jokerPolicy: JokerPolicy
    public let exposurePolicy: ExposurePolicy
    public let minimumNaturalTiles: Int
    public init(
        id: String,
        count: Int,
        kind: PatternGroupKind? = nil,
        constraint: PatternConstraint,
        jokerPolicy: JokerPolicy = .groupsOfThreeOrMore,
        exposurePolicy: ExposurePolicy = .concealedOrExposed,
        minimumNaturalTiles: Int? = nil
    ) {
        self.id = id
        self.count = count
        self.kind = kind ?? PatternGroupKind(tileCount: count)!
        self.constraint = constraint
        self.jokerPolicy = jokerPolicy
        self.exposurePolicy = exposurePolicy
        self.minimumNaturalTiles = minimumNaturalTiles ?? (count < 3 ? count : 1)
    }
}
