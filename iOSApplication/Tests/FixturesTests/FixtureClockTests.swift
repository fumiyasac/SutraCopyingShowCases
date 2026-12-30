import Clients
import Domain
import Foundation
import Testing
@testable import Fixtures

@Suite("T09 — fixture `now` filters events across the lights end boundary")
struct FixtureClockT09Tests {

    private let lightsEnd = ISO8601DateFormatter().date(from: "2027-04-11T21:00:00+09:00")!

    @Test func beforeEndLightsAppearsInListAndIsReachableByID() async throws {
        let now = lightsEnd.addingTimeInterval(-1)
        let client = ContentClient.fixture(now: now)
        let list = try await client.places(.events)
        #expect(list.map(\.id).contains(PlaceID("place-lights")))

        let detail = try await client.place(PlaceID("place-lights"))
        #expect(detail != nil)
    }

    @Test func atEndLightsDisappearsFromListButStillReachableByID() async throws {
        let now = lightsEnd
        let client = ContentClient.fixture(now: now)
        let list = try await client.places(.events)
        #expect(!list.map(\.id).contains(PlaceID("place-lights")))
        // place-fair hasn't started yet; it should still be in the list.
        #expect(list.map(\.id).contains(PlaceID("place-fair")))

        let detail = try await client.place(PlaceID("place-lights"))
        #expect(detail != nil)
        #expect(detail?.hasEnded(at: now) == true)
    }

    @Test func pastLightsAlsoGoneOutOfHomePicksWhenPicksIncludeAnEnded() async throws {
        // Picks in the fixture are not events, but the filter is still worth
        // asserting: pretend the hero / picks world evolves and lights ended.
        let now = lightsEnd.addingTimeInterval(60 * 60 * 24)
        let client = ContentClient.fixture(now: now)
        let home = try await client.home()
        #expect(home.picks.allSatisfy { !$0.hasEnded(at: now) })
    }
}
