// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "SharkKeys",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "SharkKeys", targets: ["SharkKeys"]),
        .executable(name: "SharkKeysCoreChecks", targets: ["SharkKeysCoreChecks"]),
        .library(name: "SharkKeysCore", targets: ["SharkKeysCore"])
    ],
    targets: [
        .target(
            name: "SharkKeysCore",
            path: "Sources/SharkKeysCore"
        ),
        .executableTarget(
            name: "SharkKeys",
            dependencies: ["SharkKeysCore"],
            path: "Sources/SharkKeys"
        ),
        .executableTarget(
            name: "SharkKeysCoreChecks",
            dependencies: ["SharkKeysCore"],
            path: "Checks/SharkKeysCoreChecks"
        )
    ]
)
