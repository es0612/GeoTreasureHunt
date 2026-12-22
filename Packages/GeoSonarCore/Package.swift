// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GeoSonarCore",
    platforms: [
        .iOS(.v17),
        // macOS は `swift test` 用。Intel の Mac では既定の最低版が 10.13 で、async が使えずビルドできない
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "GeoSonarCore",
            targets: ["GeoSonarCore"]
        ),
    ],
    dependencies: [
        .package(path: "../GeoSonarTesting"),
    ],
    targets: [
        .target(
            name: "GeoSonarCore",
            dependencies: [],
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "GeoSonarCoreTests",
            dependencies: [
                "GeoSonarCore",
                "GeoSonarTesting"
            ],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)