// swift-tools-version:5.7
import Foundation
import PackageDescription

// whisper.cpp is built by scripts/build-native.sh into Vendor/. Without it the package still builds and the
// pure core can be tested; the app then reports that speech recognition is unavailable.
let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let hasWhisper = FileManager.default.fileExists(atPath: root.appendingPathComponent("Vendor/whisper.xcframework").path)

var appDependencies: [Target.Dependency] = ["RecorderCore"]
var extraTargets: [Target] = []
if hasWhisper {
    extraTargets.append(.binaryTarget(name: "whisper", path: "Vendor/whisper.xcframework"))
    appDependencies.append("whisper")
}

let package = Package(
    name: "MeetingReporter",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "MeetingReporter", targets: ["MeetingReporter"]),
        .library(name: "RecorderCore", targets: ["RecorderCore"])
    ],
    targets: [
        // Pure logic: call detection, session naming, manifest, pipeline state, prompts, retention. Fully unit-tested.
        .target(name: "RecorderCore"),
        // Menu bar app: ScreenCaptureKit, AVAudioEngine, whisper.cpp, llama-server adapters and SwiftUI.
        .executableTarget(name: "MeetingReporter", dependencies: appDependencies),
        .testTarget(name: "RecorderCoreTests", dependencies: ["RecorderCore"])
    ] + extraTargets
)
