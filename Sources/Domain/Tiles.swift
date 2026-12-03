import Foundation
import Core

public enum NumberedSuit: String, Codable, CaseIterable, Sendable {
    case dots, bams, craks
}

public enum Wind: String, Codable, CaseIterable, Sendable {
    case east, south, west, north
}

public enum Dragon: String, Codable, CaseIterable, Sendable {
    case red, green, white
}

public enum TileIdentity: Codable, Hashable, Sendable {
    case suited(NumberedSuit, rank: Int)
    case wind(Wind)
    case dragon(Dragon)
    case flower(index: Int)
    case joker

    public var accessibilityName: String {
        switch self {
        case let .suited(suit, rank): "\(rank) \(suit.rawValue)"
        case let .wind(wind): "\(wind.rawValue) wind"
        case let .dragon(dragon): "\(dragon.rawValue) dragon"
        case let .flower(index): "flower \(index)"
        case .joker: "joker"
        }
    }

    public var isValid: Bool {
        switch self {
        case let .suited(_, rank): (1...9).contains(rank)
        case let .flower(index): (1...8).contains(index)
        default: true
        }
    }
}

public struct TileInstanceID: StableIdentifier {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}

public struct TileInstance: Codable, Hashable, Identifiable, Sendable {
    public let id: TileInstanceID
    public let identity: TileIdentity

    public init(id: TileInstanceID, identity: TileIdentity) {
        self.id = id
        self.identity = identity
    }
}

