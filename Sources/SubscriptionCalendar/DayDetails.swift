#if os(iOS)
    import SwiftUI

    struct DayDetails: View {
        let day: RenewalMonth.Day
        let currency: String
        @Environment(\.dismiss) private var dismiss
        @Environment(\.dynamicTypeSize) private var typeSize

        var body: some View {
            NavigationStack {
                List {
                    Section {
                        ForEach(day.subscriptions) { subscription in
                            LabeledContent {
                                Text(subscription.amount, format: .currency(code: currency))
                                    .monospacedDigit().foregroundStyle(.primary)
                            } label: {
                                Text(subscription.name).font(.headline)
                                Text(subscription.interval.rawValue.capitalized)
                            }
                        }
                    } header: {
                        Text(day.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    }
                    LabeledContent("Total") {
                        Text(day.total, format: .currency(code: currency))
                            .foregroundStyle(.primary)
                    }
                    .font(.headline)
                }
                .navigationTitle("Renewals")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button("Done") { dismiss() }
                }
            }
            .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        }
    }
#endif
