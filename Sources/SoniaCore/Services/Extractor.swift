import Foundation

nonisolated public struct ExtractionRequest: Sendable {
    public struct File: Hashable, Sendable {
        public var data: Data
        public var mediaType: String

        public init(data: Data, mediaType: String) {
            self.data = data
            self.mediaType = mediaType
        }
    }

    public var document: Document
    /// The PDF itself, or one image per page in page order.
    public var files: [File]
    /// With the text recognised on the phone.
    public var pages: [DocumentPage]
    /// Everyone a record could belong to.
    public var animals: [Animal]
    public var recordTypes: [RecordType]
    /// The language for titles and summaries, as a BCP 47 code.
    public var outputLanguage: String

    public init(document: Document, files: [File], pages: [DocumentPage], animals: [Animal], recordTypes: [RecordType],
                outputLanguage: String) {
        self.document = document
        self.files = files
        self.pages = pages
        self.animals = animals
        self.recordTypes = recordTypes
        self.outputLanguage = outputLanguage
    }
}

/// Whose record it is, as far as Claude can tell from name, species, breed and microchip.
nonisolated public enum AnimalMatch: Hashable, Sendable {
    /// The confidence goes from 0 to 1.
    case known(Animal.ID, confidence: Double)
    /// An animal the app does not have. It carries a new id and every detail on the page, so “Add this animal” can save
    /// it. The name is empty when the page gives none.
    case new(Animal)

    public var animalID: Animal.ID {
        switch self {
        case .known(let id, _): id
        case .new(let animal): animal.id
        }
    }
}

/// One detected record with the reminders that follow from it.
nonisolated public struct ExtractedRecord: Hashable, Sendable {
    public let animalMatch: AnimalMatch
    /// Not reviewed yet.
    public var record: HealthRecord
    /// Not confirmed yet.
    public var reminders: [Reminder]

    /// The record and its reminders take the animal of the match.
    public init(animalMatch: AnimalMatch, record: HealthRecord, reminders: [Reminder] = []) {
        self.animalMatch = animalMatch
        self.record = record
        self.reminders = reminders
        assign(to: animalMatch.animalID)
    }

    /// The owner picks another animal on the review card.
    public mutating func assign(to id: Animal.ID) {
        record.animalID = id
        for index in reminders.indices { reminders[index].animalID = id }
    }
}

/// What Claude read. Nothing here is saved until the review step says so.
nonisolated public struct Extraction: Sendable {
    /// Something Claude could not read with confidence, such as a date with an ambiguous day and month.
    public struct Uncertainty: Hashable, Codable, Sendable {
        /// Nil when it concerns the whole document.
        public var recordID: HealthRecord.ID?
        public var field: String
        /// The text on the page that caused the doubt.
        public var sourceText: String?

        public init(recordID: HealthRecord.ID? = nil, field: String, sourceText: String? = nil) {
            self.recordID = recordID
            self.field = field
            self.sourceText = sourceText
        }
    }

    /// The document with date, clinic, vet and language filled in.
    public var document: Document
    /// One line per page, keyed by page number.
    public var contextLines: [Int: String]
    public var records: [ExtractedRecord]
    public var uncertainties: [Uncertainty]
    public var usage: LLMUsage

    public init(document: Document, contextLines: [Int: String], records: [ExtractedRecord],
                uncertainties: [Uncertainty], usage: LLMUsage) {
        self.document = document
        self.contextLines = contextLines
        self.records = records
        self.uncertainties = uncertainties
        self.usage = usage
    }
}

nonisolated public protocol Extractor: Sendable {
    func extract(_ request: ExtractionRequest) async throws -> Extraction
}
