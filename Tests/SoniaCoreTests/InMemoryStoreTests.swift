import Foundation
import SoniaCore
import Testing

/// Written against the protocols, so the SQLite stores can be held to the same rules.
struct InMemoryStoreTests {
    private let services = SoniaServices.sample()
    private let animalID = SampleData.dog.id
    private let dog = AnimalScope.animal(SampleData.dog.id)
    private let cat = AnimalScope.animal(SampleData.cat.id)

    @Test func recordsAreFilteredAndNewestFirst() async throws {
        let all = try await services.records.records(RecordQuery(dog))
        #expect(all.count == 30)
        #expect(all.map(\.date) == all.map(\.date).sorted(by: >))
        let blood = try await services.records.records(
            RecordQuery(dog, typeIDs: [.bloodTest], from: CalendarDay("2024-10-07"), to: CalendarDay("2025-10-13")))
        #expect(blood.map(\.date.iso) == ["2025-10-13", "2024-10-07"])
        #expect(try await services.records.records(RecordQuery(.animal(Animal.ID()))).isEmpty)
    }

    @Test func labSeriesIsOldestFirst() async throws {
        let points = try await services.records.labSeries("creatinine", dog, from: nil, to: nil)
        #expect(points.map(\.result.value) == [92, 104, 128, 117])
        #expect(points.map(\.result.flag) == [.normal, .normal, .high, .normal])
    }

    @Test func deletingADocumentKeepsItsRecords() async throws {
        let records = try await services.records.records(RecordQuery(dog))
        let record = try #require(records.first { $0.title == "Hip X-ray" })
        let documentID = try #require(record.documentID)
        try await services.documents.delete(documentID)
        #expect(try await services.documents.pages(of: documentID).isEmpty)
        let kept = try #require(try await services.records.record(record.id))
        #expect(kept.documentID == nil)
    }

