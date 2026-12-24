// swift-tools-version: 6.0

import PackageDescription

// HushKit: models, rules, storage and shield helpers shared by the app and its
// four Screen Time extensions.
//
// macOS is listed only so `swift test` can run on the Mac. Apple's Screen Time
// types exist on iOS alone, so the code that touches them sits behind
// `#if os(iOS)` and everything else is plain Swift that the tests cover.
let package = Package(
    name: "HushKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "HushKit", targets: ["HushKit"]),
    ],
    targets: [
        .target(name: "HushKit"),
        .testTarget(name: "HushKitTests", dependencies: ["HushKit"]),
    ]
)
