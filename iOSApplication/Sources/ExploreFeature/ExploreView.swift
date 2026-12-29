#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import PlaceFeature
import SwiftUI

@ViewAction(for: ExploreFeature.self)
public struct ExploreView: View {
    @Bindable public var store: StoreOf<ExploreFeature>

    public init(store: StoreOf<ExploreFeature>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            ScrollView {
                VStack(alignment: .leading, spacing: KWSpacing.l) {
                    wordmark
                    hero
                    sightsBanner
                    Spacer(minLength: KWSpacing.xl)
                }
                .padding(.horizontal, KWSpacing.pageMargin)
                .padding(.top, KWSpacing.m)
            }
            .background(KWColor.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        } destination: { store in
            switch store.case {
            case .place(let placeStore):
                PlaceView(store: placeStore)
            case .category(let catStore):
                CategoryListView(store: catStore)
            }
        }
        .task { send(.task) }
    }

    @ViewBuilder
    private var wordmark: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Kanazawa Walk")
                .font(.system(.largeTitle, design: .serif).weight(.semibold))
                .foregroundStyle(KWColor.vermilion)
            Text("A quiet morning by the water")
                .font(.footnote)
                .foregroundStyle(KWColor.inkSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var hero: some View {
        if let hero = store.home?.hero {
            Button {
                send(.heroTapped)
            } label: {
                VStack(alignment: .leading, spacing: KWSpacing.s) {
                    KWCoverImage(photo: hero.cover, aspect: KWAspect.hero)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    Text(hero.title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(KWColor.ink)
                    Text(hero.area)
                        .font(.footnote)
                        .foregroundStyle(KWColor.inkSecondary)
                }
            }
            .buttonStyle(.plain)
        } else if store.status == .loading {
            RoundedRectangle(cornerRadius: 12)
                .fill(KWColor.surface)
                .aspectRatio(KWAspect.hero, contentMode: .fit)
        } else if store.status == .failed {
            Text("We couldn’t load this page.")
                .font(.body)
                .foregroundStyle(KWColor.ink)
        }
    }

    @ViewBuilder
    private var sightsBanner: some View {
        Button {
            send(.sightsSeeAllTapped)
        } label: {
            HStack {
                Text("Sights & Streets")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(KWColor.ink)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(KWColor.inkSecondary)
            }
            .padding(KWSpacing.m)
            .frame(maxWidth: .infinity)
            .background(KWColor.tile(for: .sights))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Category list view

@ViewAction(for: CategoryListFeature.self)
public struct CategoryListView: View {
    @Bindable public var store: StoreOf<CategoryListFeature>

    public init(store: StoreOf<CategoryListFeature>) {
        self.store = store
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KWSpacing.l) {
                Text(store.category.displayName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(KWColor.ink)

                if store.places.isEmpty {
                    Text("Nothing to show here yet.")
                        .font(.body)
                        .foregroundStyle(KWColor.inkSecondary)
                } else {
                    ForEach(store.places, id: \.id) { place in
                        Button {
                            send(.placeRowTapped(place.id))
                        } label: {
                            PlaceRow(place: place)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, KWSpacing.pageMargin)
            .padding(.vertical, KWSpacing.m)
        }
        .background(KWColor.paper.ignoresSafeArea())
        .navigationTitle(store.category.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct PlaceRow: View {
    let place: Place

    var body: some View {
        VStack(alignment: .leading, spacing: KWSpacing.s) {
            KWCoverImage(photo: place.cover, aspect: KWAspect.place)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(place.title)
                .font(.headline)
                .foregroundStyle(KWColor.ink)
            Text(place.area)
                .font(.footnote)
                .foregroundStyle(KWColor.inkSecondary)
            Text(place.summary)
                .font(.subheadline)
                .foregroundStyle(KWColor.ink)
                .lineLimit(2)
        }
    }
}
#endif
