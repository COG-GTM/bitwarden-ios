// swift-tools-version: 5.9

// External Swift packages for the Bazel build, resolved by rules_swift_package_manager.
// Versions must match the XcodeGen `packages:` in project-common.yml and project-bwk.yml.

import PackageDescription

let package = Package(
    name: "BitwardenBazelDeps",
    platforms: [
        .iOS(.v15),
        .watchOS(.v8),
    ],
    dependencies: [
        .package(url: "https://github.com/bitwarden/sdk-swift", revision: "b7e7be7e7f5adde3cafcb27d79fac80a53c5c3c8"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk", exact: "12.14.0"),
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", exact: "1.19.4"),
        .package(url: "https://github.com/nalexn/ViewInspector", exact: "0.10.3"),
        .package(url: "https://github.com/siteline/SwiftUI-Introspect", exact: "26.0.1"),
    ]
)
