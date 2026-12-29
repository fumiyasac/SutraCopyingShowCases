import Clients
import Dependencies
import Domain
import Foundation

/// In-memory projection of `fixtures/content.json` into Domain types. Loaded
/// once per process. Reference resolution (photoIDs -> Photo, placeIDs ->
/// Place, etc.) happens here so Features only see fully-wired values.
public struct FixtureContent: Sendable {
    public let places: [Place]
    public let placesByID: [PlaceID: Place]
    public let stories: [Story]
    public let storiesByID: [StoryID: Story]
    public let itineraries: [Itinerary]
    public let itinerariesByID: [ItineraryID: Itinerary]
    public let home: Home
    public let now: Date

    public static let shared: FixtureContent = {
        do { return try FixtureContent.load() }
        catch { fatalError("FixtureContent load failed: \(error)") }
    }()
}

// MARK: - Loader

extension FixtureContent {
    private static func parseDate(_ raw: String) -> Date? {
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let d = plain.date(from: raw) { return d }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: raw)
    }

    static func load() throws -> FixtureContent {
        guard let url = Bundle.module.url(forResource: "content", withExtension: "json") else {
            throw FixtureError.missingBundleResource("content.json")
        }
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { dec in
            let container = try dec.singleValueContainer()
            let raw = try container.decode(String.self)
            if let date = Self.parseDate(raw) { return date }
            throw FixtureError.badDate(raw)
        }
        let raw = try decoder.decode(RawFixture.self, from: data)

        // Resolve photos
        var photos: [PhotoID: Photo] = [:]
        photos.reserveCapacity(raw.photos.count)
        for p in raw.photos {
            photos[PhotoID(p.id)] = Photo(
                id: PhotoID(p.id),
                assetKey: p.assetKey,
                alt: p.alt,
                caption: p.caption
            )
        }

        func photo(_ id: String) throws -> Photo {
            guard let value = photos[PhotoID(id)] else { throw FixtureError.unknownPhotoID(id) }
            return value
        }

        // Places (first pass: without related stories; stories need places)
        var places: [Place] = []
        places.reserveCapacity(raw.places.count)
        for rp in raw.places {
            let pl = Place(
                id: PlaceID(rp.id),
                category: try PlaceCategory.decodedOrThrow(rp.category),
                title: rp.title,
                area: rp.area,
                summary: rp.summary,
                notes: rp.notes,
                isSample: rp.isSample,
                photos: try rp.photoIDs.map(photo),
                startsAt: rp.startsAt,
                endsAt: rp.endsAt,
                relatedStoryIDs: rp.relatedStoryIDs.map { StoryID($0) }
            )
            places.append(pl)
        }
        let placesByID = Dictionary(uniqueKeysWithValues: places.map { ($0.id, $0) })

        // Stories
        var stories: [Story] = []
        stories.reserveCapacity(raw.stories.count)
        for rs in raw.stories {
            stories.append(Story(
                id: StoryID(rs.id),
                title: rs.title,
                summary: rs.summary,
                publishedAt: rs.publishedAt,
                minutes: rs.minutes,
                tags: rs.tags,
                cover: try photo(rs.coverPhotoID),
                body: try rs.body.map { p in
                    Paragraph(
                        position: p.position,
                        text: p.text,
                        photo: try p.photoID.map(photo)
                    )
                },
                placeIDs: rs.placeIDs.map { PlaceID($0) }
            ))
        }
        let storiesByID = Dictionary(uniqueKeysWithValues: stories.map { ($0.id, $0) })

        // Itineraries
        var itineraries: [Itinerary] = []
        itineraries.reserveCapacity(raw.itineraries.count)
        for ri in raw.itineraries {
            itineraries.append(Itinerary(
                id: ItineraryID(ri.id),
                title: ri.title,
                summary: ri.summary,
                cover: try photo(ri.coverPhotoID),
                stops: ri.stops.map { s in
                    Stop(
                        position: s.position,
                        placeID: PlaceID(s.placeID),
                        stayMinutes: s.stayMinutes,
                        nextMinutes: s.nextMinutes,
                        nextMode: s.nextMode.flatMap(TravelMode.init(rawValue:))
                    )
                }
            ))
        }
        let itinerariesByID = Dictionary(uniqueKeysWithValues: itineraries.map { ($0.id, $0) })

        // Home
        guard let hero = placesByID[PlaceID(raw.home.heroPlaceID)] else {
            throw FixtureError.unknownPlaceID(raw.home.heroPlaceID)
        }
        let picks = try raw.home.pickPlaceIDs.map { id -> Place in
            guard let p = placesByID[PlaceID(id)] else { throw FixtureError.unknownPlaceID(id) }
            return p
        }
        let hStories = try raw.home.storyIDs.map { id -> Story in
            guard let s = storiesByID[StoryID(id)] else { throw FixtureError.unknownStoryID(id) }
            return s
        }
        let hItins = try raw.home.itineraryIDs.map { id -> Itinerary in
            guard let it = itinerariesByID[ItineraryID(id)] else { throw FixtureError.unknownItineraryID(id) }
            return it
        }

        return FixtureContent(
            places: places,
            placesByID: placesByID,
            stories: stories,
            storiesByID: storiesByID,
            itineraries: itineraries,
            itinerariesByID: itinerariesByID,
            home: Home(hero: hero, picks: picks, stories: hStories, itineraries: hItins),
            now: raw.now
        )
    }
}

