// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "BackupCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "BackupCore", targets: ["BackupCore"])],
    targets: [
        .target(name: "BackupCore"),
        .testTarget(name: "BackupCoreTests", dependencies: ["BackupCore"]),
    ]
)
