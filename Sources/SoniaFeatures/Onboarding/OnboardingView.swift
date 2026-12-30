import SwiftUI

/// Shown while there is no animal. The onboarding flow replaces this placeholder.
struct OnboardingView: View {
    var body: some View {
        ContentUnavailableView("Welcome", systemImage: "pawprint.fill",
                               description: Text("Adding your first animal comes in a later build."))
            .accessibilityIdentifier("onboarding")
    }
}
