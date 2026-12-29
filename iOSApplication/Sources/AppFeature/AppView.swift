#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import ExploreFeature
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

            StoriesTabPlaceholder()
                .tabItem { Label("Stories", systemImage: "book") }
                .tag(AppFeature.Tab.stories)

            ItinerariesTabPlaceholder()
                .tabItem { Label("Itineraries", systemImage: "point.topleft.down.curvedto.point.bottomright.up") }
                .tag(AppFeature.Tab.itineraries)
        }
        .tint(KWColor.vermilion)
    }
}

private struct StoriesTabPlaceholder: View {
    var body: some View {
        placeholder(title: "Stories", message: "Stories arrive in P2.")
    }
}

private struct ItinerariesTabPlaceholder: View {
    var body: some View {
        placeholder(title: "Itineraries", message: "Itineraries arrive in P3.")
    }
}

@ViewBuilder
private func placeholder(title: String, message: String) -> some View {
    NavigationStack {
        VStack(spacing: KWSpacing.m) {
            Text(message)
                .font(.body)
                .foregroundStyle(KWColor.ink)
                .multilineTextAlignment(.center)
        }
        .padding(KWSpacing.pageMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KWColor.paper.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
