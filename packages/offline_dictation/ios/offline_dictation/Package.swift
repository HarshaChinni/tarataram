// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "offline_dictation",
    platforms: [.iOS(.v17)],
    products: [.library(name: "offline-dictation", targets: ["offline_dictation"])],
    dependencies: [.package(name: "FlutterFramework", path: "../FlutterFramework")],
    targets: [
        .target(
            name: "offline_dictation",
            dependencies: [.product(name: "FlutterFramework", package: "FlutterFramework")],
            resources: [.process("PrivacyInfo.xcprivacy")]
        )
    ]
)
