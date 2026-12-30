import Clients
import ComposableArchitecture
import Domain
import Fixtures
import Foundation
import PlaceFeature
import Testing
@testable import ExploreFeature

@MainActor
@Suite("T04 — 5 categories pass without mixing content")
struct ExploreFeatureT04Tests {

    @Test func eachCategoryLoadsOnlyItsOwnPlaces() async {
        let store = TestStore(initialState: ExploreFeature.State()) {
            ExploreFeature()
        } withDependencies: {
            $0.contentClient = .fixture(now: FixtureContent.shared.now)
        }
        store.exhaustivity = .off

        // Boot: load home first so the tree is fully populated.
        await store.send(.view(.task))
        await store.skipReceivedActions()

        let expected: [PlaceCategory: [PlaceID]] = [
            .food:     ["place-bowl", "place-sweet"],
            .shopping: ["place-gold", "place-pottery"],
            .sights:   ["place-garden", "place-street"],
            .stays:    ["place-townhouse", "place-modern"],
            .events:   ["place-lights", "place-fair"],
        ]

        for cat in [PlaceCategory.food, .shopping, .sights, .stays, .events] {
            // Push the category and load it.
            await store.send(.view(.categoryTapped(cat)))
            let elementID = store.state.path.ids.last!
            await store.send(.path(.element(id: elementID, action: .category(.view(.task)))))
            await store.skipReceivedActions()

            guard case let .category(cs) = store.state.path[id: elementID] else {
                Issue.record("expected category element")
                return
            }
            let got = Set(cs.places.map(\.id))
            let want = Set(expected[cat] ?? [])
            #expect(got == want, "category \(cat) got \(got) want \(want)")

            // Pop back for the next iteration.
            await store.send(.path(.popFrom(id: elementID)))
        }
        #expect(store.state.path.isEmpty)
    }

    @Test func storiesBannerTapEmitsOpenStoriesTabDelegate() async {
        let store = TestStore(initialState: ExploreFeature.State()) {
            ExploreFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }
        store.exhaustivity = .off
        await store.send(.view(.storiesBannerTapped))
        await store.receive(\.delegate)
    }

    @Test func itinerariesBannerTapEmitsOpenItinerariesTabDelegate() async {
        let store = TestStore(initialState: ExploreFeature.State()) {
            ExploreFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }
        store.exhaustivity = .off
        await store.send(.view(.itinerariesBannerTapped))
        await store.receive(\.delegate)
    }
}
