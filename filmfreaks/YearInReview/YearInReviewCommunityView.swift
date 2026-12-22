import Foundation
internal import SwiftUI

struct YearInReviewCommunityView: View {
    @MovieDetailTheme private var theme
    let snapshot: YearInReviewSnapshot

    private var genres: YearInReviewGenres { snapshot.report.genres }
    private var leaders: YearInReviewLeaders<YearInReviewFrequency<UUID>> {
        snapshot.report.mostContributions
    }

    var body: some View {
        StatsDashboardCard(title: genres.mostFrequent.count == 1 ? "Häufigstes Genre" : "Häufigste Genres",
                           systemImage: "film.stack") {
            let top = genres.mostFrequent
            if let reason = top.reason {
                Text(YearInReviewViewText.reason(reason))
            }
            YearInReviewTieView(count: top.count, noun: "Genres")
            ForEach(Array(top.examples.enumerated()), id: \.element.id) { position, item in
                if let genre = MovieSelectionGenre.catalog.first(where: { $0.id == item.id }) {
                    Text(genre.name + " · " + YearInReviewViewText.films(item.filmCount))
                        .font(.title3.bold())
                        .accessibilityIdentifier("yearInReview.genre.\(position)")
                }
            }
            Text("Filme mit bekanntem Genre · \(genres.coveredFilmCount) von \(genres.filmCount)")
                .accessibilityIdentifier("yearInReview.coverage")
            if genres.coveredFilmCount > 0 {
                Text("Ein Film kann zu mehreren Genres zählen. Wie oft ihr ein Genre seht, sagt nichts darüber aus, wie gut es euch gefällt.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
        }
        StatsDashboardCard(title: "Meiste Beiträge", systemImage: "text.bubble") {
            if let winner = leaders.examples.first {
                let count = YearInReviewViewText.contributions(winner.filmCount)
                if leaders.count > 1 {
                    Text("Gleichstand · \(leaders.count) Mitglieder · je \(count)")
                        .font(.title3.bold())
                        .accessibilityIdentifier("yearInReview.contributors")
                } else {
                    Text(verbatim: snapshot.leadingMemberName.map { $0 + " · " + count } ?? count)
                        .font(.title3.bold())
                        .accessibilityIdentifier("yearInReview.contributors")
                }
            } else if let reason = leaders.reason {
                Text(YearInReviewViewText.reason(reason))
            }
            Text("Pro Film zählt ein Beitrag je heutigem Mitglied. Ein Beitrag verrät nicht, wer beim Filmabend dabei war.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
    }
}

struct YearInReviewTieView: View {
    let count: Int
    let noun: String

    var body: some View {
        if count > 1 {
            let limit = YearInReviewClubRules.exampleLimit
            let prefix = "Gleichstand · \(count) \(noun)"
            Text(count > limit ? "\(prefix), davon \(limit) Beispiele" : prefix)
                .font(.subheadline.weight(.semibold))
        }
    }
}
