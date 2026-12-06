// swift-tools-version:5.9
// Drift for macOS: a native AppKit + WebKit shell around the same web pages (new tab, settings, docs) as Drift for Windows.
// Build the app bundle and the .dmg with build-mac.sh (it copies ../Drift/web into the app).
import PackageDescription

let package = Package(
    name: "Drift",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Drift",
            path: "Sources/Drift",
            linkerSettings: [.linkedLibrary("sqlite3")]
        ),
    ]
)
