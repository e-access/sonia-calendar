import Foundation

/// The owner enters these details during onboarding and changes them in Settings. There can be several animals,
/// and none on first launch.
nonisolated public struct Animal: Identifiable, Hashable, Codable, Sendable {
    public typealias ID = EntityID<Animal>

    /// Encodes as one word: `dog`, `cat`, or the name the owner typed.
    public enum Species: Hashable, Codable, Sendable, RawRepresentable {
        case dog, cat
        case other(String)

        public init(rawValue: String) {
            switch rawValue {
            case "dog": self = .dog
            case "cat": self = .cat
            default: self = .other(rawValue)
            }
        }

        public var rawValue: String {
            switch self {
            case .dog: "dog"
            case .cat: "cat"
            case .other(let name): name
            }
        }
    }

    public enum Sex: String, Codable, CaseIterable, Sendable {
        case female, male
    }

    public let id: ID
    public var name: String
    public var species: Species
    public var breed: String?
    public var sex: Sex?
    public var isNeutered: Bool?
    public var birthDate: CalendarDay?
    public var weightKilograms: Double?
    public var microchip: String?
    /// Path of the photo in the app's file store.
    public var photoPath: String?
    public var conditions: [String]
    public var allergies: [String]
    /// The place in the owner's list, lowest first.
    public var sortOrder: Int
    /// Set for an animal that has died or moved. Its history stays readable and its reminders are silent.
    public var archivedAt: Date?

    public init(id: ID = ID(), name: String, species: Species, breed: String? = nil, sex: Sex? = nil, isNeutered: Bool? = nil,
                birthDate: CalendarDay? = nil, weightKilograms: Double? = nil, microchip: String? = nil,
                photoPath: String? = nil, conditions: [String] = [], allergies: [String] = [], sortOrder: Int = 0,
                archivedAt: Date? = nil) {
        self.id = id
        self.name = name
        self.species = species
        self.breed = breed
        self.sex = sex
        self.isNeutered = isNeutered
        self.birthDate = birthDate
        self.weightKilograms = weightKilograms
        self.microchip = microchip
        self.photoPath = photoPath
        self.conditions = conditions
        self.allergies = allergies
        self.sortOrder = sortOrder
        self.archivedAt = archivedAt
    }
}

/// Whose data a screen, a search or a tool looks at.
nonisolated public enum AnimalScope: Hashable, Codable, Sendable {
    case animal(Animal.ID)
    /// Every animal, archived ones included.
    case all

    public func contains(_ id: Animal.ID) -> Bool {
        switch self {
        case .animal(let one): one == id
        case .all: true
        }
    }
}
