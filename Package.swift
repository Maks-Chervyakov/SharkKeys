// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "SideButtonMapper",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "SideButtonMapper", targets: ["SideButtonMapper"]),
        .executable(name: "SideButtonMapperCoreChecks", targets: ["SideButtonMapperCoreChecks"]),
        .library(name: "SideButtonMapperCore", targets: ["SideButtonMapperCore"])
    ],
    targets: [
        .target(
            name: "SideButtonMapperCore",
            path: "Sources/SideButtonMapperCore"
        ),
        .executableTarget(
            name: "SideButtonMapper",
            dependencies: ["SideButtonMapperCore"],
            path: "Sources/SideButtonMapper"
        ),
        .executableTarget(
            name: "SideButtonMapperCoreChecks",
            dependencies: ["SideButtonMapperCore"],
            path: "Checks/SideButtonMapperCoreChecks"
        )
    ]
)
