import Foundation

/// One recurring amount in the currency chosen by the caller.
public struct Subscription: Identifiable, Equatable, Sendable {
    public enum Interval: String, Sendable {
        case weekly, monthly, yearly
    }

    public let id: UUID
    public let name: String
    public let amount: Decimal
    public let firstRenewal: Date
    public let interval: Interval

    public init(
        id: UUID = UUID(), name: String, amount: Decimal,
        firstRenewal: Date, interval: Interval
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.firstRenewal = firstRenewal
        self.interval = interval
    }
}
