// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ScreenCap",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ScreenCap", targets: ["ScreenCap"]),
        .library(name: "ScreenCapKit", targets: ["ScreenCapKit"])
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "1.10.0"),
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0")
    ],
    targets: [
        .executableTarget(
            name: "ScreenCap",
            dependencies: ["ScreenCapKit", "KeyboardShortcuts", .product(name: "Sparkle", package: "Sparkle")],
            path: "App",
            exclude: ["Resources"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .target(
            name: "ScreenCapKit",
            path: "Packages/ScreenCapKit/Sources/ScreenCapKit",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("Vision"),
                .linkedFramework("CoreImage")
            ]
        ),
        .target(
            name: "ScreenCapTestSupport",
            path: "Tests/ScreenCapTestSupport"
        ),
        .testTarget(
            name: "ScreenCapKitTests",
            dependencies: ["ScreenCapKit", "ScreenCapTestSupport"],
            path: "Packages/ScreenCapKit/Tests/ScreenCapKitTests"
        ),
        .testTarget(
            name: "ScreenCapTests",
            dependencies: ["ScreenCap", "ScreenCapKit", "ScreenCapTestSupport"],
            path: "Tests/ScreenCapTests"
        )
    ],
    swiftLanguageModes: [.v6]
)
