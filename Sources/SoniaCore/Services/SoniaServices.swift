import Foundation

/// Everything a screen may use. The app target builds it once and hands it down.
nonisolated public struct SoniaServices: Sendable {
    public var animals: any AnimalStore
    public var records: any RecordStore
    public var documents: any DocumentStore
    public var reminders: any ReminderStore
    public var chats: any ChatStore
    public var search: any SearchService
    /// Nil until a client is connected. Screens then explain what is missing.
    public var llm: (any LLMClient)?
    public var extractor: (any Extractor)?
    /// The current day. Fixed for the sample data so that screenshots stay the same.
    public var today: @Sendable () -> CalendarDay

    public init(animals: any AnimalStore, records: any RecordStore, documents: any DocumentStore,
                reminders: any ReminderStore, chats: any ChatStore, search: any SearchService,
                llm: (any LLMClient)? = nil, extractor: (any Extractor)? = nil,
                today: @escaping @Sendable () -> CalendarDay) {
        self.animals = animals
        self.records = records
        self.documents = documents
        self.reminders = reminders
        self.chats = chats
        self.search = search
        self.llm = llm
        self.extractor = extractor
        self.today = today
    }

    /// Two fictional animals, held in memory. Each call starts from the same data.
    public static func sample() -> SoniaServices {
        inMemory(.sample)
    }

    /// With `SampleData.empty` this is a first launch: no animal yet, so onboarding comes first.
    public static func inMemory(_ data: SampleData) -> SoniaServices {
        let store = InMemoryStore(data)
        return SoniaServices(animals: store, records: store, documents: store, reminders: store, chats: store,
                             search: store, today: { SampleData.today })
    }
}
