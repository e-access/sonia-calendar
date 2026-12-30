import Foundation
import Observation
import SoniaCore

/// State that every screen shares: the animals and which of them is shown.
@Observable
public final class AppModel {
    public let services: SoniaServices
    /// Nil until the first load is done.
    public private(set) var animals: [Animal]?
    public private(set) var failed = false

    private var chosen: Animal.ID?
    private let defaults: UserDefaults
    private static let key = "activeAnimal"

    public init(services: SoniaServices, defaults: UserDefaults = .standard) {
        self.services = services
        self.defaults = defaults
        chosen = defaults.string(forKey: Self.key).flatMap { Animal.ID($0) }
    }

    /// The animal picked last. Falls back to the first one that is not archived, for example after a deletion.
    public var activeAnimal: Animal? {
        let known = animals ?? []
        return known.first { $0.id == chosen } ?? known.first { $0.archivedAt == nil } ?? known.first
    }

    public func activate(_ id: Animal.ID) {
        chosen = id
        defaults.set(id.description, forKey: Self.key)
    }

    /// Loads the animals and follows their changes until the task is cancelled.
    public func follow() async {
        let changes = await services.animals.changes()
        await load()
        for await _ in changes { await load() }
    }

    func load() async {
        do {
            animals = try await services.animals.animals()
            failed = false
        } catch {
            failed = true
        }
    }
}
