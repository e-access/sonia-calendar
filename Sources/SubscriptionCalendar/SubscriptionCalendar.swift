#if os(iOS)
    import SwiftUI

    /// A read-only month browser. The host owns the data and the visible month.
    public struct SubscriptionCalendar: View {
        private let subscriptions: [Subscription]
        private let currency: String
        @Binding private var month: Date
        @Environment(\.locale) private var locale
        @Environment(\.timeZone) private var timeZone
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var typeSize
        @State private var selection: Date?

        public init(subscriptions: [Subscription], month: Binding<Date>, currency: String) {
            self.subscriptions = subscriptions
            self._month = month
            self.currency = currency
        }

        private var calendar: Calendar {
            var result = Calendar(identifier: .gregorian)
            result.locale = locale
            result.timeZone = timeZone
            return result
        }

        public var body: some View {
            let page = RenewalMonth(containing: month, subscriptions: subscriptions, timeZone: timeZone)
            let events = page.days.filter { !$0.subscriptions.isEmpty }
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Scheduled this month").font(.subheadline).foregroundStyle(
                            .primary.opacity(0.72))
                        Text(page.total, format: .currency(code: currency))
                            .font(.largeTitle.bold()).monospacedDigit()
                            .minimumScaleFactor(0.65)
                    }
                    .accessibilityElement(children: .combine)
                    if !typeSize.isAccessibilitySize {
                        grid(page.days)
                    }
                    Text("Renewals").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    if events.isEmpty {
                        Text("No renewals this month.").foregroundStyle(.primary.opacity(0.72))
                    }
                    ForEach(events) { day in
                        Button {
                            selection = day.date
                        } label: {
                            renewalRow(day)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("renewal-\(calendar.component(.day, from: day.date))")
                        Divider()
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .padding()
                .frame(maxWidth: .infinity)
            }
            .environment(\.calendar, calendar)
            .sheet(
                item: Binding(
                    get: { page.days.first { $0.date == selection } },
                    set: { selection = $0?.date }
                )
            ) { day in
                DayDetails(day: day, currency: currency)
                    .environment(\.calendar, calendar)
            }
        }

        private var header: some View {
            let layout =
                typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading))
                : AnyLayout(HStackLayout())
            return layout {
                Text(month, format: .dateTime.month(.wide).year())
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("visible-month")
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack {
                    arrow(-1, "Previous month", "chevron.backward")
                    arrow(1, "Next month", "chevron.forward")
                }
            }
        }

        private func arrow(_ step: Int, _ label: String, _ symbol: String) -> some View {
            Button {
                move(step)
            } label: {
                Image(systemName: symbol)
                    .font(.body.bold())
                    .frame(width: 44, height: 44)
                    .background(.tint.opacity(0.12), in: Circle())
            }
            .accessibilityLabel(label)
        }

        private func move(_ step: Int) {
            guard let first = calendar.dateInterval(of: .month, for: month)?.start,
                let next = calendar.date(byAdding: .month, value: step, to: first)
            else { return }
            month = next
        }

        private func grid(_ days: [RenewalMonth.Day]) -> some View {
            let first = calendar.component(.weekday, from: days.first?.date ?? month)
            let offset = (first - calendar.firstWeekday + 7) % 7
            let symbols = calendar.veryShortStandaloneWeekdaySymbols
            return LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4
            ) {
                ForEach(0..<7, id: \.self) { index in
                    Text(symbols[(index + calendar.firstWeekday - 1) % 7])
                        .font(.caption.bold()).foregroundStyle(.primary.opacity(0.72))
                        .accessibilityHidden(true)
                }
                ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(height: 1) }
                ForEach(days) { day in
                    if day.subscriptions.isEmpty {
                        dateCell(day).accessibilityHidden(true)
                    } else {
                        Button {
                            selection = day.date
                        } label: {
                            dateCell(day)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(day.date, format: .dateTime.month().day()))
                        .accessibilityValue(day.total.formatted(.currency(code: currency)))
                        .accessibilityIdentifier("day-\(calendar.component(.day, from: day.date))")
                    }
                }
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 6)
            .background(.background, in: RoundedRectangle(cornerRadius: 22))
            .overlay { RoundedRectangle(cornerRadius: 22).stroke(.quaternary) }
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 24).onEnded { drag in
                    let delta = drag.translation
                    guard abs(delta.width) > max(48, abs(delta.height) * 1.5) else { return }
                    let forward = (delta.width < 0) == (direction == .leftToRight)
                    move(forward ? 1 : -1)
                }
            )
        }

        private func dateCell(_ day: RenewalMonth.Day) -> some View {
            let count = day.subscriptions.count
            return VStack(spacing: 4) {
                Text(day.date, format: .dateTime.day())
                    .font(.body.weight(count > 0 ? .bold : .regular))
                    .lineLimit(1).minimumScaleFactor(0.7)
                HStack(spacing: 3) {
                    ForEach(0..<min(3, count), id: \.self) { _ in
                        Circle().fill(.tint).frame(width: 5, height: 5)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(.tint.opacity(count > 0 ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 12))
        }

        private func renewalRow(_ day: RenewalMonth.Day) -> some View {
            let layout =
                typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 12))
            return layout {
                Text(day.date, format: .dateTime.month(.abbreviated).day())
                    .font(.subheadline.bold()).foregroundStyle(.tint)
                Text(day.subscriptions.map(\.name).joined(separator: ", "))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(day.total, format: .currency(code: currency))
                    .font(.headline).monospacedDigit().layoutPriority(1)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
    }
#endif
