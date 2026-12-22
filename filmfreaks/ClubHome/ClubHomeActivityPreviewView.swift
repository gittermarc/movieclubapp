internal import SwiftUI

/// Activity taps open the existing complete feed, without marking this preview as read.
struct ClubHomeActivityPreviewView: View {
    let snapshot: ClubHomeSnapshot
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            ClubHomeSectionTitle(title: "Zuletzt im Club")
            if let activity = snapshot.activity {
                if activity.items.isEmpty {
                    Text("Hier erscheinen eure hinzugefügten Filme, Bewertungen und Filmabend-Aktivitäten.")
                        .font(.subheadline).foregroundStyle(colors.details)
                } else {
                    ForEach(Array(activity.items.prefix(3))) { event in
                        ClubHomeActionRow(action: openFeed) {
                            ClubHomeActivityLabel(event: event, context: snapshot.context)
                        }
                        .padding(.vertical, displaySettings.metrics.compactRowVerticalPadding)
                        .accessibilityElement(children: .combine)
                        .accessibilityHint("Öffnet den vollständigen Aktivitäten-Feed.")
                        .accessibilityIdentifier("shell.club.activity-preview.\(event.id)")
                    }
                }
            } else {
                Text("Aktivitäten werden vorbereitet.").font(.subheadline).foregroundStyle(colors.details)
            }
            ClubHomeSecondaryButton(title: "Alle Aktivitäten", systemImage: "bubble.left.and.bubble.right", action: openFeed)
                .accessibilityIdentifier("shell.club.activity")
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(ClubHomeSurface())
    }

    private func openFeed() {
        navigate(.club(.init(context: snapshot.context, action: .activity)))
    }
}
