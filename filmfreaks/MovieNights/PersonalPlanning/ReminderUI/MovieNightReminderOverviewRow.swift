import Foundation
internal import SwiftUI

/// Receives values only. Rendering a row never reads settings or persistence.
struct MovieNightReminderOverviewRow: View {
    let row: MovieNightReminderRow
    let canOpen: Bool
    let onOpen: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(row.title).font(.headline).accessibilityAddTraits(.isHeader)
            Text("Gespeicherte Wahl: \(row.choice.leadTime.title)").font(.subheadline)
            Label(row.status.title, systemImage: row.status.systemImage)
                .font(.subheadline.weight(.semibold))
            Text(row.status.detail).font(.callout).foregroundStyle(.secondary)
            if let date = row.fireDate {
                Text("Zeit aus gewähltem Vorlauf: \(dateLabel(date))").font(.caption).foregroundStyle(.secondary)
            }
            Text("Filmabend: \(row.key.eventID.uuidString)")
                .font(.caption).foregroundStyle(.secondary)
            Button(action: onOpen) {
                Label("Wunsch prüfen / ausschalten", systemImage: "slider.horizontal.3")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .disabled(!canOpen)
            .accessibilityIdentifier("movieNight.reminderOverview.open.\(row.key.eventID.uuidString)")
            if !canOpen {
                Text("Zum Ändern wird die aktuelle Originalquelle für dieses Profil benötigt. Beendete Wünsche werden beim Wiedereinsetzen oder Wiederöffnen nicht automatisch aktiviert.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.reminderOverview.row.\(row.key.eventID.uuidString)")
    }

    private func dateLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("d. MMM y HH:mm")
        return formatter.string(from: date)
    }
}
