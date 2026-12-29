// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Z2Core",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "Z2Core",
            targets: ["Z2Core"]
        )
    ],
    targets: [
        .target(
            name: "Z2Core",
            path: "Sources/Z2Core"
        ),
        .executableTarget(
            name: "Z2CoreVerify",
            dependencies: ["Z2Core"],
            path: "Sources/Z2CoreVerify"
        ),
        .testTarget(
            name: "Z2CoreTests",
            dependencies: ["Z2Core"],
            path: "Tests/Z2CoreTests"
        )
    ]
)
