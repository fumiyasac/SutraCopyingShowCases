import Dependencies
import DependenciesMacros
import Domain
import Foundation

/// Observed state of the favorites persistence layer. Features use `.ready`
/// IDs for optimistic reads; `.corrupted` means the on-disk file exists but
/// can't be interpreted, so saves must be blocked and the user needs an
/// explicit "Reset saved stories" action (spec §04 / §05).
public enum FavoritesLoad: Equatable, Sendable {
    case ready(Set<StoryID>)
    case corrupted
}

/// Contract. `testValue` leaves endpoints unimplemented so tests must inject.
/// The live singleton is actor-backed and persists to Application Support;
/// see `FavoritesClient.live` and `FavoritesLiveStore`.
@DependencyClient
public struct FavoritesClient: Sendable {
    public var load:  @Sendable () async throws -> FavoritesLoad
    public var save:  @Sendable (_ ids: Set<StoryID>) async throws -> Void
    /// Moves the current file aside to `favorites.corrupt-<time>.json` and
    /// writes an empty set. Only meant as a user-triggered recovery.
    public var reset: @Sendable () async throws -> Void
}

extension FavoritesClient: DependencyKey {
    public static let liveValue: FavoritesClient = .live()
    public static let testValue = FavoritesClient()
}

public extension DependencyValues {
    var favoritesClient: FavoritesClient {
        get { self[FavoritesClient.self] }
        set { self[FavoritesClient.self] = newValue }
    }
}

// MARK: - Live

public extension FavoritesClient {
    /// Injectable live factory. In production the URL defaults to
    /// `Application Support/KanazawaWalk/favorites.json`; tests override.
    static func live(fileURL: URL? = nil) -> FavoritesClient {
        let store = FavoritesLiveStore(fileURL: fileURL ?? FavoritesLiveStore.defaultFileURL())
        return FavoritesClient(
            load:  { try await store.load() },
            save:  { ids in try await store.save(ids) },
            reset: { try await store.reset() }
        )
    }
}

public enum FavoritesWriteError: Error, Equatable {
    case blockedByCorruption
}

// MARK: - Store

public actor FavoritesLiveStore {
    private let fileURL: URL
    /// When the on-disk file is unreadable we park it here so a successful
    /// write cannot clobber an unparseable file (spec §05).
    private var isCorrupted = false

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public static func defaultFileURL() -> URL {
        let fm = FileManager.default
        let base: URL
        do {
            base = try fm.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
        } catch {
            base = fm.temporaryDirectory
        }
        let dir = base.appendingPathComponent("KanazawaWalk", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("favorites.json", isDirectory: false)
    }

    // MARK: Load

    public func load() async throws -> FavoritesLoad {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else {
            isCorrupted = false
            return .ready([])
        }
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            isCorrupted = true
            return .corrupted
        }
        guard let payload = try? JSONDecoder().decode(DiskPayload.self, from: data) else {
            isCorrupted = true
            return .corrupted
        }
        guard payload.version == 1 else {
            isCorrupted = true
            return .corrupted
        }
        isCorrupted = false
        let ids = Set(payload.storyIDs.map { StoryID($0) })
        return .ready(ids)
    }

    // MARK: Save

    public func save(_ ids: Set<StoryID>) async throws {
        if isCorrupted {
            throw FavoritesWriteError.blockedByCorruption
        }
        let sorted = ids.map(\.rawValue).sorted()
        let payload = DiskPayload(version: 1, storyIDs: sorted)
        let encoded = try JSONEncoder().encode(payload)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try encoded.write(to: fileURL, options: .atomic)
    }

    // MARK: Reset

    public func reset() async throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: fileURL.path) {
            let suffix = Self.timestampSuffix()
            let backup = fileURL.deletingLastPathComponent()
                .appendingPathComponent("favorites.corrupt-\(suffix).json")
            _ = try? fm.removeItem(at: backup)
            try fm.moveItem(at: fileURL, to: backup)
        }
        isCorrupted = false
        try await save([])
    }

    private static func timestampSuffix() -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
    }
}

// MARK: - Serialization

private struct DiskPayload: Codable {
    let version: Int
    let storyIDs: [String]
}
