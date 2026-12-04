// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SeamClient",
    platforms: [.macOS(.v14)],
    dependencies: [.package(name: "TestingSeam", path: "../..")],
    targets: [
        .executableTarget(name: "SeamReader", dependencies: ["TestingSeam"]),
        .executableTarget(name: "SeamAssigner", dependencies: ["TestingSeam"]),
    ]
)
