import Clients
import ComposableArchitecture
import Domain
import ExploreFeature
import Foundation
import ItinerariesFeature
import StoriesFeature

@Reducer
public struct AppFeature {

    public enum Tab: String, Equatable, Hashable, CaseIterable {
        case explore, stories, itineraries
    }

    // Spec §05: loading / ready / failed / corrupted.
    public enum FavoritesPhase: Equatable {
        case loading
        case ready(Set<StoryID>)
        case failed
        case corrupted

        public var ids: Set<StoryID> {
            if case .ready(let ids) = self { ids } else { [] }
        }
        public var editable: Bool {
            if case .ready = self { return true } else { return false }
        }
    }

    @ObservableState
    public struct State: Equatable {
        public var selectedTab: Tab = .explore
        public var explore = ExploreFeature.State()
        public var stories = StoriesFeature.State()
        public var itineraries = ItinerariesFeature.State()
        public var favorites: FavoritesPhase = .loading
        // True while a save is in flight; blocks additional writes
        // (spec §05: only one save at a time).
        public var isSavingFavorite: Bool = false

        public init() {}
    }

    @CasePathable
    public enum Action {
        case task
        case tabSelected(Tab)
        case explore(ExploreFeature.Action)
        case stories(StoriesFeature.Action)
        case itineraries(ItinerariesFeature.Action)
        case favoritesLoaded(Result<FavoritesLoad, EquatableError>)
        case favoriteToggleCompleted(Result<Set<StoryID>, EquatableError>)
        case favoritesResetTapped
        case favoritesResetCompleted(Result<Void, EquatableError>)
    }

    @Dependency(\.favoritesClient) var favoritesClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(\.explore, action: \.explore) { ExploreFeature() }
        Scope(\.stories, action: \.stories) { StoriesFeature() }
        Scope(\.itineraries, action: \.itineraries) { ItinerariesFeature() }
        Reduce { state, action in
            switch action {
            case .task:
                return .run { send in
                    do {
                        let value = try await favoritesClient.load()
                        await send(.favoritesLoaded(.success(value)))
                    } catch {
                        await send(.favoritesLoaded(.failure(EquatableError(error))))
                    }
                }

            case .tabSelected(let tab):
                state.selectedTab = tab
                return .none

            case .favoritesLoaded(.success(.ready(let ids))):
                state.favorites = .ready(ids)
                return .send(.stories(.savedIDsChanged(ids)))

            case .favoritesLoaded(.success(.corrupted)):
                state.favorites = .corrupted
                return .send(.stories(.savedIDsChanged([])))

            case .favoritesLoaded(.failure):
                state.favorites = .failed
                return .none

            case .stories(.delegate(.toggleFavorite(let id))):
                guard case .ready(var ids) = state.favorites,
                      !state.isSavingFavorite else { return .none }
                if ids.contains(id) { ids.remove(id) } else { ids.insert(id) }
                state.isSavingFavorite = true
                let nextIDs = ids
                return .run { send in
                    do {
                        try await favoritesClient.save(nextIDs)
                        await send(.favoriteToggleCompleted(.success(nextIDs)))
                    } catch {
                        await send(.favoriteToggleCompleted(.failure(EquatableError(error))))
                    }
                }

            case .favoriteToggleCompleted(.success(let ids)):
                state.isSavingFavorite = false
                state.favorites = .ready(ids)
                return .send(.stories(.savedIDsChanged(ids)))

            case .favoriteToggleCompleted(.failure):
                state.isSavingFavorite = false
                return .none

            case .favoritesResetTapped:
                return .run { send in
                    do {
                        try await favoritesClient.reset()
                        await send(.favoritesResetCompleted(.success(())))
                    } catch {
                        await send(.favoritesResetCompleted(.failure(EquatableError(error))))
                    }
                }

            case .favoritesResetCompleted(.success):
                state.favorites = .ready([])
                return .send(.stories(.savedIDsChanged([])))

            case .favoritesResetCompleted(.failure):
                return .none

            // Cross-tab navigation (spec §04 rule 2). Banners clear the
            // target tab's stack and select it.
            case .explore(.delegate(.openStoriesTab)):
                state.stories.path = .init()
                state.selectedTab = .stories
                return .none

            case .explore(.delegate(.openItinerariesTab)):
                state.itineraries.path = .init()
                state.selectedTab = .itineraries
                return .none

            case .explore, .stories, .itineraries:
                return .none
            }
        }
    }
}

public struct EquatableError: Equatable, Error, Sendable {
    public let message: String
    public init(_ error: Error) { self.message = String(describing: error) }
    public static func == (lhs: EquatableError, rhs: EquatableError) -> Bool {
        lhs.message == rhs.message
    }
}
