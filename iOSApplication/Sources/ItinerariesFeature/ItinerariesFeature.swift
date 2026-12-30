import Clients
import ComposableArchitecture
import Domain
import Foundation
import PlaceFeature

/// I01 + I02. The Path stores two kinds of pushes: the itinerary detail and
/// the place detail from any stop. From Itineraries, PlaceFeature always
/// hides related stories so a tap never leaks back to the Explore stack
/// (spec §04 rule 4).
@Reducer
public struct ItinerariesFeature: Sendable {

    public enum Status: Equatable, Sendable { case idle, loading, loaded, failed }

    @ObservableState
    public struct State: Equatable {
        public var status: Status
        public var items: [Itinerary]
        public var path = StackState<Path.State>()

        public init(status: Status = .idle, items: [Itinerary] = []) {
            self.status = status
            self.items = items
        }
    }

    @Reducer
    public enum Path {
        case itinerary(ItineraryDetailFeature)
        case place(PlaceFeature)
    }

    @CasePathable
    public enum Action: ViewAction {
        case view(View)
        case response(Result<[Itinerary], EquatableError>)
        case path(StackActionOf<Path>)

        @CasePathable
        public enum View {
            case task
            case tryAgainTapped
            case rowTapped(ItineraryID)
        }
    }

    @Dependency(\.contentClient) var contentClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task):
                guard state.status == .idle else { return .none }
                return load(&state)

            case .view(.tryAgainTapped):
                return load(&state)

            case .view(.rowTapped(let id)):
                state.path.append(.itinerary(ItineraryDetailFeature.State(itineraryID: id)))
                return .none

            case .response(.success(let items)):
                state.items = items
                state.status = .loaded
                return .none

            case .response(.failure):
                state.status = .failed
                return .none

            // When the detail reports "stop tapped", push a Place onto the
            // Itineraries stack so Back returns to the same detail position.
            case .path(.element(id: _, action: .itinerary(.delegate(.stopTapped(let placeID))))):
                state.path.append(
                    .place(PlaceFeature.State(placeID: placeID, showsRelatedStories: false))
                )
                return .none

            case .path:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }

    private func load(_ state: inout State) -> Effect<Action> {
        state.status = .loading
        return .run { send in
            do {
                let list = try await contentClient.itineraries()
                await send(.response(.success(list)))
            } catch {
                await send(.response(.failure(EquatableError(error))))
            }
        }
    }
}

// MARK: - I02

@Reducer
public struct ItineraryDetailFeature: Sendable {

    public enum Status: Equatable, Sendable {
        case idle, loading, loaded, failed, notFound
    }

    @ObservableState
    public struct State: Equatable {
        public let itineraryID: ItineraryID
        public var status: Status
        public var itinerary: Itinerary?

        public init(itineraryID: ItineraryID, status: Status = .idle, itinerary: Itinerary? = nil) {
            self.itineraryID = itineraryID
            self.status = status
            self.itinerary = itinerary
        }
    }

    @CasePathable
    public enum Action: ViewAction, Equatable {
        case view(View)
        case response(Result<Itinerary?, EquatableError>)
        case delegate(Delegate)

        @CasePathable
        public enum View: Equatable {
            case task
            case tryAgainTapped
            case stopRowTapped(PlaceID)
        }

        @CasePathable
        public enum Delegate: Equatable {
            case stopTapped(PlaceID)
        }
    }

    @Dependency(\.contentClient) var contentClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task):
                guard state.status == .idle else { return .none }
                return load(&state)

            case .view(.tryAgainTapped):
                return load(&state)

            case .view(.stopRowTapped(let placeID)):
                return .send(.delegate(.stopTapped(placeID)))

            case .response(.success(.some(let it))):
                state.itinerary = it
                state.status = .loaded
                return .none

            case .response(.success(.none)):
                state.itinerary = nil
                state.status = .notFound
                return .none

            case .response(.failure):
                state.status = .failed
                return .none

            case .delegate:
                return .none
            }
        }
    }

    private func load(_ state: inout State) -> Effect<Action> {
        state.status = .loading
        let id = state.itineraryID
        return .run { send in
            do {
                let it = try await contentClient.itinerary(id)
                await send(.response(.success(it)))
            } catch {
                await send(.response(.failure(EquatableError(error))))
            }
        }
    }
}

// MARK: - Path Equatable

extension ItinerariesFeature.Path.State: Equatable {}

// MARK: - EquatableError

public struct EquatableError: Equatable, Error, Sendable {
    public let message: String
    public init(_ error: Error) { self.message = String(describing: error) }
    public static func == (lhs: EquatableError, rhs: EquatableError) -> Bool {
        lhs.message == rhs.message
    }
}
