// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Kkey",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "KkeyCore"),
        .executableTarget(name: "Kkey", dependencies: ["KkeyCore"]),
        .testTarget(name: "KkeyCoreTests", dependencies: ["KkeyCore"]),
    ]
)
