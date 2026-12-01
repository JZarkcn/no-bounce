// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DockFocus",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "DockFocus",
            path: "Sources/DockFocus",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ServiceManagement"),
            ]
        )
    ]
)
