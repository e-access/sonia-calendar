// swift-tools-version: 6.2
import PackageDescription

let mainActor: [SwiftSetting] = [.defaultIsolation(MainActor.self)]

// Modules without UI also build on Linux, so their tests run in seconds without a Mac.
var products: [Product] = [
    .library(name: "SoniaCore", targets: ["SoniaCore"]),
    .library(name: "SoniaData", targets: ["SoniaData"]),
    .library(name: "SoniaAI", targets: ["SoniaAI"])
]
var targets: [Target] = [
    .target(name: "SoniaCore", swiftSettings: mainActor),
    .target(name: "SoniaData", dependencies: ["SoniaCore"], swiftSettings: mainActor),
    .target(name: "SoniaAI", dependencies: ["SoniaCore"], swiftSettings: mainActor),
    .testTarget(name: "SoniaCoreTests", dependencies: ["SoniaCore"])
]

#if !os(Linux)
products += [
    .library(name: "SoniaDesign", targets: ["SoniaDesign"]),
    .library(name: "SoniaFeatures", targets: ["SoniaFeatures"]),
    .library(name: "SubscriptionCalendar", targets: ["SubscriptionCalendar"])
]
targets += [
    .target(name: "SoniaDesign", dependencies: ["SoniaCore"], swiftSettings: mainActor),
    .target(name: "SoniaFeatures", dependencies: ["SoniaCore", "SoniaDesign"], swiftSettings: mainActor),
    .testTarget(name: "SoniaFeaturesTests", dependencies: ["SoniaCore", "SoniaDesign", "SoniaFeatures"]),
    // The original calendar, unchanged until its fork lands in SoniaDesign.
    .target(name: "SubscriptionCalendar", swiftSettings: mainActor + [.swiftLanguageMode(.v5)]),
    .testTarget(name: "SubscriptionCalendarTests", dependencies: ["SubscriptionCalendar"],
                swiftSettings: [.swiftLanguageMode(.v5)])
]
#endif

let package = Package(
    name: "SoniaCalendar",
    platforms: [.iOS("18.6")],
    products: products,
    targets: targets,
    swiftLanguageModes: [.v6]
)
