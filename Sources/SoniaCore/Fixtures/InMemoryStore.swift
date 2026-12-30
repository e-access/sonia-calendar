import Foundation

/// All stores in one actor, for previews, tests and screens that wait for the real data layer.
/// It follows the documented rules of the protocols and keeps nothing after the app closes.
public actor InMemoryStore {
    private var animalList: [Animal]
    private var types: [RecordType] = RecordType.builtIn
    private var recordsByID: [HealthRecord.ID: HealthRecord]
    private var documentsByID: [Document.ID: Document]
    private var pagesByID: [DocumentPage.ID: DocumentPage]
    private var remindersByID: [Reminder.ID: Reminder]
    private var eventList: [ReminderEvent]
    private var chatsByID: [Chat.ID: Chat] = [:]
    private var messageList: [ChatMessage] = []
    private var files: [String: Data] = [:]
    private var observers: [UUID: AsyncStream<Void>.Continuation] = [:]

    public init(_ data: SampleData = .empty) {
        animalList = data.animals
        recordsByID = Dictionary(uniqueKeysWithValues: data.records.map { ($0.id, $0) })
        documentsByID = Dictionary(uniqueKeysWithValues: data.documents.map { ($0.id, $0) })
        pagesByID = Dictionary(uniqueKeysWithValues: data.pages.map { ($0.id, $0) })
        remindersByID = Dictionary(uniqueKeysWithValues: data.reminders.map { ($0.id, $0) })
        eventList = data.events
    }

    public func changes() -> AsyncStream<Void> {
        let id = UUID()
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        observers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.forget(id) }
        }
        return stream
    }

    private func forget(_ id: UUID) {
        observers[id] = nil
    }

    private func announce() {
        for observer in observers.values { observer.yield() }
    }

    private func requireAnimal(_ id: Animal.ID) throws {
        guard animalList.contains(where: { $0.id == id }) else { throw StoreError.notFound }
    }
}

extension InMemoryStore: AnimalStore {
    public func animals() -> [Animal] {
        animalList.sorted { ($0.sortOrder, $0.id.description) < ($1.sortOrder, $1.id.description) }
    }

    public func save(_ animal: Animal) {
        if let index = animalList.firstIndex(where: { $0.id == animal.id }) { animalList[index] = animal }
        else { animalList.append(animal) }
        announce()
    }

    public func reorder(_ ids: [Animal.ID]) throws {
        guard ids.count == animalList.count, Set(ids) == Set(animalList.map(\.id)) else {
            throw StoreError.invalid("The list must name each animal once")
        }
        for index in animalList.indices {
            animalList[index].sortOrder = ids.firstIndex(of: animalList[index].id)!
        }
        announce()
    }

    public func delete(_ id: Animal.ID) throws {
        try requireAnimal(id)
        let own = documents(.animal(id)).filter { owners(of: $0.id) == [id] }
        for document in own { try delete(document.id) }
        for reminder in reminders(.animal(id)) { try delete(reminder.id) }
        for chat in chats(.animal(id)) { try delete(chat.id) }
        for record in records(RecordQuery(.animal(id))) { try delete(record.id) }
        animalList.removeAll { $0.id == id }
        announce()
    }

    private func owners(of id: Document.ID, page: Int? = nil) -> Set<Animal.ID> {
        Set(recordsByID.values.filter { record in
            record.documentID == id && (page.map(record.pages.contains) ?? true)
        }.map(\.animalID))
    }
}

extension InMemoryStore: RecordStore {
    public func record(_ id: HealthRecord.ID) -> HealthRecord? { recordsByID[id] }

    public func records(_ query: RecordQuery) -> [HealthRecord] {
        recordsByID.values.filter(query.matches).sorted {
            ($1.date, $0.id.description) < ($0.date, $1.id.description)
        }
    }

    public func save(_ record: HealthRecord) throws {
        try requireAnimal(record.animalID)
        guard types.contains(where: { $0.id == record.typeID }) else { throw StoreError.notFound }
        recordsByID[record.id] = record
        announce()
    }

    public func delete(_ id: HealthRecord.ID) throws {
        guard recordsByID.removeValue(forKey: id) != nil else { throw StoreError.notFound }
        for (key, reminder) in remindersByID where reminder.sourceRecordID == id {
            remindersByID[key]?.sourceRecordID = nil
        }
        announce()
    }

    public func labSeries(_ analyte: String, _ scope: AnimalScope, from: CalendarDay?,
                          to: CalendarDay?) -> [LabPoint] {
        records(RecordQuery(scope, from: from, to: to)).reversed().flatMap { record in
            record.labResults.filter { $0.analyte == analyte }
                .map { LabPoint(animalID: record.animalID, recordID: record.id, date: record.date, result: $0) }
        }
    }

    public func recordTypes() -> [RecordType] { types }

    public func save(_ type: RecordType) {
        if let index = types.firstIndex(where: { $0.id == type.id }) { types[index] = type }
        else { types.append(type) }
        announce()
    }
}

extension InMemoryStore: DocumentStore {
    public func add(_ file: DocumentImport) -> DocumentImportResult {
        if let known = documentsByID.values.first(where: { files[$0.filePath] == file.data }) {
            return .duplicate(known)
        }
        let id = Document.ID()
        let path = "\(id)/original"
        // A real store computes SHA-256. The bytes themselves decide about duplicates here.
        let document = Document(id: id, source: file.source, filePath: path,
                                mediaType: file.mediaType, pageCount: file.pageCount, sha256: "", importedAt: .now)
        files[path] = file.data
        documentsByID[id] = document
        announce()
        return .added(document)
    }

    public func document(_ id: Document.ID) -> Document? { documentsByID[id] }

