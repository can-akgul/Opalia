// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "OpaliaCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "OpaliaCore", targets: ["OpaliaCore"])],
    targets: [
        .target(name: "OpaliaCore"),
        .testTarget(name: "OpaliaCoreTests", dependencies: ["OpaliaCore"]),
    ]
)
