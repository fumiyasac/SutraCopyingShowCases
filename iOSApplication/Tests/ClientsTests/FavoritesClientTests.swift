import Domain
import Foundation
import Testing
@testable import Clients

@Suite("FavoritesLiveStore")
struct FavoritesLiveStoreTests {

    // MARK: - Basics

    @Test func emptyWhenFileMissing() async throws {
        let (store, _) = Self.makeStore()
        let loaded = try await store.load()
        #expect(loaded == .ready([]))
    }

    @Test func savesAndRoundTripsSortedIDs() async throws {
        let (store, url) = Self.makeStore()
        try await store.save(["story-rain", "story-tea", "story-rain"])
        let data = try Data(contentsOf: url)
        let s = String(decoding: data, as: UTF8.self)
        // Sorted ascending, atomic write, version 1.
        #expect(s.contains("\"version\":1"))
        let rainIdx  = s.range(of: "story-rain")?.lowerBound
        let teaIdx   = s.range(of: "story-tea")?.lowerBound
        #expect(rainIdx != nil && teaIdx != nil && rainIdx! < teaIdx!)
        #expect(try await store.load() == .ready(["story-rain", "story-tea"]))
    }

    // MARK: - T03 defect injections

    @Test func corruptJSONDoesNotGetOverwrittenOnSave() async throws {
        let (store, url) = Self.makeStore()
        try "not-json".data(using: .utf8)!.write(to: url)
        #expect(try await store.load() == .corrupted)

        // Save must throw and the file must still contain the bad bytes.
        await #expect(throws: FavoritesWriteError.self) {
            try await store.save(["story-rain"])
        }
        let after = try Data(contentsOf: url)
        #expect(String(decoding: after, as: UTF8.self) == "not-json")
    }

    @Test func unknownVersionIsCorruptedAndBlocksSave() async throws {
        let (store, url) = Self.makeStore()
        try #"{"version":999,"storyIDs":["story-rain"]}"#.data(using: .utf8)!
            .write(to: url)
        #expect(try await store.load() == .corrupted)
        await #expect(throws: FavoritesWriteError.self) {
            try await store.save(["story-rain"])
        }
    }

    @Test func resetMovesOriginalToBackupAndWritesEmpty() async throws {
        let (store, url) = Self.makeStore()
        try #"{"version":999,"storyIDs":[]}"#.data(using: .utf8)!.write(to: url)
        #expect(try await store.load() == .corrupted)

        try await store.reset()
        let loaded = try await store.load()
        #expect(loaded == .ready([]))

        // A backup file exists in the same directory.
        let dir = url.deletingLastPathComponent()
        let siblings = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        #expect(siblings.contains { $0.hasPrefix("favorites.corrupt-") })
    }

    @Test func writesAreSerializedInsideTheActor() async throws {
        let (store, _) = Self.makeStore()
        // Fire many concurrent saves; actor isolation guarantees last-write-wins
        // without data races.
        await withTaskGroup(of: Void.self) { group in
            for i in 0..<20 {
                group.addTask {
                    try? await store.save([StoryID("story-\(i)")])
                }
            }
        }
        let loaded = try await store.load()
        // Whatever won, the file is a valid payload with exactly one ID.
        if case .ready(let ids) = loaded {
            #expect(ids.count == 1)
        } else {
            Issue.record("expected .ready after concurrent writes, got \(loaded)")
        }
    }

    // MARK: - Helpers

    private static func makeStore() -> (FavoritesLiveStore, URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("favorites-tests-\(UUID().uuidString)",
                                    isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("favorites.json")
        return (FavoritesLiveStore(fileURL: url), url)
    }
}
