// swift-tools-version: 6.0
import PackageDescription

// Velvet Era's own logic and content: life areas, eras, quarters, daily tasks,
// streaks and the closet capsule. No UI, no SDKs, so it tests on macOS.
let package = Package(
    name: "VelvetKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "VelvetKit", targets: ["VelvetKit"])],
    targets: [
        .target(name: "VelvetKit"),
        .testTarget(name: "VelvetKitTests", dependencies: ["VelvetKit"]),
    ]
)
