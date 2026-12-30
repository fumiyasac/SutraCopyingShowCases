import Clients
import ComposableArchitecture
import Domain
import Fixtures
import Foundation
import Testing
@testable import AppFeature

@MainActor
@Suite("Cross-tab delegates (spec §04 rule 2)")
struct CrossTabDelegateTests {

    @Test func storiesBannerClearsStoriesPathAndSelectsTab() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.contentClient = .fixture
            $0.favoritesClient.load = { .ready([]) }
            $0.favoritesClient.save = { _ in }
            $0.favoritesClient.reset = { }
        }
        store.exhaustivity = .off

        await store.send(.explore(.delegate(.openStoriesTab)))
        #expect(store.state.selectedTab == .stories)
        #expect(store.state.stories.path.isEmpty)
    }

    @Test func itinerariesBannerClearsItinerariesPathAndSelectsTab() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.contentClient = .fixture
            $0.favoritesClient.load = { .ready([]) }
            $0.favoritesClient.save = { _ in }
            $0.favoritesClient.reset = { }
        }
        store.exhaustivity = .off

        await store.send(.explore(.delegate(.openItinerariesTab)))
        #expect(store.state.selectedTab == .itineraries)
        #expect(store.state.itineraries.path.isEmpty)
    }
}
