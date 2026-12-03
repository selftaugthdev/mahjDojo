import Foundation

public protocol StableIdentifier: Codable, Hashable, RawRepresentable, Sendable
where RawValue == String {}

public struct SeededGenerator: RandomNumberGenerator, Codable, Hashable, Sendable {
    public private(set) var state: UInt64

    public init(seed: UInt64) {
        // SplitMix64 accepts zero, but avoiding an all-zero public state makes diagnostics clearer.
        self.state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58476D1CE4E5B9
        value = (value ^ (value >> 27)) &* 0x94D049BB133111EB
        return value ^ (value >> 31)
    }
}

