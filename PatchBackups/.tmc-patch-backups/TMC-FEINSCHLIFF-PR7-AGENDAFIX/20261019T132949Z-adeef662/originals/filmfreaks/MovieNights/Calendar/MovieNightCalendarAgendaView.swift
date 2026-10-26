internal import SwiftUI

struct MovieNightCalendarAgendaView: View {
    let month: MovieNightCalendarMonthPresentation
    @Binding var selectedDay: Date
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            Text("Monatsagenda").font(.headline).accessibilityAddTraits(.isHeader)
            if let first = month.dates.first, let last = month.dates.last {
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Text("Tag auswählen").font(.subheadline.weight(.semibold))
                    DatePicker("Tag auswählen", selection: Binding(get: {
                        month.calendar.isDate(selectedDay, equalTo: first, toGranularity: .month) ? selectedDay : first
                    }, set: {
                        selectedDay = month.calendar.startOfDay(for: $0)
                    }), in: first...last, displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .environment(\.calendar, month.calendar)
                    .environment(\.timeZone, month.calendar.timeZone)
                    .labelsHidden()
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("movieNight.calendar.dayPicker")
                }
            }
            Text("Tage mit Filmabenden und deine Tagesauswahl. Weitere Tage erreichst du über die Datumsauswahl.")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(month.agendaDays(selectedDay: selectedDay)) { item in
                if let date = item.date { dayButton(date) }
            }
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
        .accessibilityIdentifier("movieNight.calendar.agenda")
    }

    private func dayButton(_ date: Date) -> some View {
        let selected = month.calendar.isDate(date, inSameDayAs: selectedDay)
        let events = month.events(on: date)
        return Button { selectedDay = month.calendar.startOfDay(for: date) } label: {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                Label(MovieNightCalendarDateLabel.full(date, calendar: month.calendar),
                    systemImage: selected ? "checkmark.circle.fill" : "calendar")
                    .font(.subheadline.weight(.semibold))
                Text(events.isEmpty ? "Keine Filmabende" : events.map {
                    $0.suggestedMovie?.title ?? "Filmabend mit \($0.proposerName)"
                }.joined(separator: " · "))
                .font(.caption).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(displaySettings.metrics.rowPadding)
            .movieNightInsetSurface()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(([MovieNightCalendarDateLabel.day(date, eventCount: events.count, calendar: month.calendar)]
            + events.map { $0.suggestedMovie?.title ?? "Filmabend mit \($0.proposerName)" }).joined(separator: ", "))
        .accessibilityValue(selected ? "Ausgewählt" : "")
        .accessibilityHint("Filmabende für diesen Tag anzeigen")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("movieNight.calendar.day.\(date.timeIntervalSince1970)")
    }
}
