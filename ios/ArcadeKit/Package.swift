// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ArcadeKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ArcadeKit", targets: ["ArcadeKit"])
    ],
    targets: [
        .target(name: "ArcadeKit"),
        .testTarget(name: "ArcadeKitTests", dependencies: ["ArcadeKit"])
    ]
)
