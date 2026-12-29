import Foundation

/// Normalized search term shared by the client and the server (spec §05).
/// Steps: NFC, trim, collapse interior whitespace, lowercase, cap at 100 chars.
public struct SearchTerm: Hashable, Sendable {
    public let raw: String
    public let normalized: String

    public init(_ raw: String) {
        self.raw = raw
        var work = raw.precomposedStringWithCanonicalMapping
        work = work.trimmingCharacters(in: .whitespacesAndNewlines)
        work = work
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        work = work.lowercased()
        if work.count > 100 {
            work = String(work.prefix(100))
        }
        self.normalized = work
    }

    public var isEmpty: Bool { normalized.isEmpty }
}
