// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RegLens",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "RegLens",
            path: "Sources/RegLens"
        )
    ]
)
