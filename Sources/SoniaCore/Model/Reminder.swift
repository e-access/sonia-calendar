import Foundation

nonisolated public struct Recurrence: Hashable, Codable, Sendable {
    public enum Unit: String, Codable, CaseIterable, Sendable {
        case day, week, month, year
    }

    public enum Anchor: String, Codable, CaseIterable, Sendable {
        /// Keeps the calendar date, counted from `Reminder.startsOn`.
        case fixedSchedule
        /// Counts from the day it was actually done. The default for every treatment.
        case lastDone
    }

    public enum End: Hashable, Codable, Sendable {
        case never
        /// The last day an occurrence may fall on.
        case on(CalendarDay)
        /// The total number of occurrences, including those already done.
        case after(count: Int)
    }

    /// At least 1.
    public var interval: Int
    public var unit: Unit
    public var anchor: Anchor
    public var end: End

    public init(every interval: Int, _ unit: Unit, anchor: Anchor = .lastDone, end: End = .never) {
        self.interval = interval
        self.unit = unit
        self.anchor = anchor
        self.end = end
    }
}

/// The months in which a seasonal reminder is active, both included. November to February wraps the year.
nonisolated public struct Season: Hashable, Codable, Sendable {
    public var firstMonth: Int
    public var lastMonth: Int

    public init(firstMonth: Int, lastMonth: Int) {
        self.firstMonth = firstMonth
        self.lastMonth = lastMonth
    }

    public func contains(month: Int) -> Bool {
        firstMonth <= lastMonth
            ? (firstMonth...lastMonth).contains(month)
            : month >= firstMonth || month <= lastMonth
    }
}

nonisolated public enum ReminderPattern: Hashable, Codable, Sendable {
    /// A monthly injection, a yearly booster.
    case repeating(Recurrence)
    /// A fixed number of doses, or a treatment that stops on a date. The recurrence must have an end.
    case course(Recurrence)
    /// Repeats only inside the season.
    case seasonal(Recurrence, Season)
    /// Falls once, on a “valid until” date.
    case expiry

    public var recurrence: Recurrence? {
        switch self {
        case .repeating(let rule), .course(let rule), .seasonal(let rule, _): rule
        case .expiry: nil
        }
    }
}

/// When the phone speaks up. The defaults are starting values that the research could not source.
nonisolated public struct ReminderAlerts: Hashable, Codable, Sendable {
    /// Days before the due date. 0 is the day itself.
    public var leadDays: [Int]
    /// One further alert this many days after the due date when it is still open.
    public var overdueAfterDays: Int?
    /// One repeat on the same day, for medicine given at set times.
    public var repeatAfterMinutes: Int?

    public init(leadDays: [Int], overdueAfterDays: Int? = nil, repeatAfterMinutes: Int? = nil) {
        self.leadDays = leadDays
        self.overdueAfterDays = overdueAfterDays
        self.repeatAfterMinutes = repeatAfterMinutes
    }

    public static let appointment = Self(leadDays: [21, 2], overdueAfterDays: 1)
    public static let rabiesExpiry = Self(leadDays: [60, 30, 7])
    public static let atHome = Self(leadDays: [0], overdueAfterDays: 1)
    public static let dailyMedicine = Self(leadDays: [0], repeatAfterMinutes: 60)
}

nonisolated public struct Reminder: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<Reminder>

    /// Where the next date came from. The app always shows it.
    public enum DateSource: String, Codable, CaseIterable, Sendable {
        case owner
        case vet
        case passport
        case leaflet
        case typicalInterval

        /// A lower rank wins when two sources give a different date.
        public var rank: Int {
            switch self {
            case .owner, .vet: 0
            case .passport, .leaflet: 1
            case .typicalInterval: 2
            }
        }
    }

    public enum Giver: String, Codable, CaseIterable, Sendable {
        case vet, home
    }

    public let id: ID
    public var animalID: Animal.ID
    public var title: String
    public var typeID: RecordType.ID
    public var product: String?
    public var reason: String?
    public var pattern: ReminderPattern
    /// The first occurrence. A fixed schedule counts from it.
    public var startsOn: CalendarDay
    public var lastDone: CalendarDay?
    /// Nil once the series has ended.
    public var nextDue: CalendarDay?
    /// Empty when it only has a date. Medicine given twice a day has two.
    public var times: [TimeOfDay]
    public var dateSource: DateSource
    /// The date of the document or leaflet behind the next date, for “From your vet, 12 March”.
    public var dateSourceDay: CalendarDay?
    /// False for a date that Claude read or that comes from a typical interval, until the owner taps to confirm.
    public var isConfirmed: Bool
    public var alerts: ReminderAlerts
    public var givenBy: Giver
    /// Set after a logged side effect: ask the vet before the next dose.
    public var asksVetFirst: Bool
    public var sourceRecordID: HealthRecord.ID?
    public var documentID: Document.ID?
    public var isActive: Bool
    public var notes: String

    public init(id: ID = ID(), animalID: Animal.ID, title: String, typeID: RecordType.ID, product: String? = nil,
                reason: String? = nil, pattern: ReminderPattern, startsOn: CalendarDay, lastDone: CalendarDay? = nil,
                nextDue: CalendarDay?, times: [TimeOfDay] = [], dateSource: DateSource,
                dateSourceDay: CalendarDay? = nil, isConfirmed: Bool, alerts: ReminderAlerts, givenBy: Giver,
                asksVetFirst: Bool = false, sourceRecordID: HealthRecord.ID? = nil, documentID: Document.ID? = nil,
                isActive: Bool = true, notes: String = "") {
        self.id = id
        self.animalID = animalID
        self.title = title
        self.typeID = typeID
        self.product = product
        self.reason = reason
        self.pattern = pattern
        self.startsOn = startsOn
        self.lastDone = lastDone
        self.nextDue = nextDue
        self.times = times
        self.dateSource = dateSource
        self.dateSourceDay = dateSourceDay
        self.isConfirmed = isConfirmed
        self.alerts = alerts
        self.givenBy = givenBy
        self.asksVetFirst = asksVetFirst
        self.sourceRecordID = sourceRecordID
        self.documentID = documentID
        self.isActive = isActive
        self.notes = notes
    }

    /// A proposal shows on the calendar but never sends a notification.
    /// The scheduler must also leave out archived animals, which a reminder cannot see.
    public var sendsNotifications: Bool { isActive && isConfirmed && nextDue != nil }
}

/// One answer to one occurrence. Events are history and are only ever added.
nonisolated public struct ReminderEvent: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<ReminderEvent>

    public enum Answer: Hashable, Codable, Sendable {
        /// The day it was actually given, which can differ from the due date.
        case done(on: CalendarDay)
        case snoozed(until: Date)
        /// The reminder stays due.
        case couldNotGive
        case askVet
        case skipped
    }

    public let id: ID
    public let reminderID: Reminder.ID
    public let dueOn: CalendarDay
    public let dueTime: TimeOfDay?
    public let answer: Answer
    public let loggedAt: Date
    /// The record that proves it was done.
    public let recordID: HealthRecord.ID?
    public let note: String?

    public init(id: ID = ID(), reminderID: Reminder.ID, dueOn: CalendarDay, dueTime: TimeOfDay? = nil,
                answer: Answer, loggedAt: Date, recordID: HealthRecord.ID? = nil, note: String? = nil) {
        self.id = id
        self.reminderID = reminderID
        self.dueOn = dueOn
        self.dueTime = dueTime
        self.answer = answer
        self.loggedAt = loggedAt
        self.recordID = recordID
        self.note = note
    }
}
