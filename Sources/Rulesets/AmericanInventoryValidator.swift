import Domain
import GameEngine

public enum AmericanInventoryValidator {
    public static func validate(_ tiles: [TileInstance]) throws {
        guard tiles.count == 152 else {
            throw RuleViolation("inventory.count.invalid", "American practice inventory must contain exactly 152 tiles")
        }
        guard Set(tiles.map(\.id)).count == tiles.count else {
            throw RuleViolation("inventory.id.duplicate", "Every physical tile identifier must be unique")
        }
        guard tiles.allSatisfy({ $0.identity.isValid }) else {
            throw RuleViolation("inventory.identity.invalid", "Inventory contains an invalid logical tile identity")
        }

        for suit in NumberedSuit.allCases {
            let count = tiles.filter {
                if case .suited(suit, _) = $0.identity { true } else { false }
            }.count
            guard count == 36 else {
                throw RuleViolation("inventory.suit.count.invalid", "Each numbered suit must contain 36 tiles")
            }
            for rank in 1...9 {
                guard tiles.filter({ $0.identity == .suited(suit, rank: rank) }).count == 4 else {
                    throw RuleViolation("inventory.rank.count.invalid", "Every numbered tile must have four physical copies")
                }
            }
        }
        guard tiles.filter({ if case .wind = $0.identity { true } else { false } }).count == 16,
              tiles.filter({ if case .dragon = $0.identity { true } else { false } }).count == 12,
              tiles.filter({ $0.identity == .flower }).count == 8,
              tiles.filter({ $0.identity == .joker }).count == 8 else {
            throw RuleViolation("inventory.honor.count.invalid", "Wind, dragon, flower, or joker count is invalid")
        }
    }
}

