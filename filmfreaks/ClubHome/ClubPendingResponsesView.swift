internal import SwiftUI

/// Reads the same context-gated Home projection; it has no local routing or response store.
struct ClubPendingResponsesView: View {
    @EnvironmentObject private var model: ClubHomeModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.appNavigation) private var navigate
    @ClubHomeTheme private var colors

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowPadding) {
                if let snapshot = model.snapshot {
                    content(snapshot)
                } else {
                    ClubHomeStatusView(
                        title: "Antworten werden geladen", message: "Die aktuellen Filmabende werden vorbereitet.",
                        isLoading: true
                    )
                }
            }
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(displaySettings.metrics.rowPadding + 6)
        }
        .background(colors.canvas.ignoresSafeArea())
        .foregroundStyle(colors.text)
        .fontDesign(displaySettings.preferredFontDesign)
        .tint(colors.accent)
        .navigationTitle("Offene Antworten")
        .accessibilityIdentifier("shell.club.responses-list")
    }

    @ViewBuilder
    private func content(_ snapshot: ClubHomeSnapshot) -> some View {
        if !snapshot.context.hasPersonalContext {
            ContentUnavailableView(
                "Profil auswählen", systemImage: "person.crop.circle",
                description: Text("Wähle dein Profil in der Club-Kontextzeile, um deine offenen Antworten zu sehen.")
            )
        } else if snapshot.sourceState.isLoading, snapshot.pendingResponseNights.isEmpty {
            ClubHomeStatusView(
                title: "Antworten werden geladen", message: "Die kommenden Filmabende werden geprüft.", isLoading: true
            )
        } else if snapshot.pendingResponseNights.isEmpty, snapshot.sourceState.refreshMessage != nil {
            ClubHomeStatusView(title: "Antworten nicht vollständig verfügbar",
                message: "Aktualisiere den Club erneut, um deine offenen Filmabend-Antworten zu prüfen.")
        } else if snapshot.pendingResponseNights.isEmpty {
            ContentUnavailableView(
                "Keine offenen Antworten", systemImage: "calendar.badge.checkmark",
                description: Text("Zurzeit stehen für dein Profil keine Antworten auf kommende Filmabende aus.")
            )
        } else {
            Text(snapshot.pendingResponseCount == 1
                 ? "Ein kommender Filmabend benötigt deine Antwort."
                 : "\(snapshot.pendingResponseCount) kommende Filmabende benötigen deine Antwort.")
                .font(.subheadline).foregroundStyle(colors.details)
            ForEach(snapshot.pendingResponseNights, id: \.event.id) { night in
                ClubHomeActionRow(action: {
                    navigate(.club(.init(context: snapshot.context, action: .movieNight(eventID: night.event.id))))
                }) {
                    ClubHomePendingNightLabel(night: night)
                }
                .accessibilityElement(children: .combine)
                .accessibilityHint("Öffnet den Filmabend mit den vorhandenen Antwortmöglichkeiten.")
                .accessibilityIdentifier("shell.club.pending.\(night.event.id.uuidString)")
                ClubHomeDivider()
            }
        }
    }
}
