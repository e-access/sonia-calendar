import Foundation

/// One scan or imported file. The original stays in the file store and is never changed.
/// It names no animal, because one document can produce records for several. Its records say whose they are.
nonisolated public struct Document: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<Document>

    public enum Source: String, Codable, CaseIterable, Sendable {
        case camera, file, photo, share
    }

    public enum Status: String, Codable, CaseIterable, Sendable {
        /// Stored and searchable by its OCR text. Claude has not read it yet.
        case new
        /// Claude has read it. Its records wait for review.
        case read
        case reviewed
        /// Claude could not read it. The app offers to try again.
        case failed
    }

    public let id: ID
    public var source: Source
    /// Path of the original in the app's file store.
    public var filePath: String
    public var mediaType: String
    public var pageCount: Int
    /// Lowercase hex. Identifies a file that was already imported.
    public var sha256: String
    public var date: CalendarDay?
    public var clinic: String?
    public var vet: String?
    /// A BCP 47 code such as `fr`.
    public var language: String?
    public var status: Status
    public var importedAt: Date

    public init(id: ID = ID(), source: Source, filePath: String, mediaType: String, pageCount: Int,
                sha256: String, date: CalendarDay? = nil, clinic: String? = nil, vet: String? = nil,
                language: String? = nil, status: Status = .new, importedAt: Date) {
        self.id = id
        self.source = source
        self.filePath = filePath
        self.mediaType = mediaType
        self.pageCount = pageCount
        self.sha256 = sha256
        self.date = date
        self.clinic = clinic
        self.vet = vet
        self.language = language
        self.status = status
        self.importedAt = importedAt
    }
}

/// The unit that search indexes and chat cites.
nonisolated public struct DocumentPage: Identifiable, Hashable, Codable, Sendable {
    public struct ID: Hashable, Codable, Sendable {
        public let documentID: Document.ID
        /// Counted from 1.
        public let number: Int

        public init(documentID: Document.ID, number: Int) {
            self.documentID = documentID
            self.number = number
        }
    }

    public let id: ID
    public var text: String
    /// Claude's one-line description of the page. Search indexes it in front of the text.
    public var contextLine: String?
    /// Path of the rendered page in the app's file store.
    public var imagePath: String?

    public init(id: ID, text: String, contextLine: String? = nil, imagePath: String? = nil) {
        self.id = id
        self.text = text
        self.contextLine = contextLine
        self.imagePath = imagePath
    }
}
