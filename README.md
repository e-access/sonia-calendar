# Subscription Calendar

A SwiftUI month view for recurring costs. Pass in a list of subscriptions and a binding to the visible month. Tap a marked date to see what renews together, or swipe the grid to browse months.

<p align="center">
  <img src="Docs/light.png" width="30%" alt="March calendar with a scheduled total of $110.25">
  <img src="Docs/detail.png" width="30%" alt="March 11 detail showing three renewals totaling $44.75">
  <img src="Docs/dark.png" width="30%" alt="Calendar and renewal list in dark mode">
</p>

## Try the demo

Open [CalendarDemo.xcodeproj](Demo/CalendarDemo.xcodeproj) in Xcode, select **CalendarDemo** and an iPhone simulator, then press **Run**. The demo opens March 2027 with six fictional subscriptions. Tap **11** for the shared date. Swipe left to see the March 31 renewal move to April 30.

The project references the local package. No account, signing team, project generator or network access is needed to run it on an installed simulator.

## Add the view

Use Swift 6 and iOS 17 or later. In Xcode, add `https://github.com/zhast/subscription-calendar` as a package dependency on the `main` branch. Link the **SubscriptionCalendar** product to your app.

```swift
import SubscriptionCalendar
import SwiftUI

struct ScheduleView: View {
    @State private var month = Date()
    private let plans = [
        Subscription(name: "Studio", amount: 29, firstRenewal: Date(), interval: .monthly)
    ]

    var body: some View {
        SubscriptionCalendar(subscriptions: plans, month: $month, currency: "USD")
            .tint(.indigo)
    }
}
```

The view owns its vertical scrolling and uses the environment’s locale, time zone and tint. Supply a unique, stable ID per subscription when rebuilding data. Use one currency for all amounts. The currency code controls formatting only. The demo labels are in English.

## Scheduling rules

- The first renewal is included. Weekly renewals follow local calendar days across daylight saving changes.
- Monthly and yearly renewals use the last available day when necessary. The original day returns as soon as it exists again, including February 29.
- Totals include every occurrence in the visible Gregorian month. A weekly subscription can contribute five times. Dots indicate up to three renewals per day. Open the date for the complete list.
- At accessibility text sizes, a chronological list replaces the grid. Month buttons and day details remain available.

Use the Foundation model independently on iOS 17+ or macOS 14+.

```swift
let page = RenewalMonth(containing: month, subscriptions: plans)
let total = page.total
let busyDays = page.days.filter { $0.subscriptions.count > 1 }
```

The host app handles editing and storage. This package has no network calls, payment integration, analytics or third-party dependencies.

## Test

Run `swift test` from the repository root for the scheduling tests. For the UI tests, open the demo project and press **⌘U** on an iPhone simulator. They cover month buttons, swipes, the shared-date sheet and the large-text list.

## Origin and license

This standalone implementation explores the subscription scheduling behavior used in OpenRenewals. Its layout and Swift code were written for this package. The screenshots show the included demo with fictional data. The package contains no production app code, service logos, external mockups or bundled artwork. Navigation symbols are rendered by the system at runtime.

[MIT](LICENSE) covers the code and documentation in this repository.
