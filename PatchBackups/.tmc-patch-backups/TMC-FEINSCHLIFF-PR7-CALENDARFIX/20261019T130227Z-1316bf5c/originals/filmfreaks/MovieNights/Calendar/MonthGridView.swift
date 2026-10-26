internal import SwiftUI

/// The same dates and event projection are shared with the compact agenda.
struct MonthGridView: View {
    let month: MovieNightCalendarMonthPresentation
    @Binding var selectedDay: Date
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    private var gap: CGFloat { displaySettings.metrics.cardInnerSpacing / 2 }
    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(minimum: 44), spacing: gap), count: 7) }
    private var weekdaySymbols: [String] {
        let symbols = month.calendar.shortWeekdaySymbols
        let first = month.calendar.firstWeekday - 1
        return Array(symbols[first...]) + Array(symbols[..<first])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            LazyVGrid(columns: columns, spacing: gap) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { index, symbol in
                    Text(symbol).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(month.calendar.weekdaySymbols[(month.calendar.firstWeekday - 1 + index) % 7])
                }
            }
            LazyVGrid(columns: columns, spacing: gap) {
                ForEach(month.items) { item in
                    if let date = item.date { dayCell(date) }
                    else { Color.clear.frame(minHeight: 44).accessibilityHidden(true) }
                }
            }
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
        .accessibilityIdentifier("movieNight.calendar.grid")
    }

    private func dayCell(_ date: Date) -> some View {
        let calendar = month.calendar
        let selected = calendar.isDate(date, inSameDayAs: selectedDay)
        let today = calendar.isDateInToday(date)
        let count = month.events(on: date).count
        return Button { selectedDay = calendar.startOfDay(for: date) } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.subheadline.weight(selected ? .bold : .semibold))
                if count > 0 {
                    HStack(spacing: 3) {
                        ForEach(0..<min(count, 3), id: \.self) { _ in Circle().frame(width: 4, height: 4) }
                        if count > 3 { Text("+").font(.caption2.weight(.bold)) }
                    }
                    .foregroundStyle(displaySettings.tintColor)
                } else { Color.clear.frame(height: 6) }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, displaySettings.metrics.compactRowVerticalPadding / 2)
            .background {
                ZStack {
                    Color(.tertiarySystemGroupedBackground)
                    if selected || today { displaySettings.tintSoftBackground }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
                    .strokeBorder(accessibility.increasedContrast ? Color.primary
                        : (selected || today ? displaySettings.tintColor : Color(.separator)),
                        lineWidth: selected || accessibility.increasedContrast ? 2 : (today ? 1.5 : 0.5))
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .accessibilityLabel(MovieNightCalendarDateLabel.day(date, eventCount: count, calendar: calendar))
        .accessibilityValue([selected ? "Ausgewählt" : nil, today ? "Heute" : nil].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint("Filmabende für diesen Tag anzeigen")
        .accessibilityIdentifier("movieNight.calendar.day.\(date.timeIntervalSince1970)")
    }
}
