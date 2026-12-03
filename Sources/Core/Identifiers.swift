import Foundation

public protocol StableIdentifier: Codable, Hashable, RawRepresentable, Sendable
where RawValue == String {}

/// A lossless, JavaScript-safe representation of an unsigned 64-bit value.
/// JSON encodes this as a fixed-width hexadecimal string instead of an IEEE-754 number.
public struct PortableUInt64: Codable, Hashable, Sendable, CustomStringConvertible {
    public let rawValue: UInt64

    public init(_ rawValue: UInt64) { self.rawValue = rawValue }

    public var description: String { String(format: "0x%016llx", rawValue) }

    public init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        guard value.hasPrefix("0x"), value.count == 18,
              let parsed = UInt64(value.dropFirst(2), radix: 16) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "Expected 0x plus 16 hexadecimal digits")
            )
        }
        rawValue = parsed
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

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

    public mutating func nextIndex(upperBound: Int) -> Int {
        precondition(upperBound > 0)
        return Int(next() % UInt64(upperBound))
    }

    public mutating func shuffle<Element>(_ elements: inout [Element]) {
        guard elements.count > 1 else { return }
        for index in stride(from: elements.count - 1, through: 1, by: -1) {
            elements.swapAt(index, nextIndex(upperBound: index + 1))
        }
    }
}