// MARK: - Errors

public enum FixtureError: Error, CustomStringConvertible {
    case missingBundleResource(String)
    case badDate(String)
    case badCategory(String)
    case unknownPhotoID(String)
    case unknownPlaceID(String)
    case unknownStoryID(String)
    case unknownItineraryID(String)

    public var description: String {
        switch self {
        case .missingBundleResource(let n): "bundle missing \(n)"
        case .badDate(let s):               "bad DateTime: \(s)"
        case .badCategory(let s):           "unknown PlaceCategory: \(s)"
        case .unknownPhotoID(let s):        "unknown photo id: \(s)"
        case .unknownPlaceID(let s):        "unknown place id: \(s)"
        case .unknownStoryID(let s):        "unknown story id: \(s)"
        case .unknownItineraryID(let s):    "unknown itinerary id: \(s)"
        }
    }
}

private extension PlaceCategory {
    static func decodedOrThrow(_ raw: String) throws -> PlaceCategory {
        guard let v = PlaceCategory(rawValue: raw) else { throw FixtureError.badCategory(raw) }
        return v
    }
}

// MARK: - Raw JSON shape

private struct RawFixture: Decodable {
    let version: Int
    let now: Date
    let photos: [RawPhoto]
    let places: [RawPlace]
    let stories: [RawStory]
    let itineraries: [RawItinerary]
    let home: RawHome
}

private struct RawPhoto: Decodable {
    let id: String
    let assetKey: String
    let alt: String
    let caption: String?
}

private struct RawPlace: Decodable {
    let id: String
    let category: String
    let title: String
    let area: String
    let summary: String
    let notes: String?
    let isSample: Bool
    let photoIDs: [String]
    let startsAt: Date?
    let endsAt: Date?
    let relatedStoryIDs: [String]
}

private struct RawStory: Decodable {
    let id: String
    let title: String
    let summary: String
    let publishedAt: Date
    let minutes: Int
    let tags: [String]
    let coverPhotoID: String
    let body: [RawParagraph]
    let placeIDs: [String]
}

private struct RawParagraph: Decodable {
    let position: Int
    let text: String
    let photoID: String?
}

private struct RawItinerary: Decodable {
    let id: String
    let title: String
    let summary: String
    let coverPhotoID: String
    let stops: [RawStop]
}

private struct RawStop: Decodable {
    let position: Int
    let placeID: String
    let stayMinutes: Int
    let nextMinutes: Int
    let nextMode: String?
}

private struct RawHome: Decodable {
    let heroPlaceID: String
    let pickPlaceIDs: [String]
    let storyIDs: [String]
    let itineraryIDs: [String]
}
