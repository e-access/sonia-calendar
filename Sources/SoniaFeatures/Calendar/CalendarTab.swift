import SoniaCore
import SoniaDesign
import SwiftUI

/// Lists what is due. The paper calendar replaces this first version.
struct CalendarTab: View {
    let animal: Animal
    let services: SoniaServices

    @State private var entries: [ReminderEntry] = []
    @State private var showsSettings = false

    var body: some View {
        NavigationStack {
            List(entries, id: \.id) { entry in
                EntryRow(entry: entry)
            }
            .accessibilityIdentifier("calendar.upcoming")
            .navigationTitle(animal.name)
            .toolbar {
                Button("Settings", systemImage: "gearshape") { showsSettings = true }
            }
        }
        .sheet(isPresented: $showsSettings) { SettingsView() }
        .task {
            let changes = await services.reminders.changes()
            await load()
            for await _ in changes { await load() }
        }
    }

    private func load() async {
        guard let types = try? await services.records.recordTypes(),
              let reminders = try? await services.reminders.reminders(.animal(animal.id)) else { return }
        let today = services.today()
        entries = reminders.compactMap { reminder in
            types.first { $0.id == reminder.typeID }
                .flatMap { ReminderEntry(next: reminder, type: $0, today: today) }
        }
    }
}

/// One entry in a list. Works for anything the calendar can show.
struct EntryRow: View {
    let entry: any CalendarEntry
    @Environment(\.calendar) private var calendar

    var body: some View {
        HStack(spacing: 12) {
            RecordTypeSticker(entry.type)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title).fontWeight(.medium)
                Text(entry.day.date(in: calendar), format: .dateTime.day().month().year())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