    public func documents(_ scope: AnimalScope) -> [Document] {
        documentsByID.values.filter { scope == .all || owners(of: $0.id).contains(where: scope.contains) }.sorted {
            ($1.importedAt, $0.id.description) < ($0.importedAt, $1.id.description)
        }
    }

    public func save(_ document: Document) {
        documentsByID[document.id] = document
        announce()
    }

    public func delete(_ id: Document.ID) throws {
        guard let document = documentsByID.removeValue(forKey: id) else { throw StoreError.notFound }
        files[document.filePath] = nil
        for page in pages(of: id) {
            if let path = page.imagePath { files[path] = nil }
            pagesByID[page.id] = nil
        }
        for (key, record) in recordsByID where record.documentID == id { recordsByID[key]?.documentID = nil }
        for (key, reminder) in remindersByID where reminder.documentID == id { remindersByID[key]?.documentID = nil }
        announce()
    }

    public func pages(of id: Document.ID) -> [DocumentPage] {
        pagesByID.values.filter { $0.id.documentID == id }.sorted { $0.id.number < $1.id.number }
    }

    @discardableResult
    public func save(_ page: DocumentPage, image: Data?) throws -> DocumentPage {
        guard documentsByID[page.id.documentID] != nil else { throw StoreError.notFound }
        var page = page
        if let image {
            let path = "\(page.id.documentID)/page-\(page.id.number)"
            files[path] = image
            page.imagePath = path
        }
        pagesByID[page.id] = page
        announce()
        return page
    }

    public func file(at path: String) throws -> Data {
        guard let data = files[path] else { throw StoreError.notFound }
        return data
    }
}

extension InMemoryStore: ReminderStore {
    public func reminder(_ id: Reminder.ID) -> Reminder? { remindersByID[id] }

    public func reminders(_ scope: AnimalScope) -> [Reminder] {
        remindersByID.values.filter { scope.contains($0.animalID) }.sorted {
            let last = CalendarDay(year: 9999, month: 12, day: 31)!
            return ($0.nextDue ?? last, $0.id.description) < ($1.nextDue ?? last, $1.id.description)
        }
    }

    public func save(_ reminder: Reminder) throws {
        try requireAnimal(reminder.animalID)
        remindersByID[reminder.id] = reminder
        announce()
    }

    public func delete(_ id: Reminder.ID) throws {
        guard remindersByID.removeValue(forKey: id) != nil else { throw StoreError.notFound }
        eventList.removeAll { $0.reminderID == id }
        announce()
    }

    public func events(for id: Reminder.ID) -> [ReminderEvent] {
        eventList.filter { $0.reminderID == id }.sorted { $0.loggedAt < $1.loggedAt }
    }

    public func log(_ event: ReminderEvent, updating reminder: Reminder) throws {
        guard remindersByID[reminder.id] != nil else { throw StoreError.notFound }
        guard event.reminderID == reminder.id else { throw StoreError.invalid("The event belongs to another reminder") }
        eventList.append(event)
        remindersByID[reminder.id] = reminder
        announce()
    }
}

extension InMemoryStore: ChatStore {
    public func chats(_ scope: AnimalScope) -> [Chat] {
        chatsByID.values.filter { scope.contains($0.animalID) }.sorted { $0.startedAt > $1.startedAt }
    }

    public func save(_ chat: Chat) throws {
        try requireAnimal(chat.animalID)
        chatsByID[chat.id] = chat
        announce()
    }

    public func delete(_ id: Chat.ID) throws {
        guard chatsByID.removeValue(forKey: id) != nil else { throw StoreError.notFound }
        messageList.removeAll { $0.chatID == id }
        announce()
    }

    public func messages(in id: Chat.ID) -> [ChatMessage] {
        messageList.filter { $0.chatID == id }
    }

    public func append(_ message: ChatMessage) throws {
        guard chatsByID[message.chatID] != nil else { throw StoreError.notFound }
        guard !messageList.contains(where: { $0.id == message.id }) else {
            throw StoreError.invalid("The message was already appended")
        }
        messageList.append(message)
        announce()
    }
}

/// Plain word matching. The hybrid index replaces it.
extension InMemoryStore: SearchService {
    public func search(_ query: SearchQuery) -> [SearchHit] {
        let words = query.text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }

        func matches(_ text: String) -> Bool {
            words.allSatisfy { text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
        }

        let candidates = records(RecordQuery(query.scope, typeIDs: query.typeIDs, from: query.from,
                                             to: query.to))
        let recordHits = candidates.filter { record in
            let results = record.labResults.map(\.label) + record.medications.map(\.name)
            return matches(([record.title, record.summary] + results).joined(separator: " "))
        }.map { SearchHit(source: .record($0.id), animalIDs: [$0.animalID], title: $0.title, date: $0.date, snippet: $0.summary) }

        let sources = Set(candidates.compactMap(\.documentID))
        let pageHits = documents(query.scope).filter { document in
            guard query.typeIDs.isEmpty else { return sources.contains(document.id) }
            if query.from == nil, query.to == nil { return true }
            guard let date = document.date else { return false }
            return date >= (query.from ?? date) && date <= (query.to ?? date)
        }.flatMap { document in
            pages(of: document.id).filter { matches([$0.contextLine ?? "", $0.text].joined(separator: " ")) }
                .map { SearchHit(source: .page($0.id),
                                 animalIDs: owners(of: document.id, page: $0.id.number),
                                 title: $0.contextLine ?? "Page \($0.id.number)", date: document.date, snippet: String($0.text.prefix(160))) }
        }
        return Array((recordHits + pageHits).prefix(max(0, query.limit)))
    }
}
