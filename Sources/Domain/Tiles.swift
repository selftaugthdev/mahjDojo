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

    public var associatedSuit: NumberedSuit {
        switch self {
        case .red: .craks
        case .green: .bams
        case .white: .dots
        }
    }
}

public enum TileIdentity: Codable, Hashable, Sendable {
    case suited(NumberedSuit, rank: Int)
    case wind(Wind)
    case dragon(Dragon)
    case flower
    case joker

    public var code: String {
        switch self {
        case let .suited(suit, rank): "\(suit.rawValue)-\(rank)"
        case let .wind(wind): "wind-\(wind.rawValue)"
        case let .dragon(dragon): "dragon-\(dragon.rawValue)"
        case .flower: "flower"
        case .joker: "joker"
        }
    }

    public init?(code: String) {
        let parts = code.split(separator: "-").map(String.init)
        if parts.count == 2, let suit = NumberedSuit(rawValue: parts[0]), let rank = Int(parts[1]) {
            self = .suited(suit, rank: rank)
        } else if parts.count == 2, parts[0] == "wind", let wind = Wind(rawValue: parts[1]) {
            self = .wind(wind)
        } else if parts.count == 2, parts[0] == "dragon", let dragon = Dragon(rawValue: parts[1]) {
            self = .dragon(dragon)
        } else if code == "flower" {
            self = .flower
        } else if code == "joker" {
            self = .joker
        } else {
            return nil
        }
        guard isValid else { return nil }
    }

    public init(from decoder: Decoder) throws {
        let code = try decoder.singleValueContainer().decode(String.self)
        guard let value = Self(code: code) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "Invalid tile code: \(code)")
            )
        }
        self = value
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(code)
    }

    public var accessibilityName: String {
        switch self {
        case let .suited(suit, rank): "\(rank) \(suit.rawValue)"
        case let .wind(wind): "\(wind.rawValue) wind"
        case let .dragon(dragon): "\(dragon.rawValue) dragon"
        case .flower: "flower"
        case .joker: "joker"
        }
    }

    public var isValid: Bool {
        switch self {
        case let .suited(_, rank): (1...9).contains(rank)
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
    public let artworkVariant: String?

    public init(id: TileInstanceID, identity: TileIdentity, artworkVariant: String? = nil) {
        self.id = id
        self.identity = identity
        self.artworkVariant = artworkVariant
    }
}
