// swift-tools-version:6.0
// Only for the tests: `swift test` checks the rules in Sources/KandelaCore. The app itself
// is built by build.sh, which compiles those same files together with Sources/main.swift.
import PackageDescription

let package = Package(
    name: "Kandela",
    platforms: [.macOS(.v11)],
    targets: [
        .target(name: "KandelaCore", path: "Sources/KandelaCore"),
        .testTarget(name: "KandelaCoreTests", dependencies: ["KandelaCore"], path: "Tests/KandelaCoreTests"),
    ]
)
