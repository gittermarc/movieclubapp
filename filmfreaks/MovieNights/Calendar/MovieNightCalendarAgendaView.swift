internal import SwiftUI

struct MovieNightCalendarAgendaView: View {
    let month: MovieNightCalendarMonthPresentation
    @Binding var selectedDay: Date
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieNightTheme private var theme
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            Text("Agenda").font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if !month.dates.isEmpty {
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Text("Tag auswählen").font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    MovieNightCalendarDayPicker(month: month, selectedDay: $selectedDay)
                }
            }
            Text("Tage mit Filmabenden und deine Tagesauswahl. Weitere Tage erreichst du über die Datumsauswahl.")
                .font(.caption).foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(month.agendaDays(selectedDay: selectedDay)) { item in
                if let date = item.date { dayButton(date) }
            }
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.calendar.agenda")
    }

    private func dayButton(_ date: Date) -> some View {
        let selected = month.calendar.isDate(date, inSameDayAs: selectedDay)
        let today = month.calendar.isDateInToday(date)
        let colors = theme.palette?.calendarDayColors(selected: selected, today: today)
        let events = month.events(on: date)
        return Button { selectedDay = month.calendar.startOfDay(for: date) } label: {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                dayTitle(date, selected: selected)
                if today, colors != nil {
                    Text("Heute").font(.caption.weight(.bold))
                }
                Text(events.isEmpty ? "Keine Filmabende" : events.map {
                    $0.suggestedMovie?.title ?? "Filmabend mit \($0.proposerName)"
                }.joined(separator: " · "))
                .font(.caption).foregroundStyle(colors?.secondary ?? .secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(displaySettings.metrics.rowPadding)
            .foregroundStyle(colors?.text ?? .primary)
            .background {
                if let colors {
                    let shape = RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
                    shape.fill(colors.fill)
                        .overlay {
                            shape.strokeBorder(colors.border, lineWidth: selected || theme.highContrast ? 2 : 1)
                        }
                } else {
                    Color.clear.movieNightInsetSurface()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(([MovieNightCalendarDateLabel.day(date, eventCount: events.count, calendar: month.calendar)]
            + events.map { $0.suggestedMovie?.title ?? "Filmabend mit \($0.proposerName)" }).joined(separator: ", "))
        .accessibilityValue([selected ? "Ausgewählt" : nil, today ? "Heute" : nil].compactMap { $0 }.joined(separator: ", "))
        .accessibilityHint("Filmabende für diesen Tag anzeigen")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("movieNight.calendar.day.\(date.timeIntervalSince1970)")
    }

    @ViewBuilder
    private func dayTitle(_ date: Date, selected: Bool) -> some View {
        let title = Text(MovieNightCalendarDateLabel.full(date, calendar: month.calendar))
            .font(.subheadline.weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                Image(systemName: selected ? "checkmark.circle.fill" : "calendar")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)
                title
            }
        } else {
            Label { title } icon: {
                Image(systemName: selected ? "checkmark.circle.fill" : "calendar")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)
            }
        }
    }
}
