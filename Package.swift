// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "NoBounce",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "NoBounce",
            path: "Sources/NoBounce",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ServiceManagement"),
            ]
        )
    ]
)
