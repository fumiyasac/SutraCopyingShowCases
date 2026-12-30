# Architecture

Kanazawa Walk is split along two axes: a layered iOS SPM package and a
single-binary Go backend. Spec sections §05 (iOS modules) and §06 (API /
DB / backend) are the authoritative descriptions; this file is the summary
and the dependency-direction cheat sheet.

## iOS module graph (SwiftPM, iOS 26, Swift 6 unless noted)

```
                        AppFeature  (Swift 5 legacy mode; owns tabs,
                                     cross-tab nav, Favorites mediator)
                       /    |    \
            ExploreFeature  Stories  Itineraries   Infrastructure
                 \       \    |      /                   |
                  \       \   |     /                    |
                   \       PlaceFeature  ———— GalleryFeature
                    \         |    (E03)          (G01)
                     \        |
                      \   DesignSystem  ——  Domain
                       \     |               |
                        Clients ————————————+
                             |
                        swift-dependencies
                        + ComposableArchitecture (TCA 1.25+)
                        + Apollo iOS 2.x (Infrastructure only)
                        + GraphQLAPI (Apollo codegen, nested SPM pkg)
```

### Rules (mechanically enforced by `scripts/check-deps.sh`)

- **`ExploreFeature`, `StoriesFeature`, `ItinerariesFeature` may not import
  each other.** Cross-tab navigation is routed by `AppFeature` via delegate
  actions, so no tab feature holds a reference to another tab's state.
- **No feature module imports `GraphQLAPI`.** The generated Apollo types are
  confined to `Infrastructure` and only cross the boundary as `Domain` types
  through `LiveMapper`.
- `DesignSystem` depends only on `Domain` (D-07). No `Common` / `Extensions`
  / SDWebImage on new modules.
- `Clients` is a thin contract layer (`@DependencyClient` + Domain types).
  `Fixtures` and `Infrastructure` are the two implementers; both plug in
  through `swift-dependencies`.

### Target ownership

| Target | Responsibility | Notes |
|---|---|---|
| `Domain` | Typed IDs, value types, SearchTerm normalization, `Itinerary.totalMinutes` helper | Foundation only; cross-platform |
| `DesignSystem` | KWColor (dynamic Light/Dark), KWSpacing, KWAspect, KWImage, KWCoverImage / KWPhotoPlaceholder, the asset catalog of all 20 photos | `#if canImport(UIKit)` (iOS target) |
| `Clients` | `ContentClient` + `FavoritesClient` protocols and live factory. `FavoritesLiveStore` actor for the on-disk favorites | Per spec §05, writes-side lives here for now; moving `FavoritesClient.live` to `Infrastructure` is a trivial follow-up |
| `Fixtures` | `FixtureContent.shared` reads `fixtures/content.json` (symlinked); `ContentClient.fixture(now:)` factory with event filtering | Fixture-only; excluded from Release artifact (see D-07) |
| `Infrastructure` | `ContentClient.live(endpoint:headers:)` backed by Apollo 2.x `RequestChainNetworkTransport`; `LiveMapper` converts Apollo-generated fragments into `Domain` types | Error classification: `notFound / offline / timeout / server / decoding` |
| `GraphQLAPI` | Apollo codegen output (Schema / Fragments / Operations). Pinned to `apollo-ios 2.6.0` as exact | Rebuild via `make graphql-codegen`; nested SPM package |
| `GalleryFeature` | G01 photo pager + close delegate | Same-layer overlay, not a sheet |
| `PlaceFeature` | E03 detail. Owns GalleryFeature presentation and gallery dismiss round-trip. `showsRelatedStories` controlled by caller to prevent Explore cycles | |
| `StoriesFeature` | S01 search + Saved + pagination; S02 story detail. 300 ms debounce, generation-gated responses, trailing-whitespace no-op | |
| `ItinerariesFeature` | I01 list (ascending totalMinutes), I02 detail. Pushes PlaceFeature with `showsRelatedStories=false` | |
| `ExploreFeature` | E01 hero + 5 category tiles + Picks + two banners; owns E02 (CategoryListFeature) | Banners emit `openStoriesTab` / `openItinerariesTab` as delegates |
| `AppFeature` | 3 tab TabView, cross-tab routing, FavoritesClient mediator (serializes writes, blocks on corruption) | Swift 5 legacy mode for the App Xcode target |

## Backend layout (Go 1.23+, MySQL 8.4 LTS)

```
cmd/
  api/      HTTP server: POST /graphql, GET /healthz, port 4001
  migrate/  one-shot migrator (applies backend/migrations/*.sql)
  seed/     one-shot seeder (reads /app/fixtures/content.json)
internal/
  clock/    Now() reads APP_NOW env; defaults to real clock
  search/   Normalize() — matches iOS Domain.SearchTerm exactly
  graph/    hand-rolled executor over vektah/gqlparser/v2 + resolvers
  repo/     SQL-with-bind-variables repository per aggregate
  httpx/    server middleware
migrations/ 0001_init.sql + future numbered files
seed/       loader.go reads fixtures/content.json + upserts
```

Startup chain (compose): **db healthcheck → migrate → seed → api**.
`APP_NOW` env lets tests or demos pin a clock.

## Boundaries that are not optional

- The **SDL** (`graphql/schema.graphqls`) is the single contract. Both the
  iOS Apollo codegen and the Go gqlparser executor read it. No one edits
  generated code.
- `fixtures/content.json` is the single source of seed data. The Go seeder
  and the iOS Fixture both consume it (iOS via a symlink under
  `iOSApplication/Sources/Fixtures/Resources/`).
- `search.Normalize` (Go) and `Domain.SearchTerm` (Swift) must stay
  byte-for-byte equivalent on normalized output. The 4-step contract (NFC
  → trim → collapse whitespace → lowercase → 100-char cap) is covered by
  tests on both sides.
