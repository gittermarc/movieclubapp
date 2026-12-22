import Foundation
internal import SwiftUI

struct YearInReviewPersonalCreditsView: View {
    @MovieDetailTheme private var theme
    let report: YearInReviewPersonalReport

    var body: some View {
        genres
        StatsDashboardCard(title: "Regie und Besetzung", systemImage: "person.2") {
            Text("Wer taucht in deinen Filmen am häufigsten auf? Für Regie und Besetzung zählen wir getrennt. Pro Person müssen es mindestens \(YearInReviewPersonalRules.minimumPersonFilms) Filme sein.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
            people(report.directors, title: "Regie", key: "director")
            YearInReviewDivider()
            people(report.cast, title: "Besetzung", key: "cast")
        }
    }

    private var genres: some View {
        let genres = report.genres
        let leaders = genres.mostFrequent
        return StatsDashboardCard(title: leaders.count == 1 ? "Häufigstes Genre" : "Häufigste Genres",
                                  systemImage: "film.stack") {
            if let reason = leaders.reason {
                Text(verbatim: YearInReviewViewText.reason(reason))
            }
            YearInReviewTieView(count: leaders.count, noun: "Genres")
            ForEach(Array(leaders.examples.enumerated()), id: \.element.id) { position, example in
                if let genre = MovieSelectionGenre.catalog.first(where: { $0.id == example.id }) {
                    Text(verbatim: genre.name + " · " + YearInReviewViewText.films(example.filmCount))
                        .font(.title3.bold())
                        .accessibilityIdentifier("yearInReview.personal.genre.\(position)")
                }
            }
            Text(verbatim: "Filme mit bekanntem Genre · \(genres.coveredFilmCount) von \(genres.filmCount)")
                .accessibilityIdentifier("yearInReview.personal.coverage")
            if genres.coveredFilmCount > 0 {
                Text("Ein Film kann zu mehreren Genres zählen. Die Häufigkeit sagt nichts über deine Wertung aus.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
        }
    }

    @ViewBuilder
    private func people(_ people: YearInReviewPeople, title: String, key: String) -> some View {
        let leaders = people.mostFrequent
        Text(verbatim: title)
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
        if leaders.count == 0 {
            Text(people.coveredFilmCount == 0 ? "Keine Angaben verfügbar." : "Niemand ist mehrfach genannt.")
                .accessibilityIdentifier("yearInReview.personal.\(key).empty")
        }
        YearInReviewTieView(count: leaders.count, noun: "Personen")
        ForEach(Array(leaders.examples.enumerated()), id: \.element.id) { position, person in
            Text(verbatim: person.name + " · " + YearInReviewViewText.films(person.filmCount))
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("yearInReview.personal.\(key).\(position)")
        }
        if Set(leaders.examples.map(\.name)).count < leaders.examples.count {
            Text("Gleiche Namen stehen hier für verschiedene Personen.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
        Text(verbatim: "Filme mit Angaben · \(people.coveredFilmCount) von \(people.filmCount)")
            .accessibilityIdentifier("yearInReview.personal.\(key).coverage")
    }
}
