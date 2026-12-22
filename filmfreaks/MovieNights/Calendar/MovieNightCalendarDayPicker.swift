internal import SwiftUI

/// Keeps the native compact picker when it fits. Large text uses the same
/// month's dates in a menu whose label can wrap without a UIKit minimum width.
struct MovieNightCalendarDayPicker: View {
    @MovieNightTheme private var theme
    let month: MovieNightCalendarMonthPresentation
    @Binding var selectedDay: Date
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if let first = month.dates.first, let last = month.dates.last {
            Group {
                if textSize.isAccessibilitySize {
                    dayMenu(first: first)
                } else {
                    ViewThatFits(in: .horizontal) {
                        DatePicker("Tag auswählen", selection: selection(first: first),
                            in: first...last, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .frame(minHeight: 44)
                            .fixedSize()
                            .accessibilityIdentifier("movieNight.calendar.dayPicker")
                        dayMenu(first: first)
                    }
                }
            }
            .environment(\.calendar, month.calendar)
            .environment(\.timeZone, month.calendar.timeZone)
        }
    }

    private func selection(first: Date) -> Binding<Date> {
        Binding(get: {
            month.calendar.isDate(selectedDay, equalTo: first, toGranularity: .month) ? selectedDay : first
        }, set: {
            selectedDay = month.calendar.startOfDay(for: $0)
        })
    }

    private func dayMenu(first: Date) -> some View {
        let value = selection(first: first)
        return Menu {
            ForEach(month.dates, id: \.self) { date in
                let selected = month.calendar.isDate(date, inSameDayAs: value.wrappedValue)
                Button { value.wrappedValue = date } label: {
                    if selected {
                        Label(MovieNightCalendarDateLabel.full(date, calendar: month.calendar), systemImage: "checkmark")
                    } else {
                        Text(MovieNightCalendarDateLabel.full(date, calendar: month.calendar))
                    }
                }
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("movieNight.calendar.dayOption.\(month.calendar.component(.day, from: date))")
            }
        } label: {
            Label("Datum", systemImage: "calendar")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .tint(theme.palette?.accent ?? displaySettings.tintColor)
        .accessibilityLabel("Tag auswählen")
        .accessibilityValue(MovieNightCalendarDateLabel.full(value.wrappedValue, calendar: month.calendar))
        .accessibilityIdentifier("movieNight.calendar.dayPicker")
    }
}
