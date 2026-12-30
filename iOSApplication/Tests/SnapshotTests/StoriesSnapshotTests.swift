#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import Fixtures
import SnapshotTesting
import StoriesFeature
import SwiftUI
import Testing

@MainActor
@Suite("T08 — StoriesView visual baselines", .serialized)
struct StoriesSnapshotTests {

    private func loadedStore() -> StoreOf<StoriesFeature> {
        var state = StoriesFeature.State()
        state.status = .loaded
        state.items = FixtureContent.shared.stories.sorted { lhs, rhs in
            if lhs.publishedAt != rhs.publishedAt {
                return lhs.publishedAt > rhs.publishedAt
            }
            return lhs.id.rawValue < rhs.id.rawValue
        }
        return Store(initialState: state) { StoriesFeature() }
    }

    @Test func storiesLight() {
        let view = StoriesView(store: loadedStore())
            .environment(\.colorScheme, .light)
        assertSnapshot(of: view, as: .image(layout: .device(config: .iPhone13Pro)), named: "stories-light")
    }

    @Test func storiesDark() {
        let view = StoriesView(store: loadedStore())
            .environment(\.colorScheme, .dark)
        assertSnapshot(of: view, as: .image(layout: .device(config: .iPhone13Pro)), named: "stories-dark")
    }
}
#endif
