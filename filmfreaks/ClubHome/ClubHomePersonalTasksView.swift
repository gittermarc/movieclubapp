internal import SwiftUI

struct ClubHomePersonalTasksView: View {
    let snapshot: ClubHomeSnapshot
    let onMembers: () -> Void
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            ClubHomeSectionTitle(title: "Für dich")
            if !snapshot.context.hasCurrentMembers {
                Text("Die Mitglieder deiner aktuellen Gruppe werden vorbereitet.")
                    .foregroundStyle(.secondary)
            } else if snapshot.context.personalRatingContext.members.isEmpty {
                Text("Legt zuerst die Mitglieder eures Clubs an. Danach erscheinen hier persönliche Aufgaben.")
                    .foregroundStyle(.secondary)
                Button("Mitglieder hinzufügen", action: onMembers)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("shell.club.choose-profile")
            } else if !snapshot.context.hasPersonalContext {
                Text("Wähle dein Profil, um deine fehlenden Bewertungen und offenen Antworten zu sehen.")
                    .foregroundStyle(.secondary)
                Button("Mitglieder & Profil", action: onMembers)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("shell.club.choose-profile")
            } else {
                ratings
                Divider()
                responses
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var ratings: some View {
        Text("Deine Bewertungen").font(.headline).accessibilityAddTraits(.isHeader)
        if !snapshot.sourceState.isCollectionAvailable {
            Text("Deine Filmsammlung ist gerade nicht verfügbar. Aktualisiere den Club, um deine Aufgaben zu laden.")
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("shell.club.ratings-unavailable")
        } else if snapshot.sourceState.isLoading, snapshot.watchedMovieCount == 0 {
            Text("Deine gesehenen Filme werden geladen.").foregroundStyle(.secondary)
        } else if snapshot.watchedMovieCount == 0 {
            Text("Sobald ihr einen gesehenen Film hinzufügt, kannst du ihn hier bewerten.")
                .foregroundStyle(.secondary)
            Button("Film entdecken", systemImage: "magnifyingglass") { open(.discover) }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("shell.club.discover")
        } else {
            if snapshot.missingRatingCount > 0 {
                Text(snapshot.missingRatingCount == 1
                     ? "Für einen gesehenen Film fehlt deine Bewertung."
                     : "Bei \(snapshot.missingRatingCount) gesehenen Filmen fehlt deine Bewertung.")
                    .font(.subheadline).foregroundStyle(.secondary)
                ForEach(Array(snapshot.missingRatingPreview.prefix(3))) { movie in
                    ClubHomeActionRow(action: { open(.ownRating(movieID: movie.id)) }) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(movie.title).font(.headline)
                            if displaySettings.showMovieYearInLists, !movie.year.isEmpty {
                                Text(movie.year).font(.caption).foregroundStyle(.secondary)
                            }
                            Label("Jetzt bewerten", systemImage: "star.bubble")
                                .font(.subheadline)
                                .foregroundStyle(displaySettings.tintColor)
                        }
                    }
                    .accessibilityHint("Öffnet deine eigene Bewertung im gemeinsamen Bewertungsablauf.")
                    .accessibilityIdentifier("shell.club.rating.\(movie.id.uuidString)")
                }
            } else {
                Text("Hier erscheinen Filme, bei denen deine Bewertung noch fehlt.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Button("Alle fehlenden Bewertungen", systemImage: "line.3.horizontal.decrease.circle") {
                open(.missingRatings)
            }
            .buttonStyle(.bordered)
            .accessibilityHint("Öffnet Gesehen mit dem Filter Fehlende eigene Bewertung und setzt Suche und Personenfilter zurück.")
            .accessibilityIdentifier("shell.club.missing-ratings")
        }
    }

    private var responses: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Deine Filmabend-Antworten").font(.headline).accessibilityAddTraits(.isHeader)
            if snapshot.pendingResponseCount > 0 {
                Text(snapshot.pendingResponseCount == 1
                     ? "Für einen kommenden Filmabend steht deine Antwort aus."
                     : "Für \(snapshot.pendingResponseCount) kommende Filmabende steht deine Antwort aus.")
                    .font(.subheadline).foregroundStyle(.secondary)
                ForEach(Array(snapshot.pendingResponseNights.prefix(3)), id: \.event.id) { night in
                    ClubHomeActionRow(action: { open(.movieNight(eventID: night.event.id)) }) {
                        ClubHomePendingNightLabel(night: night)
                    }
                    .accessibilityHint("Öffnet den Filmabend. Dort kannst du zu- oder absagen.")
                    .accessibilityIdentifier("shell.club.pending.\(night.event.id.uuidString)")
                }
                Button("Alle offenen Antworten", systemImage: "calendar.badge.clock") { open(.allResponses) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("shell.club.all-responses")
            } else if snapshot.sourceState.isLoading {
                Text("Die kommenden Filmabende werden geladen.").foregroundStyle(.secondary)
            } else {
                Text("Zurzeit sind keine Antworten auf kommende Filmabende offen.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private func open(_ action: ClubHomeAction) {
        navigate(.club(.init(context: snapshot.context, action: action)))
    }
}

struct ClubHomePendingNightLabel: View {
    let night: ClubHomeMovieNightSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(night.clubDateText).font(.headline)
            Text(night.clubStatusText).font(.subheadline).foregroundStyle(.secondary)
            if let movie = night.event.suggestedMovie {
                Text(movie.title).font(.subheadline)
            }
            Text("Antwort ansehen").font(.subheadline).foregroundStyle(.tint)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
