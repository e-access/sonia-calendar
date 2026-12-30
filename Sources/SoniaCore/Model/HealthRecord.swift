import Foundation

/// Something that happened to the animal. The spec calls it a record; the longer name avoids GRDB's `Record`.
nonisolated public struct HealthRecord: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<HealthRecord>

    /// The parts a person can edit. A new extraction never overwrites an edited one.
    public enum Field: String, Codable, CaseIterable, Sendable {
        case type, date, title, summary, note, details, labResults, medications
    }

    public let id: ID
    public var animalID: Animal.ID
    public var typeID: RecordType.ID
    public var date: CalendarDay
    /// At most six words.
    public var title: String
    /// Two or three sentences that state only what the document says.
    public var summary: String
    /// Claude's interpretation, kept apart so a reader can tell it from what the document says.
    public var note: String?
    public var details: RecordDetails
    public var labResults: [LabResult]
    public var medications: [Medication]
    /// Nil for an entry added by hand.
    public var documentID: Document.ID?
    /// Pages of the document this record was read from, counted from 1.
    public var pages: [Int]
    /// From 0 to 1. Nil for an entry added by hand.
    public var confidence: Double?
    public var isReviewed: Bool
    public var editedFields: Set<Field>

    public init(id: ID = ID(), animalID: Animal.ID, typeID: RecordType.ID, date: CalendarDay, title: String,
                summary: String = "", note: String? = nil, details: RecordDetails = .facts([]),
                labResults: [LabResult] = [], medications: [Medication] = [], documentID: Document.ID? = nil,
                pages: [Int] = [], confidence: Double? = nil, isReviewed: Bool = true,
                editedFields: Set<Field> = []) {
        self.id = id
        self.animalID = animalID
        self.typeID = typeID
        self.date = date
        self.title = title
        self.summary = summary
        self.note = note
        self.details = details
        self.labResults = labResults
        self.medications = medications
        self.documentID = documentID
        self.pages = pages
        self.confidence = confidence
        self.isReviewed = isReviewed
        self.editedFields = editedFields
    }
}

/// Facts that depend on the kind of record. Lab values and medications sit on the record itself,
/// because any kind of visit can produce them and they have their own tables.
nonisolated public enum RecordDetails: Hashable, Sendable {
    case vaccination(Vaccination)
    case checkup(Checkup)
    case labPanel(LabPanel)
    case treatment(Treatment)
    case invoice(Invoice)
    case weight(kilograms: Double)
    /// Labelled values for every other type, including types the owner adds.
    case facts([Fact])

    public struct Vaccination: Hashable, Codable, Sendable {
        public var vaccine: String
        public var batch: String?
        public var validUntil: CalendarDay?

        public init(vaccine: String, batch: String? = nil, validUntil: CalendarDay? = nil) {
            self.vaccine = vaccine
            self.batch = batch
            self.validUntil = validUntil
        }
    }

    public struct Checkup: Hashable, Codable, Sendable {
        public var weightKilograms: Double?
        public var findings: String?
        public var diagnosis: String?
        public var plan: String?

        public init(weightKilograms: Double? = nil, findings: String? = nil, diagnosis: String? = nil,
                    plan: String? = nil) {
            self.weightKilograms = weightKilograms
            self.findings = findings
            self.diagnosis = diagnosis
            self.plan = plan
        }
    }

    public struct LabPanel: Hashable, Codable, Sendable {
        public var name: String
        public var laboratory: String?

        public init(name: String, laboratory: String? = nil) {
            self.name = name
            self.laboratory = laboratory
        }
    }

    /// The rhythm of a treatment belongs to its product, so the product is required.
    public struct Treatment: Hashable, Codable, Sendable {
        public var product: String
        public var reason: String?
        public var dose: String?
        public var batch: String?

        public init(product: String, reason: String? = nil, dose: String? = nil, batch: String? = nil) {
            self.product = product
            self.reason = reason
            self.dose = dose
            self.batch = batch
        }
    }

    public struct Invoice: Hashable, Codable, Sendable {
        public struct Line: Hashable, Codable, Sendable {
            public var label: String
            public var cents: Int

            public init(label: String, cents: Int) {
                self.label = label
                self.cents = cents
            }
        }

        public var lines: [Line]
        /// In hundredths of the currency.
        public var totalCents: Int
        /// An ISO 4217 code such as `EUR`.
        public var currency: String

        public init(lines: [Line], totalCents: Int, currency: String) {
            self.lines = lines
            self.totalCents = totalCents
            self.currency = currency
        }
    }

    public struct Fact: Hashable, Codable, Sendable {
        public var label: String
        public var value: String

        public init(label: String, value: String) {
            self.label = label
            self.value = value
        }
    }
}

