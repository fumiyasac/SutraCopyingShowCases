// swift-tools-version: 6.2
// Tools 6.2 is required for .iOS(.v26). Existing targets keep swiftLanguageModes = [.v5]
// per D-04; new modules opt into .v6 when added.

import PackageDescription

// Legacy modules keep the Swift 5 language mode (D-04). New modules, when added,
// should omit this setting so they default to Swift 6.
let legacySwift: [SwiftSetting] = [.swiftLanguageMode(.v5)]

let package = Package(
    name: "iOSApplication",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "AppFeature", targets: ["AppFeature"]),
        .library(name: "Common", targets: ["Common"]),
        .library(name: "Extensions", targets: ["Extensions"]),
        .library(name: "Infrastructure", targets: ["Infrastructure"]),
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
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
        .package(url: "https://github.com/SDWebImage/SDWebImage", from: "5.21.0"),
    ],
    targets: [
        .target(name: "AppFeature", swiftSettings: legacySwift),
        .target(name: "Common", swiftSettings: legacySwift),
        .target(name: "Extensions", swiftSettings: legacySwift),
        .target(
            name: "Infrastructure",
            dependencies: [
                .product(name: "Apollo", package: "apollo-ios"),
            ],
            swiftSettings: legacySwift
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
    ]
)
