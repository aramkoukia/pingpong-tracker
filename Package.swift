// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PingPongTracker",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "PingPongTracker", targets: ["PingPongTracker"]),
    ],
    targets: [
        .target(name: "PingPongTracker", path: "PingPongTracker"),
    ]
)
