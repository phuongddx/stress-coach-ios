// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TelemetryDeck_proxy",
    products: [
        .library(name: "TelemetryDeck_proxied", targets: ["TelemetryDeck_TelemetryDeck_shim"])
    ],
    dependencies: [
        .package(url: "https://github.com/TelemetryDeck/SwiftSDK.git", exact: "2.14.2")
    ],
    targets: [
        .target(name: "TelemetryDeck_TelemetryDeck_shim", dependencies: [
                .product(name: "TelemetryDeck", package: "SwiftSDK")
            ], path: "Sources/TelemetryDeck_TelemetryDeck_shim")
    ]
)
