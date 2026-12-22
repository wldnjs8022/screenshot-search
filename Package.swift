// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "screenshot-search",
    defaultLocalization: "ko",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "ShotCore", linkerSettings: [.linkedLibrary("sqlite3")]),
        .executableTarget(name: "shotsearch", dependencies: ["ShotCore"]),
        .executableTarget(name: "ScreenshotSearch", dependencies: ["ShotCore"]),
        // shotsearch는 글자 읽기 프로세스를 실제로 켜 보는 시험에 쓴다.
        .testTarget(name: "ShotCoreTests", dependencies: ["ShotCore", "shotsearch"]),
    ]
)
