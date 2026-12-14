// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PosterArchiveHarness",
    dependencies: [
        .package(url: "https://github.com/weichsel/ZIPFoundation.git", exact: "0.9.21")
    ],
    targets: [
        .target(
            name: "PosterArchiveHarness",
            dependencies: [.product(name: "ZIPFoundation", package: "ZIPFoundation")]
        ),
        .testTarget(
            name: "PosterArchiveHarnessTests",
            dependencies: ["PosterArchiveHarness", .product(name: "ZIPFoundation", package: "ZIPFoundation")]
        )
    ]
)