    @Test func deletingARecordKeepsItsReminder() async throws {
        let reminder = try #require(try await services.reminders.reminders(dog).first { $0.title == "Arthritis shot" })
        try await services.records.delete(try #require(reminder.sourceRecordID))
        #expect(try await services.reminders.reminder(reminder.id)?.sourceRecordID == nil)
        #expect(try await services.reminders.reminder(reminder.id) != nil)
    }

    @Test func theSameFileIsImportedOnce() async throws {
        let file = DocumentImport(source: .file, data: Data("scan".utf8), mediaType: "application/pdf",
                                  pageCount: 1)
        guard case .added(let document) = try await services.documents.add(file) else {
            Issue.record("The first import must add the document")
            return
        }
        #expect(document.status == .new)
        #expect(try await services.documents.file(at: document.filePath) == file.data)
        #expect(try await services.documents.add(file) == .duplicate(document))

        let page = DocumentPage(id: .init(documentID: document.id, number: 1), text: "Hello")
        let saved = try await services.documents.save(page, image: Data([1, 2]))
        #expect(try await services.documents.file(at: #require(saved.imagePath)) == Data([1, 2]))
        try await services.documents.delete(document.id)
        await #expect(throws: StoreError.notFound) { try await services.documents.file(at: document.filePath) }
    }

    @Test func remindersAreSortedByDueDate() async throws {
        let reminders = try await services.reminders.reminders(dog)
        #expect(reminders.first?.title == "Tick and flea tablet")
        #expect(reminders.last?.nextDue == nil)
    }

    @Test func anAnswerUpdatesTheReminder() async throws {
        var reminder = try #require(try await services.reminders.reminders(dog).first)
        let given = SampleData.today
        let event = ReminderEvent(reminderID: reminder.id, dueOn: try #require(reminder.nextDue), answer: .done(on: given),
                                  loggedAt: given.date(in: .current))
        reminder.lastDone = given
        reminder.nextDue = given.adding(days: 30)
        try await services.reminders.log(event, updating: reminder)
        #expect(try await services.reminders.reminder(reminder.id) == reminder)
        #expect(try await services.reminders.events(for: reminder.id).last == event)

        let other = try #require(try await services.reminders.reminders(dog).first { $0.id != reminder.id })
        await #expect(throws: StoreError.self) { try await services.reminders.log(event, updating: other) }
    }

    @Test func aChatKeepsItsMessagesInOrder() async throws {
        let chat = Chat(animalID: animalID, title: "Shots", startedAt: .now)
        try await services.chats.save(chat)
        let messages = ["One", "Two", "Three"].map {
            ChatMessage(chatID: chat.id, message: LLMMessage(role: .user, content: [.text($0)]), createdAt: .now)
        }
        for message in messages { try await services.chats.append(message) }
        #expect(try await services.chats.messages(in: chat.id) == messages)
        await #expect(throws: StoreError.self) { try await services.chats.append(messages[0]) }
        try await services.chats.delete(chat.id)
        #expect(try await services.chats.messages(in: chat.id).isEmpty)
    }

    @Test func searchFindsRecordsAndPages() async throws {
        let hits = try await services.search.search(SearchQuery(dog, text: "CONTROLE arthrose"))
        #expect(hits.contains { if case .record = $0.source { true } else { false } })
        #expect(hits.contains { if case .page = $0.source { true } else { false } })
        let typed = try await services.search.search(SearchQuery(dog, text: "arthritis", typeIDs: [.imaging]))
        #expect(typed.allSatisfy { $0.date?.iso == "2025-04-28" } && !typed.isEmpty)
        #expect(try await services.search.search(SearchQuery(dog, text: "  ")).isEmpty)
        #expect(try await services.search.search(SearchQuery(dog, text: "a", limit: 3)).count == 3)
    }

    @Test func aNewTypeCanBeAddedAndUsed() async throws {
        let type = RecordType(id: .init(rawValue: "physio"), name: "Physiotherapy", symbol: "figure.walk",
                              color: 0x336699, guidance: "Physiotherapy sessions.")
        let record = HealthRecord(animalID: animalID, typeID: type.id, date: SampleData.today, title: "Pool session")
        await #expect(throws: StoreError.notFound) { try await services.records.save(record) }
        try await services.records.save(type)
        #expect(try await services.records.recordTypes().last == type)
        try await services.records.save(record)
        #expect(try await services.records.record(record.id) == record)
    }

    @Test(.timeLimit(.minutes(1))) func everyObserverHearsAWrite() async throws {
        let first = await services.animals.changes()
        let second = await services.animals.changes()
        var animal = SampleData.dog
        animal.name = "Nova"
        try await services.animals.save(animal)
        for stream in [first, second] {
            var iterator = stream.makeAsyncIterator()
            #expect(await iterator.next() != nil)
        }
        #expect(try await services.animals.animals() == [animal, SampleData.cat])
    }

    @Test func deletingAnAnimalLeavesTheOthersAlone() async throws {
        let documents = try await services.documents.documents(dog)
        let shared = try #require(documents.first { $0.date?.iso == "2026-12-28" })
        let own = try #require(documents.first { $0.date?.iso == "2026-12-04" })
        try await services.chats.save(Chat(animalID: animalID, title: "Shots", startedAt: .now))
        try await services.animals.delete(animalID)
        #expect(try await services.animals.animals() == [SampleData.cat])
        #expect(try await services.records.records(RecordQuery(dog)).isEmpty)
        #expect(try await services.documents.documents(dog).isEmpty)
        #expect(try await services.documents.pages(of: own.id).isEmpty)
        #expect(try await services.documents.document(shared.id) == shared)
        #expect(try await services.reminders.reminders(dog).isEmpty)
        #expect(try await services.chats.chats(dog).isEmpty)
        #expect(try await services.records.records(RecordQuery(cat)).count == 8)
        #expect(try await services.reminders.reminders(cat).count == 1)
    }

    @Test func aFirstLaunchHasNoAnimal() async throws {
        let empty = SoniaServices.inMemory(.empty)
        #expect(try await empty.animals.animals().isEmpty)
        #expect(try await empty.records.recordTypes() == RecordType.builtIn)
    }

    @Test func aScanWithoutRecordsBelongsToNobody() async throws {
        let all = try await services.documents.documents(.all)
        let failed = try #require(all.first { $0.status == .failed })
        #expect(try await !services.documents.documents(dog).contains(failed))
        #expect(try await !services.documents.documents(cat).contains(failed))
    }

    @Test func animalsCanBeReorderedAndArchived() async throws {
        try await services.animals.reorder([SampleData.cat.id, SampleData.dog.id])
        #expect(try await services.animals.animals().map(\.name) == ["Miso", "Biscuit"])
        await #expect(throws: StoreError.self) { try await services.animals.reorder([SampleData.cat.id]) }

        var archived = SampleData.dog
        archived.archivedAt = Date(timeIntervalSince1970: 1_800_000_000)
        try await services.animals.save(archived)
        #expect(try await services.animals.animals().contains(archived))
        #expect(try await services.records.records(RecordQuery(dog)).count == 30)
    }

    @Test func searchAcrossAllAnimalsSaysWhoseItIs() async throws {
        let hits = try await services.search.search(SearchQuery(.all, text: "December invoice"))
        let records = hits.filter { if case .record = $0.source { true } else { false } }
        #expect(Set(records.map(\.animalIDs)) == [[SampleData.dog.id], [SampleData.cat.id]])
        let own = try await services.search.search(SearchQuery(cat, text: "Arthritis"))
        #expect(own.isEmpty)
    }
}
