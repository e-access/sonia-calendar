import SoniaCore
import SoniaFeatures
import SwiftUI

@main
struct SoniaCalendarApp: App {
    /// Sample data until the SQLite stores replace it. `-empty` shows the first launch.
    private let services: SoniaServices = ProcessInfo.processInfo.arguments.contains("-empty")
        ? .inMemory(.empty) : .sample()

    var body: some Scene {
        WindowGroup {
            RootView(services: services)
        }
    }
}
