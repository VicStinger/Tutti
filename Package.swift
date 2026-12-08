// swift-tools-version:5.9
// Lets the tuner and metronome logic be tested with `swift test`, without a simulator.
// The app itself is built from Tutti.xcodeproj, which compiles the same Core folder.
import PackageDescription

let package = Package(
    name: "TuttiCore",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [.library(name: "TuttiCore", targets: ["TuttiCore"])],
    targets: [
        .target(name: "TuttiCore", path: "Core"),
        .testTarget(name: "TuttiCoreTests", dependencies: ["TuttiCore"], path: "CoreTests"),
    ]
)
