// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GeoSonarTesting",
    platforms: [
        .iOS(.v17),
        // macOS は `swift test` 用。Intel の Mac では既定の最低版が 10.13 で、async が使えずビルドできない
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "GeoSonarTesting",
            targets: ["GeoSonarTesting"]
        ),
    ],
    dependencies: [
        .package(path: "../GeoSonarCore"),
    ],
    targets: [
        .target(
            name: "GeoSonarTesting",
            dependencies: ["GeoSonarCore"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "GeoSonarTestingTests",
            dependencies: ["GeoSonarTesting"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)