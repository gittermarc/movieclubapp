internal import SwiftUI

struct ClubHomeResponsesView: View {
    let snapshot: ClubHomeSnapshot
    let open: (ClubHomeAction) -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Deine Filmabend-Antworten").font(.headline).accessibilityAddTraits(.isHeader)
            if snapshot.pendingResponseCount > 0 {
                Text(snapshot.pendingResponseCount == 1
                     ? "1 offene Antwort" : "\(snapshot.pendingResponseCount) offene Antworten")
                    .font(.subheadline).foregroundStyle(colors.details)
                    .accessibilityIdentifier("shell.club.pending-count")
                ForEach(Array(snapshot.pendingResponseNights.prefix(3)), id: \.event.id) { night in
                    ClubHomeActionRow(action: { open(.movieNight(eventID: night.event.id)) }) {
                        ClubHomePendingNightLabel(night: night)
                    }
                    .padding(.vertical, displaySettings.metrics.compactRowVerticalPadding)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Öffnet den Filmabend. Dort kannst du zu- oder absagen.")
                    .accessibilityIdentifier("shell.club.pending.\(night.event.id.uuidString)")
                }
                ClubHomeSecondaryButton(title: "Alle offenen Antworten", systemImage: "calendar.badge.clock") {
                    open(.allResponses)
                }
                    .accessibilityIdentifier("shell.club.all-responses")
            } else if snapshot.sourceState.isLoading {
                Text("Die kommenden Filmabende werden geladen.").foregroundStyle(colors.details)
            } else if snapshot.sourceState.refreshMessage != nil {
                Text("Deine offenen Filmabend-Antworten können gerade nicht vollständig ermittelt werden. Aktualisiere den Club erneut.")
                    .font(.subheadline).foregroundStyle(colors.details)
            } else {
                Text("Zurzeit sind keine Antworten auf kommende Filmabende offen.")
                    .font(.subheadline).foregroundStyle(colors.details)
            }
        }
    }
}
