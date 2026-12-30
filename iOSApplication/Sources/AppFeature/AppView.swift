#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import ExploreFeature
import ItinerariesFeature
import StoriesFeature
import SwiftUI

public struct AppView: View {
    @Bindable public var store: StoreOf<AppFeature>

    public init(store: StoreOf<AppFeature>) {
        self.store = store
    }

    public var body: some View {
        TabView(selection: $store.selectedTab.sending(\.tabSelected)) {
            ExploreView(
                store: store.scope(state: \.explore, action: \.explore)
            )
            .tabItem { Label("Explore", systemImage: "map") }
            .tag(AppFeature.Tab.explore)

            StoriesView(
                store: store.scope(state: \.stories, action: \.stories)
            )
            .tabItem { Label("Stories", systemImage: "book") }
            .tag(AppFeature.Tab.stories)

            ItinerariesView(
                store: store.scope(state: \.itineraries, action: \.itineraries)
            )
            .tabItem { Label("Itineraries", systemImage: "point.topleft.down.curvedto.point.bottomright.up") }
            .tag(AppFeature.Tab.itineraries)
        }
        .tint(KWColor.vermilion)
        .task { store.send(.task) }
    }
}

#endif
