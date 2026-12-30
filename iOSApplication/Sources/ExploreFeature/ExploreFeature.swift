import Clients
import ComposableArchitecture
import Domain
import Foundation
import PlaceFeature

/// E01 + E02. Explore's own stack covers hero → E03, category tile → E02 →
/// E03. Stories / Itineraries banners are delegates to the app so the host
/// can switch tabs after clearing the target's stack (spec §04 rule 2).
@Reducer
public struct ExploreFeature: Sendable {

    @ObservableState
    public struct State: Equatable {
        public var status: LoadStatus = .idle
        public var home: Home?
        public var path = StackState<Path.State>()

        public init() {}
    }

    public enum LoadStatus: Equatable, Sendable { case idle, loading, loaded, failed }

    @Reducer
    public enum Path {
        case place(PlaceFeature)
        case category(CategoryListFeature)
    }

    @CasePathable
    public enum Action: ViewAction {
        case view(View)
        case homeResponse(Result<Home, EquatableError>)
        case path(StackActionOf<Path>)
        case delegate(Delegate)

        @CasePathable
        public enum View {
            case task
            case tryAgainTapped
            case heroTapped
            case pickTapped(PlaceID)
            case categoryTapped(PlaceCategory)
            case storiesBannerTapped
            case itinerariesBannerTapped
        }

        @CasePathable
        public enum Delegate: Equatable {
            case openStoriesTab
            case openItinerariesTab
        }
    }

    @Dependency(\.contentClient) var contentClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task):
                guard state.status == .idle else { return .none }
                return loadHome(&state)

            case .view(.tryAgainTapped):
                return loadHome(&state)

            case .homeResponse(.success(let home)):
                state.home = home
                state.status = .loaded
                return .none

            case .homeResponse(.failure):
                state.status = .failed
                return .none

            case .view(.heroTapped):
                guard let hero = state.home?.hero else { return .none }
                state.path.append(
                    .place(PlaceFeature.State(placeID: hero.id, showsRelatedStories: true))
                )
                return .none

            case .view(.pickTapped(let id)):
                state.path.append(
                    .place(PlaceFeature.State(placeID: id, showsRelatedStories: true))
                )
                return .none

            case .view(.categoryTapped(let cat)):
                state.path.append(.category(CategoryListFeature.State(category: cat)))
                return .none

            case .view(.storiesBannerTapped):
                return .send(.delegate(.openStoriesTab))

            case .view(.itinerariesBannerTapped):
                return .send(.delegate(.openItinerariesTab))

            case .path(.element(id: _, action: .category(.delegate(.placeTapped(let id))))):
                state.path.append(
                    .place(PlaceFeature.State(placeID: id, showsRelatedStories: true))
                )
                return .none

            case .path:
                return .none

            case .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }

    private func loadHome(_ state: inout State) -> Effect<Action> {
        state.status = .loading
        return .run { send in
            do {
                let home = try await contentClient.home()
                await send(.homeResponse(.success(home)))
            } catch {
                await send(.homeResponse(.failure(EquatableError(error))))
            }
        }
    }
}

// MARK: - E02

@Reducer
public struct CategoryListFeature: Sendable {

    public enum Status: Equatable, Sendable { case idle, loading, loaded, failed }

    @ObservableState
    public struct State: Equatable, Sendable {
        public let category: PlaceCategory
        public var status: Status
        public var places: [Place]

        public init(category: PlaceCategory, status: Status = .idle, places: [Place] = []) {
            self.category = category
            self.status = status
            self.places = places
        }
    }

    @CasePathable
    public enum Action: ViewAction, Equatable {
        case view(View)
        case response(Result<[Place], EquatableError>)
        case delegate(Delegate)

        @CasePathable
        public enum View: Equatable {
            case task
            case tryAgainTapped
            case placeRowTapped(PlaceID)
        }

        @CasePathable
        public enum Delegate: Equatable {
            case placeTapped(PlaceID)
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

            case .view(.placeRowTapped(let id)):
                return .send(.delegate(.placeTapped(id)))

            case .response(.success(let list)):
                state.places = list
                state.status = .loaded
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
        let cat = state.category
        return .run { send in
            do {
                let places = try await contentClient.places(cat)
                await send(.response(.success(places)))
            } catch {
                await send(.response(.failure(EquatableError(error))))
            }
        }
    }
}

extension ExploreFeature.Path.State: Equatable {}

public struct EquatableError: Equatable, Error, Sendable {
    public let message: String
    public init(_ error: Error) { self.message = String(describing: error) }
    public static func == (lhs: EquatableError, rhs: EquatableError) -> Bool {
        lhs.message == rhs.message
    }
}