/// Encodes as `{"kind": "vaccination", "value": {…}}`. Stored in the database and in exports, so keep it stable.
nonisolated extension RecordDetails: Codable {
    private enum CodingKeys: String, CodingKey { case kind, value }
    private enum Kind: String, Codable {
        case vaccination, checkup, treatment, invoice, weight, facts
        case labPanel = "lab_panel"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func value<Value: Decodable>(_ type: Value.Type = Value.self) throws -> Value {
            try container.decode(type, forKey: .value)
        }
        switch try container.decode(Kind.self, forKey: .kind) {
        case .vaccination: self = .vaccination(try value())
        case .checkup: self = .checkup(try value())
        case .labPanel: self = .labPanel(try value())
        case .treatment: self = .treatment(try value())
        case .invoice: self = .invoice(try value())
        case .weight: self = .weight(kilograms: try value())
        case .facts: self = .facts(try value())
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        func write(_ kind: Kind, _ value: some Encodable) throws {
            try container.encode(kind, forKey: .kind)
            try container.encode(value, forKey: .value)
        }
        switch self {
        case .vaccination(let value): try write(.vaccination, value)
        case .checkup(let value): try write(.checkup, value)
        case .labPanel(let value): try write(.labPanel, value)
        case .treatment(let value): try write(.treatment, value)
        case .invoice(let value): try write(.invoice, value)
        case .weight(let value): try write(.weight, value)
        case .facts(let value): try write(.facts, value)
        }
    }
}

/// One measured value. It has its own table so that a value can be charted over time.
nonisolated public struct LabResult: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<LabResult>

    public enum Flag: String, Codable, CaseIterable, Sendable {
        case low, normal, high
    }

    public let id: ID
    /// A normalised key such as `creatinine`, the same in every language and laboratory.
    public var analyte: String
    /// The name as printed on the page.
    public var label: String
    /// The value as printed, such as `132` or `< 0.5`.
    public var text: String
    /// Nil when the printed value is not a plain number.
    public var value: Double?
    public var unit: String?
    public var referenceLow: Double?
    public var referenceHigh: Double?
    /// Nil when the document gives no range and no flag.
    public var flag: Flag?
    public var page: Int?

    public init(id: ID = ID(), analyte: String, label: String, text: String, value: Double? = nil,
                unit: String? = nil, referenceLow: Double? = nil, referenceHigh: Double? = nil,
                flag: Flag? = nil, page: Int? = nil) {
        self.id = id
        self.analyte = analyte
        self.label = label
        self.text = text
        self.value = value
        self.unit = unit
        self.referenceLow = referenceLow
        self.referenceHigh = referenceHigh
        self.flag = flag
        self.page = page
    }
}

nonisolated public struct Medication: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<Medication>

    public let id: ID
    public var name: String
    public var dose: String?
    public var route: String?
    /// As written on the prescription, such as “once a day with food”.
    public var frequency: String?
    public var start: CalendarDay?
    /// The last day it is given. Nil while the treatment is open-ended.
    public var end: CalendarDay?
    public var page: Int?

    public init(id: ID = ID(), name: String, dose: String? = nil, route: String? = nil, frequency: String? = nil,
                start: CalendarDay? = nil, end: CalendarDay? = nil, page: Int? = nil) {
        self.id = id
        self.name = name
        self.dose = dose
        self.route = route
        self.frequency = frequency
        self.start = start
        self.end = end
        self.page = page
    }

    public func isActive(on day: CalendarDay) -> Bool {
        if let start, day < start { return false }
        if let end, day > end { return false }
        return true
    }
}
