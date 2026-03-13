// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FoolApp",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "FoolApp", targets: ["FoolApp"])
    ],
    targets: [
        .executableTarget(
            name: "FoolApp",
            path: "Sources/FoolApp"
        )
    ]
)
