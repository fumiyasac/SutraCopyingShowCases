import Clients
import Domain
import Foundation
import Testing
@testable import Fixtures

@Suite("Fixture content loads and resolves refs")
struct FixtureContentTests {
    @Test func gardenPlaceHasThreePhotosFromAssetCatalog() throws {
        let c = FixtureContent.shared
        let garden = try #require(c.placesByID[PlaceID("place-garden")])
        #expect(garden.photos.count == 3)
        #expect(garden.photos.map(\.assetKey) == ["garden-pond", "garden-pine", "garden-water"])
        #expect(garden.relatedStoryIDs.contains(StoryID("story-rain")) == false)
        #expect(garden.relatedStoryIDs.contains(StoryID("story-pond")))
    }

    @Test func homeHeroAndNewestStories() {
        let c = FixtureContent.shared
        #expect(c.home.hero.id == PlaceID("place-garden"))
        #expect(c.home.stories.count == 2)
        #expect(c.home.stories[0].id == StoryID("story-rain"))
        #expect(c.home.stories[1].id == StoryID("story-hands"))
    }

    @Test func planBTotalIsOneHundredEighty() throws {
        let c = FixtureContent.shared
        let plan = try #require(c.itinerariesByID[ItineraryID("plan-b")])
        #expect(plan.totalMinutes == 180)
        #expect(plan.stops.last?.nextMinutes == 0)
        #expect(plan.stops.last?.nextMode == nil)
    }
}

@Suite("Fixture ContentClient")
struct FixtureContentClientTests {
    @Test func sightsPlacesReturnsTwo() async throws {
        let client = ContentClient.fixture
        let places = try await client.places(.sights)
        #expect(places.count == 2)
        #expect(places.map(\.id).contains(PlaceID("place-garden")))
        #expect(places.map(\.id).contains(PlaceID("place-street")))
    }

    @Test func storyQueryRainMatchesOnlyRainStory() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(query: "rain", first: 10))
        #expect(page.items.map(\.id) == [StoryID("story-rain")])
    }

    @Test func storyEmptyIDsArrayReturnsNothing() async throws {
        let client = ContentClient.fixture
        let page = try await client.stories(StoriesRequest(ids: [], first: 10))
        #expect(page.items.isEmpty)
    }

    @Test func itinerariesSortedByTotalAscending() async throws {
        let client = ContentClient.fixture
        let list = try await client.itineraries()
        #expect(list.map(\.id) == [ItineraryID("plan-a"), ItineraryID("plan-b")])
    }
}
