internal import SwiftUI

/// Activity taps open the existing complete feed, without marking this preview as read.
struct ClubHomeActivityPreviewView: View {
    let snapshot: ClubHomeSnapshot
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            ClubHomeSectionTitle(title: "Zuletzt im Club")
            if let activity = snapshot.activity {
                if activity.items.isEmpty {
                    Text("Hier erscheinen eure hinzugefügten Filme, Bewertungen und Filmabend-Aktivitäten.")
                        .font(.subheadline).foregroundStyle(.secondary)
                } else {
                    ForEach(Array(activity.items.prefix(3))) { event in
                        ClubHomeActionRow(action: openFeed) {
                            ClubHomeActivityLabel(event: event)
                        }
                        .accessibilityHint("Öffnet den vollständigen Aktivitäten-Feed.")
                        .accessibilityIdentifier("shell.club.activity-preview.\(event.id)")
                    }
                }
            } else {
                Text("Aktivitäten werden vorbereitet.").font(.subheadline).foregroundStyle(.secondary)
            }
            Button("Alle Aktivitäten", systemImage: "bubble.left.and.bubble.right") { openFeed() }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("shell.club.activity")
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func openFeed() {
        navigate(.club(.init(context: snapshot.context, action: .activity)))
    }
}

private struct ClubHomeActivityLabel: View {
    let event: UnifiedGroupActivityEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(description).font(.subheadline)
            Text(event.date, format: .dateTime.day().month(.abbreviated).hour().minute())
                .font(.caption).foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var description: String {
        switch event.payload {
        case .movie(let movie):
            let actor = displayName(movie.actorName)
            switch movie.kind {
            case .movieAdded: return "\(actor) hat \(movie.movieTitle) hinzugefügt."
            case .movieRated: return "\(actor) hat \(movie.movieTitle) bewertet."
            }
        case .movieNight(let night):
            let actor = displayName(night.actorName)
            let date = night.eventStart.formatted(date: .abbreviated, time: .shortened)
            switch night.kind {
            case .proposed: return "\(actor) hat einen Filmabend für \(date) vorgeschlagen."
            case .responded:
                switch night.decision {
                case .accepted: return "\(actor) hat für den Filmabend am \(date) zugesagt."
                case .declined: return "\(actor) hat für den Filmabend am \(date) abgesagt."
                case .pending, .none: return "\(actor) hat die Antwort für den Filmabend am \(date) aktualisiert."
                }
            case .statusChanged:
                return "\(actor) hat den Status des Filmabends am \(date) geändert."
            case .deleted:
                return "\(actor) hat den Filmabend am \(date) gelöscht."
            }
        }
    }

    private func displayName(_ value: String?) -> String {
        let name = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Jemand" : name
    }
}
