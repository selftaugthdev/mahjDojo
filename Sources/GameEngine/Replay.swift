import Foundation
import Domain

public struct GameReplay: Codable, Equatable, Sendable {
    public static let schemaVersion = 1
    public let schemaVersion: Int
    public let rulesetVersion: RulesetVersion
    public let events: [GameEventEnvelope]

    public init(schemaVersion: Int = Self.schemaVersion, rulesetVersion: RulesetVersion, events: [GameEventEnvelope]) {
        self.schemaVersion = schemaVersion
        self.rulesetVersion = rulesetVersion
        self.events = events
    }
}

public enum PortableGameCodec {
    public static func encoder(prettyPrinted: Bool = false) -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = prettyPrinted ? [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes] : [.sortedKeys]
        return encoder
    }

    public static func encode<T: Encodable>(_ value: T, prettyPrinted: Bool = false) throws -> Data {
        try encoder(prettyPrinted: prettyPrinted).encode(value)
    }

    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        try JSONDecoder().decode(type, from: data)
    }
}

public enum SnapshotCompatibility {
    public static func validate(_ state: GameSnapshot, expectedRuleset: RulesetVersion) throws {
        guard state.schemaVersion == GameSnapshot.schemaVersion else {
            throw RuleViolation("snapshot.schema.unsupported", "Unsupported snapshot schema version \(state.schemaVersion)")
        }
        guard state.rulesetVersion == expectedRuleset else {
            throw RuleViolation("snapshot.ruleset.incompatible", "Snapshot ruleset does not match this engine")
        }
        if let configuration = state.configuration {
            guard configuration.schemaVersion == GameConfiguration.schemaVersion else {
                throw RuleViolation("configuration.schema.unsupported", "Unsupported configuration schema")
            }
            guard configuration.rulesetVersion == expectedRuleset else {
                throw RuleViolation("configuration.ruleset.incompatible", "Configuration ruleset does not match snapshot")
            }
        }
    }
}
