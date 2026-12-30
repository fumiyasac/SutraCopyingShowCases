#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import Fixtures
import ItinerariesFeature
import SnapshotTesting
import SwiftUI
import Testing

@MainActor
@Suite("T08 — ItinerariesView visual baselines", .serialized)
struct ItinerariesSnapshotTests {

    private func loadedStore() -> StoreOf<ItinerariesFeature> {
        let items = FixtureContent.shared.itineraries.sorted { lhs, rhs in
            if lhs.totalMinutes != rhs.totalMinutes {
                return lhs.totalMinutes < rhs.totalMinutes
            }
            return lhs.id.rawValue < rhs.id.rawValue
        }
        let state = ItinerariesFeature.State(status: .loaded, items: items)
        return Store(initialState: state) { ItinerariesFeature() }
    }

    @Test func itinerariesLight() {
        let view = ItinerariesView(store: loadedStore())
            .environment(\.colorScheme, .light)
        assertSnapshot(of: view, as: .image(layout: .device(config: .iPhone13Pro)), named: "itineraries-light")
    }

    @Test func itinerariesDark() {
        let view = ItinerariesView(store: loadedStore())
            .environment(\.colorScheme, .dark)
        assertSnapshot(of: view, as: .image(layout: .device(config: .iPhone13Pro)), named: "itineraries-dark")
    }
}
#endif
