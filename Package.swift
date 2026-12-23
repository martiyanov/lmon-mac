// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "lmon-mac",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "LmonMac", targets: ["LmonMac"])
    ],
    targets: [
        .executableTarget(name: "LmonMac", path: "Sources/LmonMac")
    ]
)
