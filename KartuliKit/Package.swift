// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "KartuliKit",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "KartuliKit", targets: ["KartuliKit"])],
    targets: [
        .target(name: "KartuliKit"),
        .testTarget(name: "KartuliKitTests", dependencies: ["KartuliKit"])
    ]
)
