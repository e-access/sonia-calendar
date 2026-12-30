import SubscriptionCalendar
import SwiftUI

@main
struct CalendarDemo: App {
    @State private var month = Sample.date(1)

    var body: some Scene {
        WindowGroup {
            SubscriptionCalendar(subscriptions: Sample.items, month: $month, currency: "USD")
                .tint(
                    Color(
                        uiColor: UIColor { traits in
                            traits.userInterfaceStyle == .dark
                                ? UIColor(red: 0.35, green: 0.89, blue: 0.79, alpha: 1)
                                : UIColor(red: 0, green: 0.36, blue: 0.34, alpha: 1)
                        }))
        }
    }
}

private enum Sample {
    static func date(_ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: 2027, month: 3, day: day, hour: 12))!
    }

    static let items = [
        Subscription(name: "Pool pass", amount: 12, firstRenewal: date(4), interval: .weekly),
        Subscription(name: "Field notes", amount: 6.50, firstRenewal: date(8), interval: .monthly),
        Subscription(name: "Studio space", amount: 29, firstRenewal: date(11), interval: .monthly),
        Subscription(name: "Photo storage", amount: 3.75, firstRenewal: date(11), interval: .monthly),
        Subscription(name: "Book club", amount: 18, firstRenewal: date(20), interval: .yearly),
        Subscription(name: "Community radio", amount: 5, firstRenewal: date(31), interval: .monthly),
    ]
}
