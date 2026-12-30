import Foundation

/// What the calendar draws. It knows nothing about records, reminders or the database.
nonisolated public protocol CalendarEntry: Sendable {
    var id: CalendarEntryID { get }
    var animalID: Animal.ID { get }
    var day: CalendarDay { get }
    var type: RecordType { get }
    var title: String { get }
    /// One line for the day card.
    var summary: String? { get }
    var state: CalendarEntryState { get }
}

nonisolated public enum CalendarEntryID: Hashable, Sendable {
    case record(HealthRecord.ID)
    /// A reminder has one entry per occurrence.
    case reminder(Reminder.ID, CalendarDay)
}

nonisolated public enum CalendarEntryState: String, CaseIterable, Sendable {
    /// It happened. A solid sticker.
    case recorded
    /// A reminder that was marked done. A solid sticker.
    case done
    /// An outlined sticker.
    case due
    /// An outlined sticker with a small red dot.
    case overdue
    /// A date nobody has confirmed yet. A dashed sticker.
    case proposed
}

nonisolated public struct RecordEntry: CalendarEntry, Hashable {
    public let record: HealthRecord
    public let type: RecordType

    public init(record: HealthRecord, type: RecordType) {
        self.record = record
        self.type = type
    }

    public var id: CalendarEntryID { .record(record.id) }
    public var animalID: Animal.ID { record.animalID }
    public var day: CalendarDay { record.date }
    public var title: String { record.title }
    public var summary: String? { record.summary.isEmpty ? nil : record.summary }
    public var state: CalendarEntryState { .recorded }
}

/// One occurrence of a reminder.
nonisolated public struct ReminderEntry: CalendarEntry, Hashable {
    public let reminder: Reminder
    public let day: CalendarDay
    public let type: RecordType
    public let state: CalendarEntryState

    public init(reminder: Reminder, day: CalendarDay, type: RecordType, state: CalendarEntryState) {
        self.reminder = reminder
        self.day = day
        self.type = type
        self.state = state
    }

    /// The open occurrence. Nil when the reminder has ended or is switched off.
    public init?(next reminder: Reminder, type: RecordType, today: CalendarDay) {
        guard reminder.isActive, let due = reminder.nextDue else { return nil }
        let state: CalendarEntryState = if !reminder.isConfirmed { .proposed }
            else if due < today { .overdue }
            else { .due }
        self.init(reminder: reminder, day: due, type: type, state: state)
    }

    public var id: CalendarEntryID { .reminder(reminder.id, day) }
    public var animalID: Animal.ID { reminder.animalID }
    public var title: String { reminder.title }
    public var summary: String? { reminder.product ?? reminder.reason }
}
