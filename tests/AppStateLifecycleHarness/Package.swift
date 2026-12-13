// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AppStateLifecycleHarness",
    products: [
        .library(name: "AppStateLifecycleHarness", targets: ["AppStateLifecycleHarness"])
    ],
    targets: [
        .target(name: "AppStateLifecycleHarness"),
        .testTarget(
            name: "AppStateLifecycleHarnessTests",
            dependencies: ["AppStateLifecycleHarness"]
        )
    ]
)
