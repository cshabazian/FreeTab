// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AltTabPro",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "FreeTab", targets: ["AltTabPro"])
    ],
    targets: [
        .executableTarget(
            name: "AltTabPro",
            path: "Sources/AltTabPro",
            resources: []
        )
    ]
)
