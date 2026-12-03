import Foundation
import Domain

public struct RecordedAction: Codable, Equatable, Sendable {
    public let sequence: Int
    public let action: GameAction
    public init(sequence: Int, action: GameAction) {
        self.sequence = sequence
        self.action = action
    }
}

public struct GameReplay: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public let rulesetVersion: RulesetVersion
    public let seed: UInt64
    public let actions: [RecordedAction]
    public init(schemaVersion: Int = 1, rulesetVersion: RulesetVersion, seed: UInt64, actions: [RecordedAction]) {
        self.schemaVersion = schemaVersion
        self.rulesetVersion = rulesetVersion
        self.seed = seed
        self.actions = actions
    }
}

