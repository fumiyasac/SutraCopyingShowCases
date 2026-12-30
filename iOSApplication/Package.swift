// swift-tools-version: 6.2
// Tools 6.2 is required for .iOS(.v26). Existing targets keep swiftLanguageModes = [.v5]
// per D-04; new modules opt into .v6 when added.

import PackageDescription

// Legacy modules keep the Swift 5 language mode (D-04). New modules, when added,
// should omit this setting so they default to Swift 6.
let legacySwift: [SwiftSetting] = [.swiftLanguageMode(.v5)]

let package = Package(
    name: "iOSApplication",
    platforms: [.iOS(.v26), .macOS(.v14)],
    products: [
        .library(name: "AppFeature", targets: ["AppFeature"]),
        .library(name: "Common", targets: ["Common"]),
        .library(name: "Extensions", targets: ["Extensions"]),
        .library(name: "Infrastructure", targets: ["Infrastructure"]),
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
        .library(name: "Clients", targets: ["Clients"]),
        .library(name: "Fixtures", targets: ["Fixtures"]),
        .library(name: "GalleryFeature", targets: ["GalleryFeature"]),
        .library(name: "PlaceFeature", targets: ["PlaceFeature"]),
        .library(name: "ExploreFeature", targets: ["ExploreFeature"]),
        .library(name: "StoriesFeature", targets: ["StoriesFeature"]),
        .library(name: "ItinerariesFeature", targets: ["ItinerariesFeature"]),
    ],
    dependencies: [
        // TCA 1.25+ (D-02). The ComposableArchitecture2Deprecations trait surfaces
        // pre-1.25 navigation/onChange forms as deprecation warnings so we migrate
        // the 1.x -> 2.x syntax bump one module at a time.
        .package(
            url: "https://github.com/pointfreeco/swift-composable-architecture",
            "1.25.0" ..< "2.0.0",
            traits: ["ComposableArchitecture2Deprecations"]
        ),
        // Apollo iOS 2.x (D-03). Native async/await; no operations to port yet.
        .package(url: "https://github.com/apollographql/apollo-ios", "2.0.0" ..< "3.0.0"),
        // Point-Free Dependencies — direct dep so Clients can use
        // @DependencyClient outside TCA (spec §05).
        .package(url: "https://github.com/pointfreeco/swift-dependencies", from: "1.9.0"),
        .package(url: "https://github.com/SDWebImage/SDWebImage", from: "5.21.0"),
        // Apollo codegen writes a nested SPM package of generated types.
        // Rebuild with `make graphql-codegen` whenever SDL or operations move.
        .package(path: "Sources/GraphQLAPI"),
        // Snapshot testing for T08 visual baselines. Used by SnapshotTests only.
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.17.0"),
    ],
    targets: [
        .target(
            name: "AppFeature",
            dependencies: [
                "Clients", "Domain", "DesignSystem", "ExploreFeature",
                "PlaceFeature", "StoriesFeature", "ItinerariesFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ],
            swiftSettings: legacySwift
        ),
        .testTarget(
            name: "AppFeatureTests",
            dependencies: [
                "AppFeature", "Fixtures", "Clients", "Domain",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
        .target(name: "Common", swiftSettings: legacySwift),
        .target(name: "Extensions", swiftSettings: legacySwift),
        .target(
            name: "Infrastructure",
            dependencies: [
                .product(name: "Apollo", package: "apollo-ios"),
                .product(name: "GraphQLAPI", package: "GraphQLAPI"),
                "Clients", "Domain",
            ],
            swiftSettings: legacySwift
        ),
        .testTarget(
            name: "InfrastructureTests",
            dependencies: [
                "Infrastructure", "Fixtures", "Clients", "Domain",
                .product(name: "Apollo", package: "apollo-ios"),
                .product(name: "ApolloAPI", package: "apollo-ios"),
                .product(name: "GraphQLAPI", package: "GraphQLAPI"),
            ]
        ),

        // Kanazawa Walk core domain. Foundation-only, Swift 6 mode (D-04).
        .target(name: "Domain"),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),

        // Tokens, typography, aspect ratios, and the single Asset Catalog that
        // owns all photograph resources. New target — no legacy deps (D-07).
        .target(
            name: "DesignSystem",
            dependencies: ["Domain"],
            resources: [.process("Resources")]
        ),

        // Async contracts that Features depend on. Point-Free Dependencies
        // (not TCA) per spec §05.
        .target(
            name: "Clients",
            dependencies: [
                "Domain",
                .product(name: "Dependencies", package: "swift-dependencies"),
                .product(name: "DependenciesMacros", package: "swift-dependencies"),
            ]
        ),
        .testTarget(name: "ClientsTests", dependencies: ["Clients", "Domain"]),

        // Fixture implementation reading the bundled content.json (symlinked
        // to the single source at repo root: fixtures/content.json).
        .target(
            name: "Fixtures",
            dependencies: ["Clients", "Domain"],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "FixturesTests",
            dependencies: ["Fixtures", "Clients", "Domain"]
        ),

        // G01 — photo pager with caption, "X of Y", Close.
        .target(
            name: "GalleryFeature",
            dependencies: [
                "Domain", "DesignSystem",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),

        // E03 — place / event detail. Owns G01 presentation.
        .target(
            name: "PlaceFeature",
            dependencies: [
                "Domain", "DesignSystem", "Clients", "GalleryFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
        .testTarget(
            name: "PlaceFeatureTests",
            dependencies: ["PlaceFeature", "Fixtures", "Clients", "Domain",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),

        // E01 + E02. Cross-tab navigation stays in AppFeature; ExploreFeature
        // owns its own NavigationStack to E02 (category) and E03 (place) on
        // the Explore tab.
        .target(
            name: "ExploreFeature",
            dependencies: [
                "Clients", "Domain", "DesignSystem", "PlaceFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
        .testTarget(
            name: "ExploreFeatureTests",
            dependencies: [
                "ExploreFeature", "Fixtures", "Clients", "Domain",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),

        // T08 visual regression. SnapshotTesting renders SwiftUI views to
        // PNG and diffs against committed baselines under __Snapshots__/.
        .testTarget(
            name: "SnapshotTests",
            dependencies: [
                "ExploreFeature", "StoriesFeature", "ItinerariesFeature",
                "Fixtures", "Clients", "Domain", "DesignSystem",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ]
        ),

        // S01. Search and pagination live here; S02 (StoryFeature) arrives
        // later in P2 as part of this target.
        .target(
            name: "StoriesFeature",
            dependencies: [
                "Clients", "Domain", "DesignSystem",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
        .testTarget(
            name: "StoriesFeatureTests",
            dependencies: [
                "StoriesFeature", "Fixtures", "Clients", "Domain",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),

        // I01 + I02. Owns a Path with two kinds of pushes: itinerary detail
        // and place detail (reusing PlaceFeature with showsRelatedStories=false).
        .target(
            name: "ItinerariesFeature",
            dependencies: [
                "Clients", "Domain", "DesignSystem", "PlaceFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
        .testTarget(
            name: "ItinerariesFeatureTests",
            dependencies: [
                "ItinerariesFeature", "Fixtures", "Clients", "Domain",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
    ]
)
