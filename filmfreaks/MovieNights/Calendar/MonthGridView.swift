internal import SwiftUI

/// The same dates and event projection are shared with the compact agenda.
struct MonthGridView: View {
    let month: MovieNightCalendarMonthPresentation
    @Binding var selectedDay: Date
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieNightTheme private var theme

    private var gap: CGFloat { displaySettings.metrics.cardInnerSpacing / 2 }
    private var weekdaySymbols: [String] {
        let symbols = month.calendar.shortWeekdaySymbols
        let first = month.calendar.firstWeekday - 1
        return Array(symbols[first...]) + Array(symbols[..<first])
    }

    var body: some View {
        // A month has at most six weeks. Measure all of its cells immediately,
        // including before presentation; a lazy viewport must not determine height.
        Grid(horizontalSpacing: gap, verticalSpacing: gap) {
            GridRow {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { index, symbol in
                    Text(symbol).font(.caption.weight(.semibold)).foregroundStyle(theme.metadata)
                        .frame(minWidth: 44, maxWidth: .infinity)
                        .padding(.bottom, gap)
                        .accessibilityLabel(month.calendar.weekdaySymbols[(month.calendar.firstWeekday - 1 + index) % 7])
                }
            }
            ForEach(0..<(month.items.count / 7), id: \.self) { week in
                GridRow {
                    ForEach(Array(month.items[(week * 7)..<(week * 7 + 7)])) { item in
                        Group {
                            if let date = item.date { dayCell(date) }
                            else {
                                Color.clear.frame(minHeight: 44).accessibilityHidden(true)
                            }
                        }
                        .frame(minWidth: 44, maxWidth: .infinity)
                        .gridCellUnsizedAxes(item.date == nil ? [.horizontal, .vertical] : [])
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.calendar.grid")
    }

    private func dayCell(_ date: Date) -> some View {
        let calendar = month.calendar
        let selected = calendar.isDate(date, inSameDayAs: selectedDay)
        let today = calendar.isDateInToday(date)
        let count = month.events(on: date).count
        let colors = theme.palette?.calendarDayColors(selected: selected, today: today)
        let usualBorder = accessibility.increasedContrast ? Color.primary
            : (selected || today ? displaySettings.tintColor : Color(.separator))
        let usualWidth: CGFloat = selected || accessibility.increasedContrast ? 2 : (today ? 1.5 : 0.5)
        return Button { selectedDay = calendar.startOfDay(for: date) } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: date))")
                    .underline(today && colors != nil)
                    .font(.subheadline.weight(selected ? .bold : .semibold))
                if count > 0 {
                    HStack(spacing: 3) {
                        ForEach(0..<min(count, 3), id: \.self) { _ in Circle().frame(width: 4, height: 4) }
                        if count > 3 { Text("+").font(.caption2.weight(.bold)) }
                    }
                    .foregroundStyle(colors?.marker ?? displaySettings.tintColor)
                } else { Color.clear.frame(height: 6) }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, displaySettings.metrics.compactRowVerticalPadding / 2)
            .background {
                if let colors {
                    colors.fill
                } else {
                    ZStack {
                        Color(.tertiarySystemGroupedBackground)
                        if selected || today { displaySettings.tintSoftBackground }
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
                    .strokeBorder(colors?.border ?? usualBorder,
                        lineWidth: colors != nil && selected ? 3 : usualWidth)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(colors?.text ?? .primary)
        .accessibilityLabel(MovieNightCalendarDateLabel.day(date, eventCount: count, calendar: calendar))
        .accessibilityValue([selected ? "Ausgewählt" : nil, today ? "Heute" : nil].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint("Filmabende für diesen Tag anzeigen")
        .accessibilityIdentifier("movieNight.calendar.day.\(date.timeIntervalSince1970)")
    }
}
