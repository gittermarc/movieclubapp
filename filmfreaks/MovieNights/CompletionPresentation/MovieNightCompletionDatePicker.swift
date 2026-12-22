import Foundation
internal import SwiftUI

/// The native compact picker has a UIKit minimum width. As in the planning
/// calendar, a wrapping menu layout supplies an accessible narrow alternative.
struct MovieNightCompletionDatePicker: View {
    @MovieNightTheme private var theme
    @Binding var date: Date
    var title: String = "Sichtungsdatum"
    var accessibilityPrefix: String = "movieNight.completion.date"
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(dateLabel())
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(accessibilityPrefix + "-value")
            if textSize.isAccessibilitySize { components }
            else {
                ViewThatFits(in: .horizontal) {
                    DatePicker(title, selection: $date, displayedComponents: .date)
                        .datePickerStyle(.compact).labelsHidden()
                        .frame(minHeight: 44).fixedSize()
                        .accessibilityLabel(title)
                    components
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(accessibilityPrefix)
    }

    private var effectiveCalendar: Calendar {
        var value = calendar
        value.timeZone = timeZone
        return value
    }

    private var components: some View {
        let cal = effectiveCalendar
        let year = cal.component(.year, from: date)
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        let days = Array(cal.range(of: .day, in: .month, for: date) ?? 1..<29)
        return VStack(alignment: .leading, spacing: 6) {
            componentMenu("Tag", value: String(day), component: .day, values: days)
            componentMenu("Monat", value: dateLabel(template: "MMMM"), component: .month,
                values: Array(cal.range(of: .month, in: .year, for: date) ?? 1..<13))
            componentMenu("Jahr", value: String(year), component: .year,
                values: Array(min(1888, year)...max(2100, year)))
        }
        .accessibilityValue("\(day).\(month).\(year)")
    }

    private func dateLabel(template: String? = nil) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = effectiveCalendar
        formatter.timeZone = timeZone
        if let template { formatter.setLocalizedDateFormatFromTemplate(template) }
        else { formatter.dateStyle = .full; formatter.timeStyle = .none }
        return formatter.string(from: date)
    }

    private func componentMenu(_ title: String, value: String, component: Calendar.Component,
                               values: [Int]) -> some View {
        Menu {
            ForEach(values, id: \.self) { number in
                Button(String(number)) {
                    date = MovieNightCompletionDateSelection.replacing(component, with: number,
                        in: date, calendar: effectiveCalendar)
                }
            }
        } label: {
            Text("\(title): \(value)").fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .foregroundStyle(theme.palette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.foreground))
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

nonisolated enum MovieNightCompletionDateSelection {
    static func replacing(_ component: Calendar.Component, with value: Int,
                          in date: Date, calendar: Calendar) -> Date {
        var parts = calendar.dateComponents([.era, .year, .month, .day, .hour, .minute, .second, .nanosecond], from: date)
        parts.setValue(value, for: component)
        let wantedDay = parts.day ?? 1
        parts.day = 1
        guard let first = calendar.date(from: parts),
              let days = calendar.range(of: .day, in: .month, for: first) else { return date }
        parts.day = min(max(days.lowerBound, wantedDay), days.upperBound - 1)
        return calendar.date(from: parts) ?? date
    }
}
