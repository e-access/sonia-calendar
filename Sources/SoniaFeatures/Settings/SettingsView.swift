import SwiftUI

/// The settings replace this placeholder.
struct SettingsView: View {
    var body: some View {
        ContentUnavailableView("Settings", systemImage: "gearshape",
                               description: Text("Settings come in a later build."))
            .accessibilityIdentifier("settings")
    }
}
