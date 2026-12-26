// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "unfinder",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "unfinder", targets: ["unfinder"])
    ],
    targets: [
        .executableTarget(
            name: "unfinder",
            path: "Sources/unfinder"
        )
    ]
)
