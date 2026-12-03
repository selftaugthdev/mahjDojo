import Domain
import GameEngine

public struct StructuralExposure: Equatable, Sendable {
    public let kind: ExposedGroupKind
    public let representedIdentity: TileIdentity
    public let tiles: [TileInstance]
}

public enum AmericanExposureValidator {
    public static func validate(tiles: [TileInstance]) throws -> StructuralExposure {
        guard let kind = ExposedGroupKind(tileCount: tiles.count) else {
            throw RuleViolation("exposure.size.invalid", "An exposure must contain three, four, five, or six tiles")
        }
        let naturalIdentities = Set(tiles.compactMap { tile in tile.identity == .joker ? nil : tile.identity })
        guard naturalIdentities.count == 1, let representedIdentity = naturalIdentities.first else {
            throw RuleViolation("exposure.identity.invalid", "An exposure needs matching natural tiles and may include jokers")
        }
        return StructuralExposure(kind: kind, representedIdentity: representedIdentity, tiles: tiles)
    }

    public static func representedIdentity(of group: ExposedGroup) throws -> TileIdentity {
        try validate(tiles: group.tiles).representedIdentity
    }
}

