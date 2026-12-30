import Apollo
import ApolloAPI
import Clients
import Domain
import Foundation
import GraphQLAPI

public enum LiveContentError: Error, Equatable {
    case notFound
    case offline
    case timeout
    case server(String)
    case decoding(String)
}

// MARK: - Factory

public extension ContentClient {
    /// Apollo-backed implementation. Default `cachePolicy` is `.cacheFirst`
    /// (spec §05). Features that need a fresh round-trip (refresh, Try
    /// again) will lift this policy in a later pass.
    static func live(
        endpoint: URL,
        headers: [String: String] = [:]
    ) -> ContentClient {
        let apollo = Self.makeApolloClient(endpoint: endpoint, headers: headers)
        let mapper = LiveMapper()
        return Self.liveContentClient(apollo: apollo, mapper: mapper)
    }
}

extension ContentClient {
    static func liveContentClient(apollo: ApolloClient, mapper: LiveMapper) -> ContentClient {
        ContentClient(
            home: {
                let data = try await Self.run(apollo: apollo, query: HomeQuery())
                return try mapper.home(data.home)
            },
            places: { category in
                let gql = mapper.graphqlCategory(from: category)
                let data = try await Self.run(apollo: apollo, query: PlacesQuery(category: GraphQLEnum(gql)))
                return try data.places.map { try mapper.placeSlim($0.fragments.placeSlim) }
            },
            place: { id in
                do {
                    let data = try await Self.run(apollo: apollo, query: PlaceQuery(id: id.rawValue))
                    guard let place = data.place else { return nil }
                    return try mapper.placeFull(place.fragments.placeFull)
                } catch LiveContentError.notFound {
                    return nil
                }
            },
            stories: { req in
                let data = try await Self.run(apollo: apollo, query: StoriesQuery(
                    query: req.query.map { .some($0) } ?? nil,
                    ids: req.ids.map { .some($0.map(\.rawValue)) } ?? nil,
                    first: Int32(req.first),
                    after: req.after.map { .some($0) } ?? nil
                ))
                let items = try data.stories.items.map { try mapper.storySlim($0.fragments.storySlim) }
                return StoryPage(items: items, nextCursor: data.stories.nextCursor)
            },
            story: { id in
                do {
                    let data = try await Self.run(apollo: apollo, query: StoryQuery(id: id.rawValue))
                    guard let story = data.story else { return nil }
                    return try mapper.storyFull(story.fragments.storyFull)
                } catch LiveContentError.notFound {
                    return nil
                }
            },
            itineraries: {
                let data = try await Self.run(apollo: apollo, query: ItinerariesQuery())
                return try data.itineraries.map { try mapper.itinerarySlim($0.fragments.itinerarySlim) }
            },
            itinerary: { id in
                do {
                    let data = try await Self.run(apollo: apollo, query: ItineraryQuery(id: id.rawValue))
                    guard let it = data.itinerary else { return nil }
                    return try mapper.itineraryFull(it.fragments.itineraryFull)
                } catch LiveContentError.notFound {
                    return nil
                }
            }
        )
    }
}

// MARK: - Transport

extension ContentClient {
    static func makeApolloClient(
        endpoint: URL,
        headers: [String: String],
        sessionConfiguration: URLSessionConfiguration = .default
    ) -> ApolloClient {
        let store = ApolloStore(cache: InMemoryNormalizedCache())
        let urlSession = URLSession(configuration: sessionConfiguration)
        let transport = RequestChainNetworkTransport(
            urlSession: urlSession,
            interceptorProvider: DefaultInterceptorProvider.shared,
            store: store,
            endpointURL: endpoint,
            additionalHeaders: headers
        )
        return ApolloClient(networkTransport: transport, store: store)
    }

    /// Test-only entry point: exposes the URLSessionConfiguration so tests
    /// can inject a stubbed URLProtocol.
    public static func liveForTests(
        endpoint: URL,
        headers: [String: String] = [:],
        urlSessionConfiguration: URLSessionConfiguration
    ) -> ContentClient {
        let apollo = makeApolloClient(
            endpoint: endpoint,
            headers: headers,
            sessionConfiguration: urlSessionConfiguration
        )
        let mapper = LiveMapper()
        return liveContentClient(apollo: apollo, mapper: mapper)
    }

    /// Runs a single-response query and returns the data payload. Errors
    /// land in LiveContentError so Features can discriminate (spec §05).
    static func run<Q: GraphQLQuery>(
        apollo: ApolloClient,
        query: Q,
        cachePolicy: CachePolicy.Query.SingleResponse = .cacheFirst
    ) async throws -> Q.Data where Q.ResponseFormat == SingleResponseFormat {
        let response: GraphQLResponse<Q>
        do {
            response = try await apollo.fetch(query: query, cachePolicy: cachePolicy)
        } catch let urlError as URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                throw LiveContentError.offline
            case .timedOut:
                throw LiveContentError.timeout
            default:
                throw LiveContentError.server(urlError.localizedDescription)
            }
        } catch {
            throw LiveContentError.server(String(describing: error))
        }
        if let errors = response.errors, !errors.isEmpty {
            let messages = errors.map(\.message).compactMap { $0 }.joined(separator: "; ")
            if messages.lowercased().contains("not found") {
                throw LiveContentError.notFound
            }
            throw LiveContentError.server(messages)
        }
        guard let data = response.data else {
            throw LiveContentError.decoding("empty response")
        }
        return data
    }
}
