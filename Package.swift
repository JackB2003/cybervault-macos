// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "CyberVault",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "CyberVault",
            path: "Sources/CyberVault"
        ),
        .testTarget(
            name: "CyberVaultTests",
            dependencies: ["CyberVault"],
            path: "Tests/CyberVaultTests"
        )
    ]
)
