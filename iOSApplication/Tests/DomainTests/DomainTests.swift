import Foundation
import Testing
@testable import Domain

@Suite("SearchTerm normalization")
struct SearchTermTests {
    @Test func trimsAndLowercases() {
        #expect(SearchTerm("  Rain ").normalized == "rain")
    }

    @Test func collapsesInteriorWhitespace() {
        #expect(SearchTerm("a  b\tc  d").normalized == "a b c d")
    }

    @Test func capsAtOneHundredCharacters() {
        let long = String(repeating: "a", count: 150)
        #expect(SearchTerm(long).normalized.count == 100)
    }

    @Test func isEmptyWhenOnlyWhitespace() {
        #expect(SearchTerm("  \t  ").isEmpty)
    }
}

@Suite("Itinerary totals")
struct ItineraryTotalsTests {
    @Test func sumsStayAndTransitMinutes() {
        let photo = Photo(id: "ph", assetKey: "k", alt: "a")
        let itin = Itinerary(
            id: "plan-b",
            title: "x",
            summary: "y",
            cover: photo,
            stops: [
                Stop(position: 1, placeID: "a", stayMinutes: 75, nextMinutes: 20, nextMode: .bus),
                Stop(position: 2, placeID: "b", stayMinutes: 45, nextMinutes: 10, nextMode: .walk),
                Stop(position: 3, placeID: "c", stayMinutes: 30, nextMinutes: 0,  nextMode: nil),
            ]
        )
        #expect(itin.totalMinutes == 180)
        #expect(itin.stopCount == 3)
    }
}

@Suite("Event end evaluation")
struct EventEndTests {
    @Test func notEndedForNonEvent() {
        let photo = Photo(id: "ph", assetKey: "k", alt: "a")
        let p = Place(
            id: "place-garden",
            category: .sights,
            title: "x",
            area: "y",
            summary: "z",
            isSample: false,
            photos: [photo]
        )
        #expect(!p.hasEnded(at: Date()))
    }

    @Test func endedWhenEndsAtIsBeforeNow() {
        let photo = Photo(id: "ph", assetKey: "k", alt: "a")
        let end = Date(timeIntervalSince1970: 1000)
        let p = Place(
            id: "place-lights",
            category: .events,
            title: "x",
            area: "y",
            summary: "z",
            isSample: true,
            photos: [photo],
            startsAt: Date(timeIntervalSince1970: 500),
            endsAt: end
        )
        #expect(p.hasEnded(at: end))
        #expect(p.hasEnded(at: Date(timeIntervalSince1970: 2000)))
        #expect(!p.hasEnded(at: Date(timeIntervalSince1970: 999)))
    }
}
