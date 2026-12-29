import ComposableArchitecture
import ExploreFeature
import Foundation

@Reducer
public struct AppFeature {

    public enum Tab: String, Equatable, Hashable, CaseIterable {
        case explore, stories, itineraries
    }

    @ObservableState
    public struct State: Equatable {
        public var selectedTab: Tab = .explore
        public var explore = ExploreFeature.State()

        public init() {}
    }

    @CasePathable
    public enum Action {
        case tabSelected(Tab)
        case explore(ExploreFeature.Action)
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(state: \.explore, action: \.explore) {
            ExploreFeature()
        }
        Reduce { state, action in
            switch action {
            case .tabSelected(let tab):
                state.selectedTab = tab
                return .none
            case .explore:
                return .none
            }
        }
    }
}
