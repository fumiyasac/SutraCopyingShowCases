#if canImport(UIKit) && DEBUG
import Clients
import ComposableArchitecture
import DesignSystem
import Domain
import Foundation
import SwiftUI

// MARK: - Fake stories client scenarios

enum StoriesPreviewScenario {
    case loaded
    case loadedWithSaved(rain: Bool)
    case loading
    case failed
    case noMatching
    case appendFailed
    case emptySaved
    case savedCouldNotLoad
}

@MainActor
func previewStore(_ scenario: StoriesPreviewScenario) -> StoreOf<StoriesFeature> {
    var state = StoriesFeature.State()
    var client = ContentClient()

    switch scenario {
    case .loaded, .loadedWithSaved:
        client.stories = { @Sendable _ in
            let items = PreviewSamples.sampleStories
            return StoryPage(items: items, nextCursor: nil)
        }
        if case .loadedWithSaved(true) = scenario {
            state.savedIDs = [StoryID("story-rain")]
        }
    case .loading:
        client.stories = { @Sendable _ in
            try await Task.sleep(nanoseconds: 1_000_000_000_000)
            return StoryPage(items: [], nextCursor: nil)
        }
    case .failed:
        client.stories = { @Sendable _ in
            throw EquatableError(StoriesPreviewError.failed)
        }
    case .noMatching:
        state.rawQuery = "zzzzzz"
        state.normalizedTerm = "zzzzzz"
        client.stories = { @Sendable _ in
            StoryPage(items: [], nextCursor: nil)
        }
    case .appendFailed:
        client.stories = { @Sendable req in
            if req.after == nil {
                return StoryPage(items: PreviewSamples.sampleStories, nextCursor: "cursor-1")
            }
            throw EquatableError(StoriesPreviewError.failed)
        }
    case .emptySaved:
        state.selectedScope = .saved
        state.savedIDs = []
        client.stories = { @Sendable _ in
            StoryPage(items: [], nextCursor: nil)
        }
    case .savedCouldNotLoad:
        state.selectedScope = .saved
        state.savedIDs = [StoryID("story-rain")]
        client.stories = { @Sendable _ in
            StoryPage(items: [], nextCursor: nil)
        }
    }

    return Store(initialState: state) {
        StoriesFeature()
    } withDependencies: {
        $0.contentClient = client
        $0.continuousClock = ImmediateClock()
    }
}

private enum Self2 {}  // nothing; keep the file self-contained

private extension StoriesPreviewScenario {
    // no-op anchor to make the switch above exhaustive-pleasant
}

enum StoriesPreviewError: Error { case failed }

// Sample Story values for the Previews. We cannot reach into Fixtures
// here (that would pull more deps into DEBUG previews), so build small
// synthetic Stories with real asset keys.

private let rain = Story(
    id: StoryID("story-rain"),
    title: "After the Rain",
    summary: "Walking Higashi Chaya just after the rain.",
    publishedAt: Date(timeIntervalSince1970: 1_800_000_000),
    minutes: 2,
    tags: ["rain", "chaya"],
    cover: Photo(id: "p-rain", assetKey: "story-rain", alt: "rain"),
    body: [],
    placeIDs: []
)
private let hands = Story(
    id: StoryID("story-hands"),
    title: "The Edge of a Plate",
    summary: "A painter adds a thin blue circle along the outer edge of a plate.",
    publishedAt: Date(timeIntervalSince1970: 1_700_000_000),
    minutes: 1,
    tags: ["pottery"],
    cover: Photo(id: "p-hands", assetKey: "story-hands", alt: "hands"),
    body: [],
    placeIDs: []
)

enum PreviewSamples {
    static let sampleStories: [Story] = [rain, hands]
}

// MARK: - Previews

#Preview("Loaded") {
    StoriesView(store: previewStore(.loaded))
}

#Preview("Loaded, rain saved") {
    StoriesView(store: previewStore(.loadedWithSaved(rain: true)))
}

#Preview("Loading") {
    StoriesView(store: previewStore(.loading))
}

#Preview("Load failed") {
    StoriesView(store: previewStore(.failed))
}

#Preview("No matching") {
    StoriesView(store: previewStore(.noMatching))
}

#Preview("Append failed") {
    StoriesView(store: previewStore(.appendFailed))
}

#Preview("Saved empty") {
    StoriesView(store: previewStore(.emptySaved))
}
#endif
