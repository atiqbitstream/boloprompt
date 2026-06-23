// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Bolo",
    platforms: [.macOS(.v14)],
    dependencies: [
        // On-device Whisper (Large-v3) on the Apple Neural Engine.
        .package(url: "https://github.com/argmaxinc/WhisperKit.git", from: "0.9.0"),
        // Tiny Carbon-based global hotkey wrapper.
        .package(url: "https://github.com/soffes/HotKey", from: "0.2.0"),
    ],
    targets: [
        .executableTarget(
            name: "Bolo",
            dependencies: [
                .product(name: "WhisperKit", package: "WhisperKit"),
                "HotKey",
            ]
        )
    ]
)
