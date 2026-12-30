import Foundation
import SubscriptionCalendar
import Testing

private let utc = TimeZone.gmt

private func date(_ year: Int, _ month: Int, _ day: Int, zone: TimeZone = utc) -> Date {
    Calendar(identifier: .gregorian).date(
        from: DateComponents(
            timeZone: zone, year: year, month: month, day: day, hour: 12
        ))!
}

private func schedule(_ start: Date, _ interval: Subscription.Interval, amount: Decimal = 10) -> Subscription
{
    Subscription(name: "Sample", amount: amount, firstRenewal: start, interval: interval)
}

private func due(_ item: Subscription, _ year: Int, _ month: Int, zone: TimeZone = utc) -> [Int] {
    let page = RenewalMonth(
        containing: date(year, month, 1, zone: zone), subscriptions: [item], timeZone: zone)
    return page.days.enumerated().compactMap { index, day in day.subscriptions.isEmpty ? nil : index + 1 }
}

@Test func emptyLeapMonth() {
    let page = RenewalMonth(containing: date(2028, 2, 20), subscriptions: [], timeZone: utc)
    #expect(page.days.count == 29)
    #expect(page.total == 0)
}

@Test func monthEndRecovers() {
    let item = schedule(date(2027, 1, 31), .monthly)
    #expect(due(item, 2027, 2) == [28])
    #expect(due(item, 2027, 3) == [31])
    #expect(due(item, 2027, 4) == [30])
    #expect(due(item, 2028, 2) == [29])
}

@Test func annualLeapDayRecovers() {
    let item = schedule(date(2024, 2, 29), .yearly)
    #expect(due(item, 2025, 2) == [28])
    #expect(due(item, 2025, 3).isEmpty)
    #expect(due(item, 2028, 2) == [29])
}

@Test func firstDayIsInclusive() {
    for interval in [Subscription.Interval.weekly, .monthly, .yearly] {
        let item = schedule(date(2027, 1, 29), interval)
        #expect(due(item, 2026, 12).isEmpty)
        #expect(due(item, 2027, 1) == [29])
    }
}

@Test func weeklyAcrossYear() {
    let item = schedule(date(2026, 12, 25), .weekly)
    #expect(due(item, 2027, 1) == [1, 8, 15, 22, 29])
}

@Test func daylightSaving() throws {
    let zone = try #require(TimeZone(identifier: "America/New_York"))
    let item = schedule(date(2027, 3, 7, zone: zone), .weekly)
    #expect(due(item, 2027, 3, zone: zone) == [7, 14, 21, 28])
    #expect(due(item, 2027, 11, zone: zone) == [7, 14, 21, 28])
}

@Test func sameDayRetainsOrderAndPrecision() {
    let start = date(2027, 1, 12)
    let items = [schedule(start, .monthly, amount: 1.15), schedule(start, .yearly, amount: 2.20)]
    let page = RenewalMonth(containing: start, subscriptions: items, timeZone: utc)
    #expect(page.days[11].subscriptions == items)
    #expect(page.days[11].total == 3.35)
    #expect(page.total == 3.35)
}
