// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "MeetingReporter",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "MeetingReporter", targets: ["MeetingReporter"]),
        .library(name: "RecorderCore", targets: ["RecorderCore"])
    ],
    targets: [
        // Pure logic: call detection, session naming, manifest, settings. No system APIs, fully unit-tested.
        .target(name: "RecorderCore"),
        // Menu bar app: ScreenCaptureKit + AVAudioEngine adapters and SwiftUI.
        .executableTarget(name: "MeetingReporter", dependencies: ["RecorderCore"]),
        .testTarget(name: "RecorderCoreTests", dependencies: ["RecorderCore"])
    ]
)
