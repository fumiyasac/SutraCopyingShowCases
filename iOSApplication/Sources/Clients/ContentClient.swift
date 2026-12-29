import Dependencies
import DependenciesMacros
import Domain
import Foundation

/// Read-side contract for content. Features depend on this, not on Apollo or
/// JSON (spec §05). `testValue` is unimplemented so tests that forget to
/// inject a fake fail loudly instead of going to the network.
@DependencyClient
public struct ContentClient: Sendable {
    public var home:        @Sendable () async throws -> Home
    public var places:      @Sendable (_ category: PlaceCategory) async throws -> [Place]
    public var place:       @Sendable (_ id: PlaceID) async throws -> Place?
    public var stories:     @Sendable (_ page: StoriesRequest) async throws -> StoryPage
    public var story:       @Sendable (_ id: StoryID) async throws -> Story?
    public var itineraries: @Sendable () async throws -> [Itinerary]
    public var itinerary:   @Sendable (_ id: ItineraryID) async throws -> Itinerary?
}

public struct StoriesRequest: Sendable, Hashable {
    public let query: String?
    public let ids: [StoryID]?
    public let first: Int
    public let after: String?

    public init(query: String? = nil, ids: [StoryID]? = nil, first: Int = 10, after: String? = nil) {
        self.query = query
        self.ids = ids
        self.first = first
        self.after = after
    }
}

public struct StoryPage: Sendable, Hashable {
    public let items: [Story]
    public let nextCursor: String?

    public init(items: [Story], nextCursor: String?) {
        self.items = items
        self.nextCursor = nextCursor
    }
}

// MARK: - Dependency key

extension ContentClient: DependencyKey {
    public static let liveValue = ContentClient()
    /// Features in tests that forget to inject a client will trip the
    /// `@DependencyClient` unimplemented closures and `XCTFail`.
    public static let testValue = ContentClient()
}

public extension DependencyValues {
    var contentClient: ContentClient {
        get { self[ContentClient.self] }
        set { self[ContentClient.self] = newValue }
    }
}
