import SwiftUI

/// The capture flow replaces this placeholder.
struct ScanView: View {
    var body: some View {
        ContentUnavailableView("Scan a document", systemImage: "doc.viewfinder",
                               description: Text("Scanning comes in a later build."))
            .accessibilityIdentifier("scan")
    }
}
