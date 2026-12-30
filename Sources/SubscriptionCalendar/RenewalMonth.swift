import Foundation

/// A Gregorian month, including days without renewals. Dates use the supplied time zone.
public struct RenewalMonth: Sendable {
    public struct Day: Identifiable, Sendable {
        public let date: Date
        public let subscriptions: [Subscription]
        public var id: Date { date }
        public var total: Decimal { subscriptions.reduce(0) { $0 + $1.amount } }
    }

    public let days: [Day]
    public var total: Decimal { days.reduce(0) { $0 + $1.total } }

    public init(containing date: Date, subscriptions: [Subscription], timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard let month = calendar.dateInterval(of: .month, for: date),
            let range = calendar.range(of: .day, in: .month, for: date)
        else {
            days = []
            return
        }

        let starts = subscriptions.map { calendar.startOfDay(for: $0.firstRenewal) }
        let monthNumber = calendar.component(.month, from: date)
        var result: [Day] = []
        var cursor = month.start
        while cursor < month.end {
            let number = calendar.component(.day, from: cursor)
            let matches = zip(subscriptions, starts).compactMap { item, start -> Subscription? in
                guard cursor >= start else { return nil }
                switch item.interval {
                case .weekly:
                    // Compare local dates rather than seconds across daylight saving changes.
                    let elapsed = calendar.dateComponents([.day], from: start, to: cursor).day
                    return elapsed?.isMultiple(of: 7) == true ? item : nil
                case .monthly, .yearly:
                    if item.interval == .yearly && calendar.component(.month, from: start) != monthNumber {
                        return nil
                    }
                    // Always clamp the original day, so February cannot shift later renewals.
                    let anchor = calendar.component(.day, from: start)
                    return number == min(anchor, range.count) ? item : nil
                }
            }
            result.append(Day(date: cursor, subscriptions: matches))
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor), next > cursor else { break }
            cursor = calendar.startOfDay(for: next)
        }
        days = result
    }
}
