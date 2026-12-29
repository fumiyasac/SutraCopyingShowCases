import Foundation

public enum PlaceCategory: String, Sendable, Codable, CaseIterable, Hashable {
    case food = "FOOD"
    case shopping = "SHOPPING"
    case sights = "SIGHTS"
    case stays = "STAYS"
    case events = "EVENTS"

    public var displayName: String {
        switch self {
        case .food: "Food & Drink"
        case .shopping: "Shopping"
        case .sights: "Sights & Streets"
        case .stays: "Stays"
        case .events: "Events"
        }
    }
}

public enum TravelMode: String, Sendable, Codable, Hashable {
    case walk = "WALK"
    case bus = "BUS"

    public var displayName: String {
        switch self {
        case .walk: "walk"
        case .bus: "bus"
        }
    }
}

public struct Photo: Sendable, Hashable, Identifiable, Codable {
    public let id: PhotoID
    public let assetKey: String
    public let alt: String
    public let caption: String?

    public init(id: PhotoID, assetKey: String, alt: String, caption: String? = nil) {
        self.id = id
        self.assetKey = assetKey
        self.alt = alt
        self.caption = caption
    }
}

public struct Place: Sendable, Hashable, Identifiable, Codable {
    public let id: PlaceID
    public let category: PlaceCategory
    public let title: String
    public let area: String
    public let summary: String
    public let notes: String?
    public let isSample: Bool
    public let photos: [Photo]
    public let startsAt: Date?
    public let endsAt: Date?
    public let relatedStoryIDs: [StoryID]

    public init(
        id: PlaceID,
        category: PlaceCategory,
        title: String,
        area: String,
        summary: String,
        notes: String? = nil,
        isSample: Bool,
        photos: [Photo],
        startsAt: Date? = nil,
        endsAt: Date? = nil,
        relatedStoryIDs: [StoryID] = []
    ) {
        self.id = id
        self.category = category
        self.title = title
        self.area = area
        self.summary = summary
        self.notes = notes
        self.isSample = isSample
        self.photos = photos
        self.startsAt = startsAt
        self.endsAt = endsAt
        self.relatedStoryIDs = relatedStoryIDs
    }

    public var cover: Photo? { photos.first }
    public var isEvent: Bool { category == .events }

    /// True once the event has ended, relative to the given reference time.
    public func hasEnded(at now: Date) -> Bool {
        guard let endsAt else { return false }
        return endsAt <= now
    }
}

public struct Paragraph: Sendable, Hashable, Codable {
    public let position: Int
    public let text: String
    public let photo: Photo?

    public init(position: Int, text: String, photo: Photo? = nil) {
        self.position = position
        self.text = text
        self.photo = photo
    }
}

public struct Story: Sendable, Hashable, Identifiable, Codable {
    public let id: StoryID
    public let title: String
    public let summary: String
    public let publishedAt: Date
    public let minutes: Int
    public let tags: [String]
    public let cover: Photo
    public let body: [Paragraph]
    public let placeIDs: [PlaceID]

    public init(
        id: StoryID,
        title: String,
        summary: String,
        publishedAt: Date,
        minutes: Int,
        tags: [String],
        cover: Photo,
        body: [Paragraph],
        placeIDs: [PlaceID]
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.publishedAt = publishedAt
        self.minutes = minutes
        self.tags = tags
        self.cover = cover
        self.body = body
        self.placeIDs = placeIDs
    }
}

public struct Stop: Sendable, Hashable, Codable {
    public let position: Int
    public let placeID: PlaceID
    public let stayMinutes: Int
    /// 0 on the last stop.
    public let nextMinutes: Int
    /// Nil on the last stop.
    public let nextMode: TravelMode?

    public init(position: Int, placeID: PlaceID, stayMinutes: Int, nextMinutes: Int, nextMode: TravelMode?) {
        self.position = position
        self.placeID = placeID
        self.stayMinutes = stayMinutes
        self.nextMinutes = nextMinutes
        self.nextMode = nextMode
    }
}

public struct Itinerary: Sendable, Hashable, Identifiable, Codable {
    public let id: ItineraryID
    public let title: String
    public let summary: String
    public let cover: Photo
    public let stops: [Stop]

    public init(id: ItineraryID, title: String, summary: String, cover: Photo, stops: [Stop]) {
        self.id = id
        self.title = title
        self.summary = summary
        self.cover = cover
        self.stops = stops
    }

    /// Calculated from stops (spec §06 "never stored"). Sum of stay + next transits.
    public var totalMinutes: Int {
        stops.reduce(0) { $0 + $1.stayMinutes + $1.nextMinutes }
    }

    public var stopCount: Int { stops.count }
}

public struct Home: Sendable, Hashable, Codable {
    public let hero: Place
    public let picks: [Place]
    public let stories: [Story]
    public let itineraries: [Itinerary]

    public init(hero: Place, picks: [Place], stories: [Story], itineraries: [Itinerary]) {
        self.hero = hero
        self.picks = picks
        self.stories = stories
        self.itineraries = itineraries
    }
}
