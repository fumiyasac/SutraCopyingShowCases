import Apollo
import ApolloAPI
import Clients
import Domain
import Fixtures
import Foundation
import GraphQLAPI
import Testing
@testable import Infrastructure

/// T10 parity. Without a running backend (lane B), we stub the network
/// layer with a URLProtocol that answers each operation with
/// fixture-shaped JSON and compare the LiveContentClient's output to
/// ContentClient.fixture. This locks the Apollo decoding + mapper path
/// against the one source of truth.
@Suite("T10 — Fixture / Live parity via stubbed Apollo transport", .serialized)
struct LiveParityT10Tests {

    @Test func storiesQueryRainMatchesFixture() async throws {
        StubURLProtocol.stub = { _ in
            let json: [String: Any] = [
                "data": [
                    "stories": [
                        "__typename": "StoryPage",
                        "items": [storyJSON(story: FixtureContent.shared.storiesByID[StoryID("story-rain")]!)],
                        "nextCursor": NSNull()
                    ]
                ]
            ]
            return try JSONSerialization.data(withJSONObject: json)
        }

        let live = Self.makeLiveClient()
        let livePage = try await live.stories(StoriesRequest(query: "rain", first: 10))
        let fixPage = try await ContentClient.fixture.stories(StoriesRequest(query: "rain", first: 10))

        #expect(livePage.items.map(\.id) == fixPage.items.map(\.id))
        #expect(livePage.items.count == fixPage.items.count)
        #expect((livePage.nextCursor == nil) == (fixPage.nextCursor == nil))
    }

    @Test func placesQuerySightsMatchesFixtureCountAndOrder() async throws {
        StubURLProtocol.stub = { _ in
            let sights = FixtureContent.shared.places.filter { $0.category == .sights }
            let json: [String: Any] = [
                "data": [
                    "places": sights.map { placeSlimJSON(place: $0) }
                ]
            ]
            return try JSONSerialization.data(withJSONObject: json)
        }

        let live = Self.makeLiveClient()
        let liveList = try await live.places(.sights)
        let fixList = try await ContentClient.fixture.places(.sights)

        #expect(liveList.map(\.id) == fixList.map(\.id))
        #expect(liveList.count == fixList.count)
    }

    @Test func placeQueryNotFoundReturnsNilFromBothClients() async throws {
        StubURLProtocol.stub = { _ in
            // A spec-shaped "null" response: data.place = null, no errors.
            let json: [String: Any] = ["data": ["place": NSNull()]]
            return try JSONSerialization.data(withJSONObject: json)
        }

        let live = Self.makeLiveClient()
        let livePlace = try await live.place(PlaceID("place-does-not-exist"))
        let fixPlace = try await ContentClient.fixture.place(PlaceID("place-does-not-exist"))

        #expect(livePlace == nil)
        #expect(fixPlace == nil)
    }

    // MARK: - Helpers

    private static func makeLiveClient() -> ContentClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        // Attach a fresh session configuration so Apollo picks up the stub.
        return ContentClient.liveForTests(endpoint: URL(string: "https://parity.test/graphql")!,
                                          urlSessionConfiguration: config)
    }
}

// MARK: - JSON helpers

private func photoJSON(_ p: Photo) -> [String: Any] {
    [
        "__typename": "Photo",
        "id": p.id.rawValue,
        "assetKey": p.assetKey,
        "alt": p.alt,
        "caption": p.caption as Any? ?? NSNull()
    ]
}

private func placeSlimJSON(place p: Place) -> [String: Any] {
    [
        "__typename": "Place",
        "id": p.id.rawValue,
        "category": p.category.rawValue,
        "title": p.title,
        "area": p.area,
        "summary": p.summary,
        "isSample": p.isSample,
        "startsAt": p.startsAt.map(ISO8601DateFormatter().string(from:)) as Any? ?? NSNull(),
        "endsAt": p.endsAt.map(ISO8601DateFormatter().string(from:)) as Any? ?? NSNull(),
        "photos": p.photos.map(photoJSON)
    ]
}

private func storyJSON(story s: Story) -> [String: Any] {
    [
        "__typename": "Story",
        "id": s.id.rawValue,
        "title": s.title,
        "summary": s.summary,
        "publishedAt": ISO8601DateFormatter().string(from: s.publishedAt),
        "minutes": s.minutes,
        "tags": s.tags,
        "cover": photoJSON(s.cover)
    ]
}

// MARK: - URLProtocol stub

final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    // Last-write-wins; tests set this before each call.
    nonisolated(unsafe) static var stub: (@Sendable (URLRequest) throws -> Data)?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        do {
            let data = try Self.stub?(request) ?? Data()
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
    override func stopLoading() {}
}
