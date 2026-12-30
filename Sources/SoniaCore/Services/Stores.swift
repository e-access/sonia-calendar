import Foundation

nonisolated public enum StoreError: Error, Hashable, Sendable {
    /// The entity, or something it refers to, is not in the store.
    case notFound
    /// The write breaks a rule of the store. The text is for developers.
    case invalid(String)
}

/// Every store reports its own writes, so a screen can reload instead of polling.
nonisolated public protocol ObservableStore: Sendable {
    /// Yields after each committed write. Each call returns a new, independent stream.
    func changes() async -> AsyncStream<Void>
}

/// `save` inserts a new entity or replaces the one with the same id, in all stores.
nonisolated public protocol AnimalStore: ObservableStore {
    /// By `sortOrder`, archived ones included. Empty until onboarding is done.
    func animals() async throws -> [Animal]
    func save(_ animal: Animal) async throws
    /// Gives the animals the order of this list, which must name each of them once.
    func reorder(_ ids: [Animal.ID]) async throws
    /// Deletes the animal's records, reminders and chats, and the scans that hold nothing about another animal.
    /// A document without any record stays.
    func delete(_ id: Animal.ID) async throws
}

nonisolated public struct RecordQuery: Hashable, Sendable {
    public var scope: AnimalScope
    /// Empty means every type.
    public var typeIDs: Set<RecordType.ID>
    public var from: CalendarDay?
    /// Included.
    public var to: CalendarDay?
    public var documentID: Document.ID?

    public init(_ scope: AnimalScope, typeIDs: Set<RecordType.ID> = [], from: CalendarDay? = nil, to: CalendarDay? = nil,
                documentID: Document.ID? = nil) {
        self.scope = scope
        self.typeIDs = typeIDs
        self.from = from
        self.to = to
        self.documentID = documentID
    }

    public func matches(_ record: HealthRecord) -> Bool {
        scope.contains(record.animalID)
            && (typeIDs.isEmpty || typeIDs.contains(record.typeID))
            && (from.map { record.date >= $0 } ?? true)
            && (to.map { record.date <= $0 } ?? true)
            && (documentID == nil || record.documentID == documentID)
    }
}

/// One point of a chart.
nonisolated public struct LabPoint: Hashable, Sendable {
    public let animalID: Animal.ID
    public let recordID: HealthRecord.ID
    public let date: CalendarDay
    public let result: LabResult

    public init(animalID: Animal.ID, recordID: HealthRecord.ID, date: CalendarDay, result: LabResult) {
        self.animalID = animalID
        self.recordID = recordID
        self.date = date
        self.result = result
    }
}

nonisolated public protocol RecordStore: ObservableStore {
    func record(_ id: HealthRecord.ID) async throws -> HealthRecord?
    /// Newest first. Records of the same day are ordered by id, so the order is always the same.
    func records(_ query: RecordQuery) async throws -> [HealthRecord]
    /// Also writes the record's lab results and medications.
    func save(_ record: HealthRecord) async throws
    /// Reminders that came from the record stay, without the link.
    func delete(_ id: HealthRecord.ID) async throws

    /// Every value of one analyte, oldest first. Both ends of the range are included.
    func labSeries(_ analyte: String, _ scope: AnimalScope, from: CalendarDay?,
                   to: CalendarDay?) async throws -> [LabPoint]

    /// In display order. Starts with `RecordType.builtIn`.
    func recordTypes() async throws -> [RecordType]
    /// A new type goes to the end of the list.
    func save(_ type: RecordType) async throws
}

/// A captured or imported file on its way into the store.
nonisolated public struct DocumentImport: Sendable {
    public var source: Document.Source
    /// The original bytes. A camera scan of several pages arrives as one PDF.
    public var data: Data
    public var mediaType: String
    public var pageCount: Int

    public init(source: Document.Source, data: Data, mediaType: String, pageCount: Int) {
        self.source = source
        self.data = data
        self.mediaType = mediaType
        self.pageCount = pageCount
    }
}

nonisolated public enum DocumentImportResult: Hashable, Sendable {
    case added(Document)
    /// The same bytes were imported before. Nothing was written.
    case duplicate(Document)
}

nonisolated public protocol DocumentStore: ObservableStore {
    /// Saves the original, computes its hash and creates a document with the status `new`.
    func add(_ file: DocumentImport) async throws -> DocumentImportResult
    func document(_ id: Document.ID) async throws -> Document?
    /// Newest import first. For one animal, the documents that hold a record of it. `all` also returns documents
    /// without any record, such as a scan that nobody has read yet.
    func documents(_ scope: AnimalScope) async throws -> [Document]
    func save(_ document: Document) async throws
    /// Deletes the files and pages too. Records that came from the document stay, without the link.
    func delete(_ id: Document.ID) async throws

    /// In page order.
    func pages(of id: Document.ID) async throws -> [DocumentPage]
    /// Stores the page image when there is one and returns the page with its `imagePath`.
    @discardableResult
    func save(_ page: DocumentPage, image: Data?) async throws -> DocumentPage

    /// Reads a file by a path taken from a document or a page. Throws `StoreError.notFound` when it is missing.
    func file(at path: String) async throws -> Data
}

nonisolated public protocol ReminderStore: ObservableStore {
    func reminder(_ id: Reminder.ID) async throws -> Reminder?
    /// Soonest due first, then those that have ended. Includes proposals and inactive reminders.
    func reminders(_ scope: AnimalScope) async throws -> [Reminder]
    func save(_ reminder: Reminder) async throws
    /// Deletes its events too.
    func delete(_ id: Reminder.ID) async throws

    /// Oldest first.
    func events(for id: Reminder.ID) async throws -> [ReminderEvent]
    /// Writes the event and the updated reminder together, so history and next date cannot disagree.
    func log(_ event: ReminderEvent, updating reminder: Reminder) async throws
}

/// A chat is about one animal. Switching the animal starts a new chat.
nonisolated public struct Chat: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<Chat>

    public let id: ID
    public let animalID: Animal.ID
    public var title: String
    public let startedAt: Date

    public init(id: ID = ID(), animalID: Animal.ID, title: String, startedAt: Date) {
        self.id = id
        self.animalID = animalID
        self.title = title
        self.startedAt = startedAt
    }
}

nonisolated public struct ChatMessage: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<ChatMessage>

    public let id: ID
    public let chatID: Chat.ID
    /// Exactly what was sent or received. It goes back to the API unchanged when a chat resumes.
    public let message: LLMMessage
    public let citedRecordIDs: [HealthRecord.ID]
    public let usage: LLMUsage?
    public let createdAt: Date

    public init(id: ID = ID(), chatID: Chat.ID, message: LLMMessage, citedRecordIDs: [HealthRecord.ID] = [],
                usage: LLMUsage? = nil, createdAt: Date) {
        self.id = id
        self.chatID = chatID
        self.message = message
        self.citedRecordIDs = citedRecordIDs
        self.usage = usage
        self.createdAt = createdAt
    }
}

/// Messages can only be appended: current models reject an edited history.
nonisolated public protocol ChatStore: ObservableStore {
    /// Newest first.
    func chats(_ scope: AnimalScope) async throws -> [Chat]
    func save(_ chat: Chat) async throws
    func delete(_ id: Chat.ID) async throws
    /// In the order they were appended.
    func messages(in id: Chat.ID) async throws -> [ChatMessage]
    func append(_ message: ChatMessage) async throws
}
