import SoniaCore
import SwiftUI

/// The chat replaces this placeholder.
struct AskTab: View {
    let animal: Animal
    let services: SoniaServices

    var body: some View {
        ContentUnavailableView("Ask about \(animal.name)", systemImage: "bubble.left",
                               description: Text("The chat comes in a later build."))
            .accessibilityIdentifier("ask")
    }
}
