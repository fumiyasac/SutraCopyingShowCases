import Clients
import ComposableArchitecture
import Domain
import Fixtures
import Foundation
import Testing
@testable import PlaceFeature

@MainActor
@Suite("PlaceFeature")
struct PlaceFeatureTests {

    @Test func gardenLoadsThenGalleryOpensAndClosesOnLastIndex() async {
        let store = TestStore(
            initialState: PlaceFeature.State(placeID: "place-garden")
        ) {
            PlaceFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }

        await store.send(.view(.task)) {
            $0.status = .loading
        }
        let garden = FixtureContent.shared.placesByID[PlaceID("place-garden")]
        await store.receive(\.placeResponse) {
            $0.place = garden
            $0.status = .loaded
        }

        // Tap the second photo (index 1), expect the gallery overlay to open.
        await store.send(.view(.photoTapped(index: 1))) {
            $0.gallery = .init(photos: garden!.photos, currentIndex: 1)
        }

        // Move to the third photo inside the gallery.
        await store.send(.gallery(.view(.indexChanged(2)))) {
            $0.gallery?.currentIndex = 2
        }

        // Close — delegate drops the gallery state.
        await store.send(.gallery(.view(.closeButtonTapped)))
        await store.receive(\.gallery.delegate.dismissed) {
            $0.gallery = nil
        }
    }

    @Test func notFoundWhenPlaceIsAbsent() async {
        let store = TestStore(
            initialState: PlaceFeature.State(placeID: "place-missing")
        ) {
            PlaceFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }
        await store.send(.view(.task)) {
            $0.status = .loading
        }
        await store.receive(\.placeResponse) {
            $0.status = .notFound
        }
    }
}
