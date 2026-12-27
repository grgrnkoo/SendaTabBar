// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SendaTabBar",
    platforms: [.iOS(.v17)],
    products: [.library(name: "SendaTabBar", targets: ["SendaTabBar"])],
    targets: [
        .target(name: "SendaTabBar"),
        .testTarget(name: "SendaTabBarTests", dependencies: ["SendaTabBar"])
    ]
)
