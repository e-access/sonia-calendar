// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SubscriptionCalendar",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SubscriptionCalendar", targets: ["SubscriptionCalendar"])
    ],
    targets: [
        .target(name: "SubscriptionCalendar"),
        .testTarget(name: "SubscriptionCalendarTests", dependencies: ["SubscriptionCalendar"])
    ]
)
