import Clients
import ComposableArchitecture
import Domain
import Foundation
import PlaceFeature

/// E01 + E02 scaffold. For P1 this carries the garden slice end-to-end:
/// hero -> E03 directly, and a single Sights category list -> E03. Picks,
/// stories banner and itineraries banner come in later phases.
@Reducer
public struct ExploreFeature: Sendable {

    @ObservableState
    public struct State: Equatable {
        public var status: LoadStatus = .idle
        public var home: HomeSnapshot?
        public var sightsCategory: CategoryListState?
        public var path = StackState<Path.State>()

        public init() {}
    }

    public enum LoadStatus: Equatable { case idle, loading, loaded, failed }

    /// A small denormalised snapshot used by E01. Keeps the Reducer's State
    /// Equatable and Sendable without pulling Place into every field.
    public struct HomeSnapshot: Equatable, Sendable {
        public let hero: Place
        public init(hero: Place) { self.hero = hero }
    }

    public struct CategoryListState: Equatable, Sendable {
        public let category: PlaceCategory
        public var places: [Place]
        public init(category: PlaceCategory, places: [Place] = []) {
            self.category = category
            self.places = places
        }
    }

    @Reducer
    public enum Path {
        case place(PlaceFeature)
        case category(CategoryListFeature)
    }

    @CasePathable
    public enum Action: ViewAction {
        case view(View)
        case homeResponse(Result<Place, EquatableError>)
        case sightsResponse(Result<[Place], EquatableError>)
        case path(StackActionOf<Path>)

        @CasePathable
        public enum View {
            case task
            case heroTapped
            case sightsSeeAllTapped
            case placeInCategoryTapped(PlaceID)
        }
    }

    @Dependency(\.contentClient) var contentClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task):
                guard state.status == .idle else { return .none }
                state.status = .loading
                return .run { send in
                    do {
                        let home = try await contentClient.home()
                        await send(.homeResponse(.success(home.hero)))
                    } catch {
                        await send(.homeResponse(.failure(EquatableError(error))))
                    }
                }

            case .homeResponse(.success(let hero)):
                state.home = HomeSnapshot(hero: hero)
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

            case .view(.sightsSeeAllTapped):
                state.sightsCategory = CategoryListState(category: .sights)
                state.path.append(.category(CategoryListFeature.State(category: .sights)))
                return .run { send in
                    do {
                        let list = try await contentClient.places(.sights)
                        await send(.sightsResponse(.success(list)))
                    } catch {
                        await send(.sightsResponse(.failure(EquatableError(error))))
                    }
                }

            case .sightsResponse(.success(let places)):
                state.sightsCategory?.places = places
                for index in state.path.indices {
                    if case var .category(cat) = state.path[id: state.path.ids[index]] {
                        cat.places = places
                        state.path[id: state.path.ids[index]] = .category(cat)
                    }
                }
                return .none

            case .sightsResponse(.failure):
                return .none

            case .view(.placeInCategoryTapped(let id)):
                state.path.append(
                    .place(PlaceFeature.State(placeID: id, showsRelatedStories: true))
                )
                return .none

            case .path:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}

// MARK: - Category list

@Reducer
public struct CategoryListFeature: Sendable {

    @ObservableState
    public struct State: Equatable, Sendable {
        public let category: PlaceCategory
        public var places: [Place]
        public init(category: PlaceCategory, places: [Place] = []) {
            self.category = category
            self.places = places
        }
    }

    @CasePathable
    public enum Action: ViewAction, Equatable {
        case view(View)

        @CasePathable
        public enum View: Equatable {
            case placeRowTapped(PlaceID)
        }
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        EmptyReducer()
    }
}

extension ExploreFeature.Path.State: Equatable {}
extension ExploreFeature.Path.Action: Equatable {}
