import ApolloAPI
import Clients
import Domain
import Foundation
import GraphQLAPI

/// Maps Apollo-generated fragment projections into Domain values.
/// Spec §05 "通信": unknown enums, broken dates, missing images must not
/// crash; required fields throw `.decoding`, optional ones are dropped.
public struct LiveMapper {
    public init() {}

    private static let isoDateTime: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
    private static let isoDateTimeFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private func parseDate(_ raw: String) throws -> Date {
        if let d = Self.isoDateTime.date(from: raw) { return d }
        if let d = Self.isoDateTimeFractional.date(from: raw) { return d }
        throw LiveContentError.decoding("bad DateTime: \(raw)")
    }

    // MARK: - Enums

    func graphqlCategory(from cat: PlaceCategory) -> GraphQLAPI.Category {
        switch cat {
        case .food:     .food
        case .shopping: .shopping
        case .sights:   .sights
        case .stays:    .stays
        case .events:   .events
        }
    }

    func domainCategory(from gql: GraphQLEnum<GraphQLAPI.Category>) throws -> PlaceCategory {
        switch gql {
        case .case(.food):     return .food
        case .case(.shopping): return .shopping
        case .case(.sights):   return .sights
        case .case(.stays):    return .stays
        case .case(.events):   return .events
        case .unknown(let raw):
            throw LiveContentError.decoding("unknown Category: \(raw)")
        }
    }

    func travelMode(from gql: GraphQLEnum<GraphQLAPI.TravelMode>?) -> Domain.TravelMode? {
        guard let gql else { return nil }
        switch gql {
        case .case(.walk): return .walk
        case .case(.bus):  return .bus
        case .unknown:     return nil
        }
    }

    // MARK: - Photo

    func photo(_ p: PhotoFields) -> Photo {
        Photo(id: PhotoID(p.id), assetKey: p.assetKey, alt: p.alt, caption: p.caption)
    }

    // MARK: - Place

    func placeSlim(_ slim: PlaceSlim) throws -> Place {
        try Place(
            id: PlaceID(slim.id),
            category: domainCategory(from: slim.category),
            title: slim.title,
            area: slim.area,
            summary: slim.summary,
            notes: nil,
            isSample: slim.isSample,
            photos: slim.photos.map { photo($0.fragments.photoFields) },
            startsAt: slim.startsAt.map(parseDate),
            endsAt: slim.endsAt.map(parseDate),
            relatedStoryIDs: []
        )
    }

    func placeFull(_ full: PlaceFull) throws -> Place {
        try Place(
            id: PlaceID(full.id),
            category: domainCategory(from: full.category),
            title: full.title,
            area: full.area,
            summary: full.summary,
            notes: full.notes,
            isSample: full.isSample,
            photos: full.photos.map { photo($0.fragments.photoFields) },
            startsAt: full.startsAt.map(parseDate),
            endsAt: full.endsAt.map(parseDate),
            relatedStoryIDs: full.relatedStories.map { StoryID($0.id) }
        )
    }

    // MARK: - Story

    func storySlim(_ s: StorySlim) throws -> Story {
        try Story(
            id: StoryID(s.id),
            title: s.title,
            summary: s.summary,
            publishedAt: parseDate(s.publishedAt),
            minutes: s.minutes,
            tags: s.tags,
            cover: photo(s.cover.fragments.photoFields),
            body: [],
            placeIDs: []
        )
    }

    func storyFull(_ s: StoryFull) throws -> Story {
        try Story(
            id: StoryID(s.id),
            title: s.title,
            summary: s.summary,
            publishedAt: parseDate(s.publishedAt),
            minutes: s.minutes,
            tags: s.tags,
            cover: photo(s.cover.fragments.photoFields),
            body: s.body.map { p in
                Paragraph(
                    position: p.position,
                    text: p.text,
                    photo: p.photo.map { photo($0.fragments.photoFields) }
                )
            },
            placeIDs: s.places.map { PlaceID($0.id) }
        )
    }

    // MARK: - Itinerary

    func itinerarySlim(_ i: ItinerarySlim) throws -> Itinerary {
        Itinerary(
            id: ItineraryID(i.id),
            title: i.title,
            summary: i.summary,
            cover: photo(i.cover.fragments.photoFields),
            // The slim projection carries only position. stayMinutes /
            // nextMinutes land when the detail is fetched.
            stops: i.stops.map {
                Stop(position: $0.position, placeID: "", stayMinutes: 0, nextMinutes: 0, nextMode: nil)
            }
        )
    }

    func itineraryFull(_ i: ItineraryFull) throws -> Itinerary {
        Itinerary(
            id: ItineraryID(i.id),
            title: i.title,
            summary: i.summary,
            cover: photo(i.cover.fragments.photoFields),
            stops: i.stops.map { stop in
                Stop(
                    position: stop.position,
                    placeID: PlaceID(stop.place.id),
                    stayMinutes: stop.stayMinutes,
                    nextMinutes: stop.nextMinutes,
                    nextMode: travelMode(from: stop.nextMode)
                )
            }
        )
    }

    // MARK: - Home

    func home(_ h: HomeQuery.Data.Home) throws -> Home {
        try Home(
            hero: placeSlim(h.hero.fragments.placeSlim),
            picks: h.picks.map { try placeSlim($0.fragments.placeSlim) },
            stories: h.stories.map { try storySlim($0.fragments.storySlim) },
            itineraries: h.itineraries.map { try itinerarySlim($0.fragments.itinerarySlim) }
        )
    }
}
