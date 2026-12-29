import Clients
import Domain
import Foundation
import Testing
@testable import Fixtures

@Suite("T06 — Fixture pagination and query edge cases")
struct FixturePaginationT06Tests {

    // Stories sorted by publishedAt desc, then storyID asc:
    //   rain (2027-03-28), hands (2027-03-14), tea (2027-03-14), pond (2027-02-28)
    private let allIDsInOrder: [StoryID] = [
        "story-rain", "story-hands", "story-tea", "story-pond"
    ]

    // MARK: first = 2 across the full set

    @Test func firstPageOfTwoReturnsRainThenHandsWithCursor() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(first: 2))
        #expect(page.items.map(\.id) == [StoryID("story-rain"), StoryID("story-hands")])
        #expect(page.nextCursor != nil)
    }

    @Test func secondPageReturnsTeaThenPondAndNoCursor() async throws {
        let client = ContentClient.fixture
        let first = try await client.stories(StoriesRequest(first: 2))
        let second = try await client.stories(
            StoriesRequest(first: 2, after: first.nextCursor)
        )
        #expect(second.items.map(\.id) == [StoryID("story-tea"), StoryID("story-pond")])
        #expect(second.nextCursor == nil)
    }

    @Test func retryWithSameCursorIsStable() async throws {
        let client = ContentClient.fixture
        let first = try await client.stories(StoriesRequest(first: 2))
        let retryA = try await client.stories(StoriesRequest(first: 2, after: first.nextCursor))
        let retryB = try await client.stories(StoriesRequest(first: 2, after: first.nextCursor))
        #expect(retryA.items.map(\.id) == retryB.items.map(\.id))
        #expect(retryA.nextCursor == retryB.nextCursor)
    }

    // MARK: query edge cases

    @Test func emptyQueryStringReturnsAll() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(query: "", first: 10))
        #expect(page.items.map(\.id) == allIDsInOrder)
    }

    @Test func percentSignIsTreatedAsLiteralNotWildcard() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(query: "%", first: 10))
        #expect(page.items.isEmpty)
    }

    @Test func underscoreIsTreatedAsLiteralNotWildcard() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(query: "_", first: 10))
        #expect(page.items.isEmpty)
    }

    // MARK: ids edge cases

    @Test func emptyIDsArrayReturnsNothing() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(ids: [], first: 10))
        #expect(page.items.isEmpty)
        #expect(page.nextCursor == nil)
    }

    @Test func unknownIDIsIgnored() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(
            StoriesRequest(ids: [StoryID("story-does-not-exist"),
                                  StoryID("story-rain")], first: 10)
        )
        #expect(page.items.map(\.id) == [StoryID("story-rain")])
    }

    @Test func idsIntersectWithQuery() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(
            StoriesRequest(
                query: "rain",
                ids: [StoryID("story-tea"), StoryID("story-rain")],
                first: 10
            )
        )
        #expect(page.items.map(\.id) == [StoryID("story-rain")])
    }

    // MARK: first clamping

    @Test func firstIsClampedToOneWhenZero() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(first: 0))
        #expect(page.items.count == 1)
    }

    @Test func firstIsClampedToThirtyWhenHuge() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(first: 999))
        #expect(page.items.count == 4) // we only have 4 stories total
        #expect(page.nextCursor == nil)
    }
}
