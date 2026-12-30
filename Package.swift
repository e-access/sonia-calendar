// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SubscriptionCalendar",
    platforms: [.iOS("18.6")],
    products: [
        .library(name: "SubscriptionCalendar", targets: ["SubscriptionCalendar"])
    ],
    targets: [
        .target(name: "SubscriptionCalendar", swiftSettings: [.defaultIsolation(MainActor.self)]),
        .testTarget(name: "SubscriptionCalendarTests", dependencies: ["SubscriptionCalendar"])
    ],
    swiftLanguageModes: [.v5]
)
