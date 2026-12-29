import Clients
import Dependencies
import Domain
import Foundation

public extension ContentClient {
    /// Pure-fixture implementation. Reads the bundled `content.json` and
    /// serves it without touching the network.
    static let fixture: ContentClient = {
        let bundle = FixtureContent.shared
        return ContentClient(
            home: { bundle.home },
            places: { category in
                bundle.places.filter { $0.category == category }
            },
            place: { id in bundle.placesByID[id] },
            stories: { req in
                var items = bundle.stories

                if let ids = req.ids {
                    let set = Set(ids)
                    if set.isEmpty { return StoryPage(items: [], nextCursor: nil) }
                    items = items.filter { set.contains($0.id) }
                }
                if let q = req.query {
                    let normalized = SearchTerm(q).normalized
                    if !normalized.isEmpty {
                        items = items.filter { story in
                            story.title.lowercased().contains(normalized)
                            || story.summary.lowercased().contains(normalized)
                            || story.tags.contains(where: { $0.lowercased().contains(normalized) })
                        }
                    }
                }
                items.sort { lhs, rhs in
                    if lhs.publishedAt != rhs.publishedAt {
                        return lhs.publishedAt > rhs.publishedAt
                    }
                    return lhs.rawID < rhs.rawID
                }

                let first = max(1, min(30, req.first))
                let afterIndex: Int = {
                    guard let cursor = req.after,
                          let idx = items.firstIndex(where: { "\($0.rawID)|\($0.publishedAt.timeIntervalSince1970)" == cursor })
                    else { return 0 }
                    return idx + 1
                }()
                let end = min(items.count, afterIndex + first)
                let page = Array(items[afterIndex..<end])
                let nextCursor: String? = end < items.count
                    ? "\(items[end - 1].rawID)|\(items[end - 1].publishedAt.timeIntervalSince1970)"
                    : nil
                return StoryPage(items: page, nextCursor: nextCursor)
            },
            story: { id in bundle.storiesByID[id] },
            itineraries: {
                bundle.itineraries.sorted { lhs, rhs in
                    if lhs.totalMinutes != rhs.totalMinutes {
                        return lhs.totalMinutes < rhs.totalMinutes
                    }
                    return lhs.rawID < rhs.rawID
                }
            },
            itinerary: { id in bundle.itinerariesByID[id] }
        )
    }()
}

private extension Story {
    var rawID: String { id.rawValue }
}
private extension Itinerary {
    var rawID: String { id.rawValue }
}
