// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "WagKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "WagCore", targets: ["WagCore"]),
        .library(name: "DogKit", targets: ["DogKit"]),
    ],
    targets: [
        // Rules, storage and cryptography. No UI, so every privacy promise can be tested.
        .target(name: "WagCore"),
        // The drawn dogs.
        .target(name: "DogKit", dependencies: ["WagCore"]),
        .testTarget(name: "WagCoreTests", dependencies: ["WagCore"]),
        .testTarget(name: "DogKitTests", dependencies: ["DogKit"]),
    ]
)
