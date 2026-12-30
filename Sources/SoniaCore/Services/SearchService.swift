import Foundation

nonisolated public struct SearchQuery: Hashable, Sendable {
    public var scope: AnimalScope
    /// Words or a question, in any language.
    public var text: String
    /// Empty means every type. With types set, only documents that a matching record came from are searched.
    public var typeIDs: Set<RecordType.ID>
    public var from: CalendarDay?
    /// Included.
    public var to: CalendarDay?
    public var limit: Int

    public init(_ scope: AnimalScope, text: String, typeIDs: Set<RecordType.ID> = [], from: CalendarDay? = nil,
                to: CalendarDay? = nil, limit: Int = 20) {
        self.scope = scope
        self.text = text
        self.typeIDs = typeIDs
        self.from = from
        self.to = to
        self.limit = limit
    }
}

nonisolated public struct SearchHit: Hashable, Sendable {
    public enum Source: Hashable, Sendable {
        case record(HealthRecord.ID)
        case page(DocumentPage.ID)
    }

    public let source: Source
    /// More than one for a page that holds records of several animals. Empty for a page without any record.
    public let animalIDs: Set<Animal.ID>
    public let title: String
    /// Nil for a page of a document without a known date.
    public let date: CalendarDay?
    /// The text around the match.
    public let snippet: String

    public init(source: Source, animalIDs: Set<Animal.ID>, title: String, date: CalendarDay?, snippet: String) {
        self.source = source
        self.animalIDs = animalIDs
        self.title = title
        self.date = date
        self.snippet = snippet
    }
}

/// Serves the Records screen and Claude's search tool alike.
nonisolated public protocol SearchService: Sendable {
    /// Best match first. An empty text returns nothing.
    func search(_ query: SearchQuery) async throws -> [SearchHit]
}
