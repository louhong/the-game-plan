// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GamePlanCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GamePlanCore", targets: ["GamePlanCore"])
    ],
    targets: [
        .target(name: "GamePlanCore"),
        .testTarget(name: "GamePlanCoreTests", dependencies: ["GamePlanCore"])
    ]
)
