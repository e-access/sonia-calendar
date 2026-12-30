import SoniaCore
import SwiftUI

/// Lists the history. The Records screens replace this first version.
struct RecordsTab: View {
    let animal: Animal
    let services: SoniaServices

    @State private var entries: [RecordEntry] = []

    var body: some View {
        NavigationStack {
            List(entries, id: \.id) { entry in
                EntryRow(entry: entry)
            }
            .accessibilityIdentifier("records.list")
            .navigationTitle("Records")
        }
        .task {
            let changes = await services.records.changes()
            await load()
            for await _ in changes { await load() }
        }
    }

    private func load() async {
        guard let types = try? await services.records.recordTypes(),
              let records = try? await services.records.records(RecordQuery(.animal(animal.id))) else { return }
        entries = records.compactMap { record in
            types.first { $0.id == record.typeID }.map { RecordEntry(record: record, type: $0) }
        }
    }
}
