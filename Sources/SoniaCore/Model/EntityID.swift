import Foundation

/// An identifier that cannot be mixed up with another entity's. Encodes as a plain UUID string.
nonisolated public struct EntityID<Entity>: Hashable, Sendable {
    public let rawValue: UUID

    public init(_ rawValue: UUID = UUID()) {
        self.rawValue = rawValue
    }

    public init?(_ string: String) {
        guard let value = UUID(uuidString: string) else { return nil }
        rawValue = value
    }
}

nonisolated extension EntityID: Codable {
    public init(from decoder: any Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(UUID.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

nonisolated extension EntityID: CustomStringConvertible {
    public var description: String { rawValue.uuidString.lowercased() }
}
