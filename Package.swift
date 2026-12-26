// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "finder-autoquit",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "finder-autoquit", targets: ["finder-autoquit"])
    ],
    targets: [
        .executableTarget(
            name: "finder-autoquit",
            path: "Sources/finder-autoquit"
        )
    ]
)
