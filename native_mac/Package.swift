// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AudioPipe",
    platforms: [
        .macOS(.v14),
    ],
    targets: [
        .executableTarget(
            name: "AudioPipe",
            path: ".",
            exclude: ["build.sh"]
        ),
    ]
)
