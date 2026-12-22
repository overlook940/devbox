// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DevBox",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "DevBox",
            targets: ["DevBox"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0"),
        .package(url: "https://github.com/sindresorhus/LaunchAtLogin-Modern", from: "1.1.0")
    ],
    targets: [
        .executableTarget(
            name: "DevBox",
            dependencies: [
                "KeyboardShortcuts",
                .product(name: "LaunchAtLogin", package: "LaunchAtLogin-Modern")
            ],
            path: "Sources/DevBox",
            exclude: [
                "App/Info.plist"
            ]
        ),
        .testTarget(
            name: "DevBoxTests",
            dependencies: ["DevBox"],
            path: "Tests/DevBoxTests"
        )
    ]
)
