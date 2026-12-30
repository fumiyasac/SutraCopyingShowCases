#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

@ViewAction(for: StoriesFeature.self)
public struct StoriesView: View {
    @Bindable public var store: StoreOf<StoriesFeature>

    public init(store: StoreOf<StoriesFeature>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            Group {
                if case .failed = store.status {
                    VStack(alignment: .leading, spacing: KWSpacing.m) {
                        header
                        selectedScope
                        content
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    }
                    .padding(.horizontal, KWSpacing.pageMargin)
                    .padding(.top, KWSpacing.m)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: KWSpacing.m) {
                            header
                            selectedScope
                            content
                        }
                        .padding(.horizontal, KWSpacing.pageMargin)
                        .padding(.top, KWSpacing.m)
                    }
                }
            }
            .background(KWColor.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        } destination: { store in
            switch store.case {
            case .story(let s):
                StoryView(store: s)
            }
        }
        .task { send(.task) }
    }

    @ViewBuilder
    private var header: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(KWColor.inkSecondary)
            TextField(
                "Search stories",
                text: $store.rawQuery.sending(\.view.queryChanged)
            )
            .textFieldStyle(.plain)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .onSubmit { send(.searchSubmitted) }
            .accessibilityIdentifier("stories.search")
            if !store.rawQuery.isEmpty {
                Button {
                    send(.clearSearchTapped)
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(KWColor.inkSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(KWSpacing.s)
        .background(KWColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    @ViewBuilder
    private var selectedScope: some View {
        let selection = Binding<StoriesFeature.Scope>(
            get: { store.selectedScope },
            set: { send(.scopeChanged($0)) }
        )
        Picker("", selection: selection) {
            Text("All").tag(StoriesFeature.Scope.all)
            Text("Saved").tag(StoriesFeature.Scope.saved)
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    private var content: some View {
        switch store.status {
        case .idle, .loading:
            VStack(spacing: KWSpacing.m) {
                ForEach(0..<3, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 12)
                        .fill(KWColor.surface)
                        .frame(height: 160)
                }
            }

        case .failed:
            VStack(spacing: KWSpacing.m) {
                Text("We couldn’t load this page.")
                    .foregroundStyle(KWColor.ink)
                Button("Try again") { send(.tryAgainTapped) }
                    .buttonStyle(.borderedProminent)
                    .tint(KWColor.vermilion)
            }
            .frame(maxWidth: .infinity, alignment: .center)

        case .loaded, .loadingMore, .refreshing, .appendFailed:
            if store.items.isEmpty {
                emptyState
            } else {
                list
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: KWSpacing.m) {
            if store.hasNoMatchingStories {
                Text("No matching stories").foregroundStyle(KWColor.ink)
                Button("Clear search") { send(.clearSearchTapped) }
            } else if store.isEmptySaved {
                Text("No saved stories yet").foregroundStyle(KWColor.ink)
                Button("Browse stories") { send(.scopeChanged(.all)) }
            } else {
                Text("Nothing to show here yet.")
                    .foregroundStyle(KWColor.inkSecondary)
            }
        }
        .padding(.vertical, KWSpacing.l)
    }

    @ViewBuilder
    private var list: some View {
        VStack(alignment: .leading, spacing: KWSpacing.m) {
            ForEach(store.items, id: \.id) { story in
                Button {
                    send(.rowTapped(story.id))
                } label: {
                    StoryCard(
                        story: story,
                        isSaved: store.savedIDs.contains(story.id)
                    )
                }
                .buttonStyle(.plain)
            }

            if store.status == .appendFailed {
                VStack(spacing: KWSpacing.s) {
                    Text("We couldn’t load more stories.")
                        .foregroundStyle(KWColor.inkSecondary)
                    Button("Try again") { send(.appendRequested) }
                }
            } else if store.nextCursor != nil {
                Button("Load more") { send(.appendRequested) }
                    .buttonStyle(.bordered)
            }
        }
    }
}

private struct StoryCard: View {
    let story: Story
    let isSaved: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: KWSpacing.s) {
            KWCoverImage(photo: story.cover, aspect: KWAspect.story)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(story.title)
                .font(.headline)
                .foregroundStyle(KWColor.ink)
            Text(story.summary)
                .font(.subheadline)
                .foregroundStyle(KWColor.ink)
                .lineLimit(3)
            HStack {
                Text("\(story.minutes) min read")
                    .font(.caption)
                    .foregroundStyle(KWColor.inkSecondary)
                Spacer()
                Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                    .foregroundStyle(isSaved ? KWColor.vermilion : KWColor.inkSecondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(KWSpacing.m)
        .background(KWColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
#endif
