import Foundation

/// A row of the editable type table. It is data and not an enum, so a type can be added without a release.
nonisolated public struct RecordType: Identifiable, Hashable, Codable, Sendable {
    /// A stable key such as `blood_test`. Claude returns it and the database stores it.
    public struct ID: RawRepresentable, Hashable, Codable, Sendable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let id: ID
    public var name: String
    /// An SF Symbol name.
    public var symbol: String
    /// The sticker colour as 0xRRGGBB.
    public var color: Int
    /// What belongs under this type. Goes into the extraction prompt.
    public var guidance: String

    public init(id: ID, name: String, symbol: String, color: Int, guidance: String) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.color = color
        self.guidance = guidance
    }
}

nonisolated extension RecordType.ID {
    public static let vaccination = Self(rawValue: "vaccination")
    public static let checkup = Self(rawValue: "checkup")
    public static let bloodTest = Self(rawValue: "blood_test")
    public static let urineOrStoolTest = Self(rawValue: "urine_stool_test")
    public static let imaging = Self(rawValue: "imaging")
    public static let surgery = Self(rawValue: "surgery")
    public static let dental = Self(rawValue: "dental")
    public static let medication = Self(rawValue: "medication")
    public static let treatment = Self(rawValue: "treatment")
    public static let parasitePrevention = Self(rawValue: "parasite_prevention")
    public static let weight = Self(rawValue: "weight")
    public static let invoice = Self(rawValue: "invoice")
    public static let other = Self(rawValue: "other")
}

nonisolated extension RecordType {
    /// The rows that seed the table on first launch, in display order.
    public static let builtIn: [RecordType] = [
        RecordType(id: .vaccination, name: "Vaccination", symbol: "syringe.fill", color: 0x5E8C6A,
                   guidance: "A vaccine given, or a vaccination certificate."),
        RecordType(id: .checkup, name: "Checkup", symbol: "stethoscope", color: 0x4A789C,
                   guidance: "A visit or consultation, including follow-ups and specialist visits."),
        RecordType(id: .bloodTest, name: "Blood test", symbol: "drop.fill", color: 0xC85A4B,
                   guidance: "Any laboratory result from blood."),
        RecordType(id: .urineOrStoolTest, name: "Urine or stool test", symbol: "testtube.2", color: 0xC99A3E,
                   guidance: "Any laboratory result from urine or stool."),
        RecordType(id: .imaging, name: "Imaging", symbol: "viewfinder", color: 0x5B669E,
                   guidance: "X-ray, ultrasound, CT or MRI."),
        RecordType(id: .surgery, name: "Surgery", symbol: "bandage.fill", color: 0xB55D7A,
                   guidance: "An operation or a procedure under anaesthesia, except dental work."),
        RecordType(id: .dental, name: "Dental", symbol: "mouth.fill", color: 0x3F8880,
                   guidance: "Dental checks, cleaning and extractions."),
        RecordType(id: .medication, name: "Medication", symbol: "pills.fill", color: 0x7E6096,
                   guidance: "A prescription or medicine given at home."),
        RecordType(id: .treatment, name: "Injection or treatment", symbol: "cross.vial.fill", color: 0xD47B4A,
                   guidance: "A treatment given by injection or in a course, such as an arthritis shot. Not vaccines."),
        RecordType(id: .parasitePrevention, name: "Parasite prevention", symbol: "ladybug.fill", color: 0x7A6352,
                   guidance: "Flea, tick, worm and heartworm products."),
        RecordType(id: .weight, name: "Weight", symbol: "scalemass.fill", color: 0x59656F,
                   guidance: "A weight measured on its own, outside a visit."),
        RecordType(id: .invoice, name: "Invoice or insurance", symbol: "doc.text.fill", color: 0x443E36,
                   guidance: "An invoice, a receipt, or insurance paperwork."),
        RecordType(id: .other, name: "Other", symbol: "pawprint.fill", color: 0x8A8178,
                   guidance: "Anything that fits no other type.")
    ]
}
