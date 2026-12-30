import Foundation
import SoniaCore
@testable import SoniaFeatures
import Testing
import UIKit

@MainActor
struct AppModelTests {
    private func defaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
    }

    @Test func aFirstLaunchHasNoActiveAnimal() async throws {
        let model = AppModel(services: .inMemory(.empty), defaults: try defaults())
        #expect(model.animals == nil)
        await model.load()
        #expect(model.animals == [])
        #expect(model.activeAnimal == nil)
    }

    @Test func theActiveAnimalIsRemembered() async throws {
        let defaults = try defaults()
        let services = SoniaServices.sample()
        let model = AppModel(services: services, defaults: defaults)
        await model.load()
        #expect(model.activeAnimal == SampleData.dog)
        model.activate(SampleData.cat.id)

        let next = AppModel(services: services, defaults: defaults)
        await next.load()
        #expect(next.activeAnimal == SampleData.cat)

        try await services.animals.delete(SampleData.cat.id)
        await next.load()
        #expect(next.activeAnimal == SampleData.dog)
    }

    @Test func anArchivedAnimalIsNotTheDefault() async throws {
        let services = SoniaServices.sample()
        var dog = SampleData.dog
        dog.archivedAt = .now
        try await services.animals.save(dog)
        let model = AppModel(services: services, defaults: try defaults())
        await model.load()
        #expect(model.activeAnimal == SampleData.cat)
    }

    @Test func everyTypeHasAnExistingSymbol() {
        for type in RecordType.builtIn {
            #expect(UIImage(systemName: type.symbol) != nil, "\(type.symbol)")
        }
    }
}
