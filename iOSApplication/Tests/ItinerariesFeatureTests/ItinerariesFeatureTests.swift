import Clients
import ComposableArchitecture
import Domain
import Fixtures
import Foundation
import PlaceFeature
import Testing
@testable import ItinerariesFeature

@MainActor
@Suite("T05 — plan B stop 2 -> place detail -> back preserves the row")
struct ItinerariesFeatureT05Tests {

    @Test func listIsSortedByTotalMinutesAscending() async {
        let store = TestStore(initialState: ItinerariesFeature.State()) {
            ItinerariesFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }
        await store.send(.view(.task)) { $0.status = .loading }
        let sorted = FixtureContent.shared.itineraries.sorted {
            if $0.totalMinutes != $1.totalMinutes { return $0.totalMinutes < $1.totalMinutes }
            return $0.id.rawValue < $1.id.rawValue
        }
        await store.receive(\.response) {
            $0.items = sorted
            $0.status = .loaded
        }
        #expect(store.state.items.map(\.id) == [ItineraryID("plan-a"), ItineraryID("plan-b")])
        #expect(store.state.items[1].totalMinutes == 180)
        #expect(store.state.items[1].stopCount == 3)
    }

    @Test func planBStopTwoPushesPlaceAndBackKeepsDetailRow() async {
        let planB = FixtureContent.shared.itinerariesByID[ItineraryID("plan-b")]!
        let store = TestStore(
            initialState: ItinerariesFeature.State(status: .loaded, items: [planB])
        ) {
            ItinerariesFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }
        store.exhaustivity = .off

        // Open plan-b detail.
        await store.send(.view(.rowTapped("plan-b")))
        #expect(store.state.path.count == 1)
        let detailID = store.state.path.ids[0]

        // Load the detail content inside the pushed element.
        await store.send(.path(.element(id: detailID, action: .itinerary(.view(.task)))))
        await store.skipReceivedActions()
        if case let .itinerary(it) = store.state.path[id: detailID] {
            #expect(it.itinerary?.id == ItineraryID("plan-b"))
            #expect(it.status == .loaded)
        } else {
            Issue.record("expected itinerary detail loaded")
        }

        // Tap stop 2 (plan-b second stop is place-gold).
        let goldID = planB.stops[1].placeID
        #expect(goldID == PlaceID("place-gold"))
        await store.send(.path(.element(id: detailID, action: .itinerary(.view(.stopRowTapped(goldID))))))
        await store.skipReceivedActions()
        #expect(store.state.path.count == 2)
        if case let .place(p) = store.state.path[id: store.state.path.ids[1]] {
            #expect(p.placeID == PlaceID("place-gold"))
            #expect(p.showsRelatedStories == false)
        } else {
            Issue.record("expected place on top of the stack")
        }

        // Pop the place (user taps Back). The itinerary detail is still at
        // the top, still loaded with plan-b: spec §04 I02 "戻ると同じプラン
        // の同じ行".
        let placeElementID = store.state.path.ids[1]
        await store.send(.path(.popFrom(id: placeElementID)))
        #expect(store.state.path.count == 1)
        if case let .itinerary(it) = store.state.path[id: detailID] {
            #expect(it.itinerary?.id == ItineraryID("plan-b"))
            #expect(it.status == .loaded)
        } else {
            Issue.record("expected itinerary detail at top after pop")
        }
    }
}
