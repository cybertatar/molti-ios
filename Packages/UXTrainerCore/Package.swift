// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "UXTrainerCore",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(name: "UXTrainerCore", targets: ["UXTrainerCore"]),
    ],
    targets: [
        .target(
            name: "UXTrainerCore",
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
        .testTarget(
            name: "UXTrainerCoreTests",
            dependencies: ["UXTrainerCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
    ]
)
