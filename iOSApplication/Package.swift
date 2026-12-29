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
//        .library(name: "Domain", targets: ["Domain"])
    ],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.18.0"),
        .package(url: "https://github.com/apollographql/apollo-ios", from: "1.19.0"),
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
    ]
)
