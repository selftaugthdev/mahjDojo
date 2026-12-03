import Domain

public enum TileLocation: Hashable, Sendable, CustomStringConvertible {
    case wall
    case concealed(PlayerSeat)
    case exposed(PlayerSeat, ExposedGroupID)
    case discard(DiscardID)
    case charlestonTransfer(PlayerSeat)

    public var description: String {
        switch self {
        case .wall: "wall"
        case let .concealed(seat): "concealed:\(seat.rawValue)"
        case let .exposed(seat, group): "exposed:\(seat.rawValue):\(group.rawValue)"
        case let .discard(id): "discard:\(id.rawValue)"
        case let .charlestonTransfer(seat): "charleston:\(seat.rawValue)"
        }
    }
}

public struct TileConservationReport: Equatable, Sendable {
    public let duplicates: [TileInstanceID: [TileLocation]]
    public let missing: Set<TileInstanceID>
    public let unexpected: Set<TileInstanceID>
    public let identityMismatches: Set<TileInstanceID>
    public let invalidIdentities: Set<TileInstanceID>

    public var isValid: Bool {
        duplicates.isEmpty && missing.isEmpty && unexpected.isEmpty && identityMismatches.isEmpty && invalidIdentities.isEmpty
    }
}

public struct GameStateInvariantValidator: Sendable {
    private let expectedByID: [TileInstanceID: TileInstance]

    public init(expectedInventory: [TileInstance]) {
        expectedByID = Dictionary(uniqueKeysWithValues: expectedInventory.map { ($0.id, $0) })
    }

    public func tileConservation(in state: GameSnapshot) -> TileConservationReport {
        var locations: [TileInstanceID: [TileLocation]] = [:]
        var actualByID: [TileInstanceID: TileInstance] = [:]

        func record(_ tile: TileInstance, at location: TileLocation) {
            locations[tile.id, default: []].append(location)
            actualByID[tile.id] = tile
        }

        state.wall.forEach { record($0, at: .wall) }
        for seat in PlayerSeat.allCases {
            let hand = state.hands[seat] ?? PlayerHand()
            hand.concealedTiles.forEach { record($0, at: .concealed(seat)) }
            for group in hand.exposedGroups {
                group.tiles.forEach { record($0, at: .exposed(seat, group.id)) }
            }
        }
        state.discards.forEach { record($0.tile, at: .discard($0.id)) }
        switch state.phase {
        case let .charleston(charleston):
            for (seat, tiles) in charleston.pendingSelections {
                tiles.forEach { record($0, at: .charlestonTransfer(seat)) }
            }
        case let .courtesySelection(courtesy):
            for (seat, tiles) in courtesy.pendingSelections {
                tiles.forEach { record($0, at: .charlestonTransfer(seat)) }
            }
        default: break
        }

        let expectedIDs = Set(expectedByID.keys)
        let actualIDs = Set(locations.keys)
        let duplicates = locations.filter { $0.value.count != 1 }
        let mismatches = Set(actualByID.compactMap { id, tile in expectedByID[id] == tile ? nil : id })
        let invalid = Set(actualByID.compactMap { id, tile in tile.identity.isValid ? nil : id })
        return TileConservationReport(
            duplicates: duplicates,
            missing: expectedIDs.subtracting(actualIDs),
            unexpected: actualIDs.subtracting(expectedIDs),
            identityMismatches: mismatches,
            invalidIdentities: invalid
        )
    }

    public func validate(_ state: GameSnapshot) throws {
        guard state.phase != .notStarted else { return }
        guard tileConservation(in: state).isValid else {
            throw RuleViolation("state.tile-conservation.failed", "A physical tile is duplicated, missing, unexpected, or invalid")
        }
        guard Set(state.hands.keys) == Set(PlayerSeat.allCases) else {
            throw RuleViolation("state.players.invalid", "Exactly four player hands are required")
        }
        for hand in state.hands.values {
            for group in hand.exposedGroups where group.kind.tileCount != group.tiles.count {
                throw RuleViolation("state.exposure.size.invalid", "Exposure kind does not match its tile count")
            }
        }
    }
}

