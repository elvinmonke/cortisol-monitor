// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CortisolMonitor",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "CortisolMonitor",
            path: "CortisolMonitor"
        )
    ]
)
