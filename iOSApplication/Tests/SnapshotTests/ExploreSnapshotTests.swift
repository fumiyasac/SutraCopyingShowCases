#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import ExploreFeature
import Fixtures
import SnapshotTesting
import SwiftUI
import Testing

@MainActor
@Suite("T08 — ExploreView visual baselines", .serialized)
struct ExploreSnapshotTests {

    /// Build a store that is already in the .loaded state so the snapshot
    /// renders the final UI, not the skeleton. We bypass the `.task` round-
    /// trip because snapshot-testing renders the view synchronously.
    private func loadedStore() -> StoreOf<ExploreFeature> {
        var state = ExploreFeature.State()
        state.status = .loaded
        state.home = FixtureContent.shared.home
        return Store(initialState: state) { ExploreFeature() }
    }

    // MARK: - Light

    @Test func exploreLight() {
        let view = ExploreView(store: loadedStore())
            .environment(\.colorScheme, .light)

        assertSnapshot(
            of: view,
            as: .image(layout: .device(config: .iPhone13Pro)),
            named: "explore-light"
        )
    }

    // MARK: - Dark

    @Test func exploreDark() {
        let view = ExploreView(store: loadedStore())
            .environment(\.colorScheme, .dark)

        assertSnapshot(
            of: view,
            as: .image(layout: .device(config: .iPhone13Pro)),
            named: "explore-dark"
        )
    }

    // MARK: - Dynamic Type xxxLarge

    @Test func exploreXxxLarge() {
        let view = ExploreView(store: loadedStore())
            .environment(\.colorScheme, .light)
            .environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)

        assertSnapshot(
            of: view,
            as: .image(layout: .device(config: .iPhone13Pro)),
            named: "explore-xxxLarge"
        )
    }
}
#endif
