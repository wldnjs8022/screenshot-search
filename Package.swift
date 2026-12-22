// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "screenshot-search",
    defaultLocalization: "ko",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "ShotCore", linkerSettings: [.linkedLibrary("sqlite3")]),
        .executableTarget(name: "shotsearch", dependencies: ["ShotCore"]),
        .testTarget(name: "ShotCoreTests", dependencies: ["ShotCore"]),
    ]
)
