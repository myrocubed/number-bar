// swift-tools-version:5.9
import PackageDescription

// only used to run the tests, the app is built from project.yml
let package = Package(
    name: "NumberBarCore",
    targets: [
        .target(name: "NumberBarCore", path: "Core"),
        .testTarget(name: "NumberBarCoreTests", dependencies: ["NumberBarCore"], path: "CoreTests"),
    ]
)
