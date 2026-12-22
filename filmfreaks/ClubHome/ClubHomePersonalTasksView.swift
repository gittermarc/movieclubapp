internal import SwiftUI

struct ClubHomePersonalTasksView: View {
    let snapshot: ClubHomeSnapshot
    let onMembers: () -> Void
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.clubRatingDraftSource) private var draftSource
    @ClubHomeTheme private var colors

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            ClubHomeSectionTitle(title: "Für dich")
            if !snapshot.context.hasCurrentMembers {
                Text("Die Mitglieder deiner aktuellen Gruppe werden vorbereitet.")
                    .foregroundStyle(colors.details)
            } else if snapshot.context.personalRatingContext.members.isEmpty {
                Text("Legt zuerst die Mitglieder eures Clubs an. Danach erscheinen hier persönliche Aufgaben.")
                    .foregroundStyle(colors.details)
                ClubHomeSecondaryButton(title: "Mitglieder hinzufügen", systemImage: "person.badge.plus", action: onMembers)
                    .accessibilityIdentifier("shell.club.choose-profile")
            } else if !snapshot.context.hasPersonalContext {
                Text("Wähle dein Profil, um deine fehlenden Bewertungen und offenen Antworten zu sehen.")
                    .foregroundStyle(colors.details)
                ClubHomeSecondaryButton(title: "Mitglieder & Profil", systemImage: "person.crop.circle", action: onMembers)
                    .accessibilityIdentifier("shell.club.choose-profile")
            } else {
                if let source = draftSource {
                    ClubHomeDraftTasksView(home: snapshot, open: open,
                        drafts: source.catalog, movieStore: source.movieStore)
                } else {
                    ClubHomeRatingsView(snapshot: snapshot, open: open)
                }
                ClubHomeDivider()
                ClubHomeResponsesView(snapshot: snapshot, open: open)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(ClubHomeSurface())
    }

    private func open(_ action: ClubHomeAction) {
        navigate(.club(.init(context: snapshot.context, action: action)))
    }
}
