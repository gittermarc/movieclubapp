internal import SwiftUI

struct ClubHomeRatingsView: View {
    let snapshot: ClubHomeSnapshot
    let open: (ClubHomeAction) -> Void
    var missingPreview: [Movie]? = nil
    var draftMissingCount: Int = 0
    var hasSubmittedDraftChanges: Bool = false
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Deine Bewertungen").font(.headline).accessibilityAddTraits(.isHeader)
            switch snapshot.personalRatingsState {
            case .unavailable:
                Text("Deine Filmsammlung ist gerade nicht verfügbar. Aktualisiere den Club, um deine Aufgaben zu laden.")
                    .foregroundStyle(colors.details)
                    .accessibilityIdentifier("shell.club.ratings-unavailable")
            case .loading:
                Text("Deine gesehenen Filme werden geladen.").foregroundStyle(colors.details)
            case .empty:
                Text("Sobald ihr einen gesehenen Film hinzufügt, kannst du ihn hier bewerten.")
                    .foregroundStyle(colors.details)
                ClubHomeSecondaryButton(title: "Film entdecken", systemImage: "magnifyingglass") { open(.discover) }
                    .accessibilityIdentifier("shell.club.discover")
            case .missing:
                Text(snapshot.missingRatingCount == 1
                     ? "1 fehlende Bewertung" : "\(snapshot.missingRatingCount) fehlende Bewertungen")
                    .font(.subheadline).foregroundStyle(colors.details)
                    .accessibilityIdentifier("shell.club.missing-ratings-count")
                if draftMissingCount > 0 {
                    Text("Davon \(draftMissingCount) als Entwurf. Ein Entwurf zählt erst nach der Abgabe als Bewertung.")
                        .font(.caption).foregroundStyle(colors.details)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("shell.club.missing-ratings-drafts")
                }
                ForEach(missingPreview ?? snapshot.missingRatingPreview) { movie in
                    ClubHomeRatingRow(movie: movie, context: snapshot.context) {
                        open(.ownRating(movieID: movie.id))
                    }
                }
                allRatings
                ClubHomeSecondaryButton(title: "Fehlende nacheinander bewerten", systemImage: "text.badge.checkmark") {
                    open(.startRatingRun)
                }
                .accessibilityHint("Startet einen Durchlauf der jetzt fehlenden eigenen Bewertungen. Jede Bewertung wird einzeln bestätigt.")
                .accessibilityIdentifier("shell.club.start-rating-run")
            case .current:
                Label(hasSubmittedDraftChanges ? "Für jeden Film ist eine Bewertung abgegeben"
                      : "Deine Bewertungen sind auf dem aktuellen Stand", systemImage: "checkmark.circle")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("shell.club.ratings-complete")
                allRatings
            case .incomplete:
                Text("Dein Bewertungsstand ist noch nicht vollständig geklärt. Prüfe die verfügbaren Beiträge oder aktualisiere den Club.")
                    .font(.subheadline).foregroundStyle(colors.details)
                    .accessibilityIdentifier("shell.club.ratings-incomplete")
                allRatings
            }
        }
    }

    private var allRatings: some View {
        ClubHomeSecondaryButton(title: "Alle fehlenden Bewertungen", systemImage: "line.3.horizontal.decrease.circle") {
            open(.missingRatings)
        }
            .accessibilityHint("Öffnet Gesehen mit dem Filter Fehlende eigene Bewertung und setzt Suche und Personenfilter zurück.")
            .accessibilityIdentifier("shell.club.missing-ratings")
    }
}
