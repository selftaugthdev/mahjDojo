import Domain

public enum AmericanPracticeRuleset {
    public static let version = RulesetVersion(identifier: "american-practice", revision: 1)

    public static func standardTileSet() -> [TileInstance] {
        var tiles: [TileInstance] = []
        func append(_ identity: TileIdentity, copies: Int) {
            for copy in 1...copies {
                let id = TileInstanceID(rawValue: "\(identity.accessibilityName.replacingOccurrences(of: " ", with: "-"))-\(copy)")
                tiles.append(TileInstance(id: id, identity: identity))
            }
        }
        for suit in NumberedSuit.allCases {
            for rank in 1...9 { append(.suited(suit, rank: rank), copies: 4) }
        }
        for wind in Wind.allCases { append(.wind(wind), copies: 4) }
        for dragon in Dragon.allCases { append(.dragon(dragon), copies: 4) }
        for index in 1...8 { append(.flower(index: index), copies: 1) }
        append(.joker, copies: 8)
        return tiles
    }
}

