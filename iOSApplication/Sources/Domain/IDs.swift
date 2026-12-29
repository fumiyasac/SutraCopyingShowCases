import Foundation

// Typed IDs so a PlaceID cannot be accidentally used as a StoryID at a call site.
public struct TypedID<Owner>: Hashable, Sendable, Codable, RawRepresentable, CustomStringConvertible, ExpressibleByStringLiteral {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public init(stringLiteral value: StringLiteralType) { self.rawValue = value }
    public init(from decoder: Decoder) throws {
        self.rawValue = try decoder.singleValueContainer().decode(String.self)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(rawValue)
    }
    public var description: String { rawValue }
}

public enum PlaceIDTag: Sendable {}
public enum StoryIDTag: Sendable {}
public enum ItineraryIDTag: Sendable {}
public enum PhotoIDTag: Sendable {}

public typealias PlaceID = TypedID<PlaceIDTag>
public typealias StoryID = TypedID<StoryIDTag>
public typealias ItineraryID = TypedID<ItineraryIDTag>
public typealias PhotoID = TypedID<PhotoIDTag>
