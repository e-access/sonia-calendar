import Foundation
import SoniaCore
import Testing

struct SampleDataTests {
    private let data = SampleData.sample

    @Test func hasThirtyRecordsOfEveryType() {
        let history = data.records.filter { $0.animalID == SampleData.dog.id }
        #expect(history.count == 30)
        #expect(data.records.filter { $0.animalID == SampleData.cat.id }.count == 8)
        #expect(Set(history.map(\.typeID)) == Set(RecordType.builtIn.map(\.id)))
        #expect(history.map(\.date) == history.map(\.date).sorted())
        #expect(data.records.allSatisfy { $0.date <= SampleData.today })
        #expect(data.records.allSatisfy { $0.title.split(separator: " ").count <= 6 })
    }

    @Test func idsAreUnique() {
        #expect(Set(data.records.map(\.id)).count == data.records.count)
        #expect(Set(data.documents.map(\.id)).count == data.documents.count)
        #expect(Set(data.documents.map(\.sha256)).count == data.documents.count)
        #expect(Set(data.pages.map(\.id)).count == data.pages.count)
        let labs = data.records.flatMap(\.labResults)
        #expect(Set(labs.map(\.id)).count == labs.count)
    }

    @Test func everyLinkLeadsSomewhere() {
        let pages = Set(data.pages.map(\.id))
        for record in data.records {
            guard let documentID = record.documentID else {
                #expect(record.pages.isEmpty)
                continue
            }
            #expect(!record.pages.isEmpty)
            #expect(record.pages.allSatisfy { pages.contains(.init(documentID: documentID, number: $0)) })
        }
        for document in data.documents {
            #expect(data.pages.filter { $0.id.documentID == document.id }.count == document.pageCount)
        }
        // The linked record is the one the reminder is about.
        for reminder in data.reminders {
            guard let id = reminder.sourceRecordID else { continue }
            let record = data.records.first { $0.id == id }
            #expect(record?.typeID == reminder.typeID)
            #expect(record?.documentID == reminder.documentID || reminder.documentID == nil)
        }
        for event in data.events {
            #expect(data.reminders.contains { $0.id == event.reminderID })
            guard let id = event.recordID, case .done(let day) = event.answer else { continue }
            #expect(data.records.first { $0.id == id }?.date == day)
        }
    }

    @Test func remindersShowEveryState() {
        let entries = data.reminders.compactMap { reminder in
            RecordType.builtIn.first { $0.id == reminder.typeID }
                .flatMap { ReminderEntry(next: reminder, type: $0, today: SampleData.today) }
        }
        #expect(Set(entries.map(\.state)) == [.due, .overdue, .proposed])
        #expect(entries.count == data.reminders.count - 1, "The finished course has no next entry")
        #expect(entries.first { $0.title == "Arthritis shot" }.map { SampleData.today.days(until: $0.day) } == 5)
        #expect(data.reminders.allSatisfy { !$0.sendsNotifications || $0.isConfirmed })
    }

    @Test func survivesARoundTrip() throws {
        #expect(try SoniaJSON.decode([HealthRecord].self, from: SoniaJSON.encode(data.records)) == data.records)
        #expect(try SoniaJSON.decode([Document].self, from: SoniaJSON.encode(data.documents)) == data.documents)
        #expect(try SoniaJSON.decode([Reminder].self, from: SoniaJSON.encode(data.reminders)) == data.reminders)
        #expect(try SoniaJSON.decode([ReminderEvent].self, from: SoniaJSON.encode(data.events)) == data.events)
    }
}
