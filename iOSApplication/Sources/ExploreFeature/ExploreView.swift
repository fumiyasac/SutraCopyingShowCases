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
            Group {
                if case .failed = store.status {
                    VStack(alignment: .leading, spacing: KWSpacing.l) {
                        wordmark
                        failure
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    }
                    .padding(.horizontal, KWSpacing.pageMargin)
                    .padding(.top, KWSpacing.m)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    scrollBody
                }
            }
            .background(KWColor.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        } destination: { store in
            switch store.case {
            case .place(let placeStore):      PlaceView(store: placeStore)
            case .category(let catStore):     CategoryListView(store: catStore)
            }
        }
        .task { send(.task) }
    }

    @ViewBuilder
    private var scrollBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KWSpacing.l) {
                wordmark
                switch store.status {
                case .idle, .loading:
                    skeleton
                case .failed:
                    EmptyView()
                case .loaded:
                        if let home = store.home {
                            hero(place: home.hero)
                            categoryTiles
                            if !home.picks.isEmpty {
                                picks(home.picks)
                            }
                            banner(
                                title: "Stories",
                                subtitle: "Reading from Kanazawa",
                                assetKey: "banner-stories"
                            ) {
                                send(.storiesBannerTapped)
                            }
                            banner(
                                title: "Itineraries",
                                subtitle: "Half- and full-day walks",
                                assetKey: "banner-plans"
                            ) {
                                send(.itinerariesBannerTapped)
                            }
                        }
                    }
                }
                .padding(.horizontal, KWSpacing.pageMargin)
                .padding(.top, KWSpacing.m)
                .padding(.bottom, KWSpacing.xl)
            }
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
    private var skeleton: some View {
        VStack(spacing: KWSpacing.m) {
            RoundedRectangle(cornerRadius: 12).fill(KWColor.surface)
                .aspectRatio(KWAspect.hero, contentMode: .fit)
            ForEach(0..<2, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 12).fill(KWColor.surface).frame(height: 80)
            }
        }
    }

    @ViewBuilder
    private var failure: some View {
        VStack(spacing: KWSpacing.m) {
            Text("We couldn’t load this page.").foregroundStyle(KWColor.ink)
            Button("Try again") { send(.tryAgainTapped) }
                .buttonStyle(.borderedProminent)
                .tint(KWColor.vermilion)
        }
    }

    @ViewBuilder
    private func hero(place: Place) -> some View {
        Button { send(.heroTapped) } label: {
            VStack(alignment: .leading, spacing: KWSpacing.s) {
                KWCoverImage(photo: place.cover, aspect: KWAspect.hero)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Text(place.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(KWColor.ink)
                Text(place.area)
                    .font(.footnote)
                    .foregroundStyle(KWColor.inkSecondary)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var categoryTiles: some View {
        let cats: [PlaceCategory] = [.food, .shopping, .sights, .stays, .events]
        VStack(spacing: KWSpacing.s) {
            Text("Browse")
                .font(.headline)
                .foregroundStyle(KWColor.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            // 2 columns for 4 then the 5th full-width.
            let twoByTwo = Array(cats.prefix(4))
            let fifth = cats.last!
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: KWSpacing.s) {
                ForEach(twoByTwo, id: \.self) { cat in
                    tile(cat)
                }
            }
            tile(fifth, fullWidth: true)
        }
    }

    @ViewBuilder
    private func tile(_ cat: PlaceCategory, fullWidth: Bool = false) -> some View {
        Button { send(.categoryTapped(cat)) } label: {
            HStack {
                Text(cat.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(KWColor.ink)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(KWColor.inkSecondary)
            }
            .padding(KWSpacing.m)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: KWSpacing.tapTarget)
            .background(KWColor.tile(for: cat))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("explore.tile.\(cat.rawValue)")
    }

    @ViewBuilder
    private func picks(_ picks: [Place]) -> some View {
        VStack(alignment: .leading, spacing: KWSpacing.s) {
            Text("Editor’s Picks").font(.headline).foregroundStyle(KWColor.ink)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KWSpacing.m) {
                    ForEach(picks, id: \.id) { place in
                        Button { send(.pickTapped(place.id)) } label: {
                            VStack(alignment: .leading, spacing: KWSpacing.s) {
                                KWCoverImage(photo: place.cover, aspect: KWAspect.place)
                                    .frame(width: 240, height: 240 / KWAspect.place)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                Text(place.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(KWColor.ink)
                                Text(place.area)
                                    .font(.caption)
                                    .foregroundStyle(KWColor.inkSecondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, KWSpacing.pageMargin)
            }
            .padding(.horizontal, -KWSpacing.pageMargin)
        }
    }

    @ViewBuilder
    private func banner(title: String, subtitle: String, assetKey: String, action: @escaping () -> Void) -> some View {
        Button { action() } label: {
            ZStack(alignment: .bottomLeading) {
                KWImage.named(assetKey)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .aspectRatio(KWAspect.banner, contentMode: .fill)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.weight(.semibold))
                    Text(subtitle).font(.footnote)
                }
                .foregroundStyle(.white)
                .padding(KWSpacing.m)
                .shadow(radius: 3)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - CategoryListView

@ViewAction(for: CategoryListFeature.self)
public struct CategoryListView: View {
    @Bindable public var store: StoreOf<CategoryListFeature>

    public init(store: StoreOf<CategoryListFeature>) { self.store = store }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KWSpacing.l) {
                Text(store.category.displayName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(KWColor.ink)

                switch store.status {
                case .idle, .loading:
                    ProgressView().tint(KWColor.inkSecondary)
                case .failed:
                    VStack(spacing: KWSpacing.m) {
                        Text("We couldn’t load this page.").foregroundStyle(KWColor.ink)
                        Button("Try again") { send(.tryAgainTapped) }
                            .buttonStyle(.borderedProminent)
                            .tint(KWColor.vermilion)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, KWSpacing.xl)
                case .loaded:
                    if store.places.isEmpty {
                        Text("Nothing to show here yet.").foregroundStyle(KWColor.inkSecondary)
                    } else {
                        ForEach(store.places, id: \.id) { place in
                            Button { send(.placeRowTapped(place.id)) } label: {
                                PlaceRow(place: place)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, KWSpacing.pageMargin)
            .padding(.vertical, KWSpacing.m)
        }
        .background(KWColor.paper.ignoresSafeArea())
        .navigationTitle(store.category.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .task { send(.task) }
    }
}

private struct PlaceRow: View {
    let place: Place
    var body: some View {
        VStack(alignment: .leading, spacing: KWSpacing.s) {
            KWCoverImage(photo: place.cover, aspect: KWAspect.place)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(place.title).font(.headline).foregroundStyle(KWColor.ink)
            Text(place.area).font(.footnote).foregroundStyle(KWColor.inkSecondary)
            Text(place.summary).font(.subheadline).foregroundStyle(KWColor.ink).lineLimit(2)
        }
    }
}
#endif
