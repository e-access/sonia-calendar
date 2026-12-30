import SoniaCore
import SwiftUI

/// Three places and one action. Each tab lives in its own folder, so the screens can be built side by side.
public struct RootView: View {
    private enum Place: Hashable {
        case calendar, records, scan, ask
    }

    @State private var model: AppModel
    @State private var place = Place.calendar
    @State private var isScanning = false

    public init(services: SoniaServices) {
        _model = State(initialValue: AppModel(services: services))
    }

    public var body: some View {
        Group {
            if let animal = model.activeAnimal {
                tabs(animal)
            } else if model.failed {
                ContentUnavailableView {
                    Label("Your data could not be opened", systemImage: "exclamationmark.triangle")
                } actions: {
                    Button("Try again") { Task { await model.load() } }
                }
            } else if model.animals != nil {
                OnboardingView()
            } else {
                ProgressView()
            }
        }
        .fontDesign(.rounded)
        .task { await model.follow() }
    }

    private func tabs(_ animal: Animal) -> some View {
        TabView(selection: Binding {
            place
        } set: { next in
            // Scan is an action. It opens over the current place.
            if next == .scan { isScanning = true } else { place = next }
        }) {
            Tab("Calendar", systemImage: "calendar", value: Place.calendar) {
                CalendarTab(animal: animal, services: model.services)
            }
            Tab("Records", systemImage: "list.bullet", value: Place.records) {
                RecordsTab(animal: animal, services: model.services)
            }
            Tab("Scan", systemImage: "doc.viewfinder", value: Place.scan) { Color.clear }
            Tab("Ask", systemImage: "bubble.left", value: Place.ask) {
                AskTab(animal: animal, services: model.services)
            }
        }
        .id(animal.id)
        .environment(model)
        .sheet(isPresented: $isScanning) { ScanView() }
    }
}
