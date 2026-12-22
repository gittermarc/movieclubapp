import Foundation
internal import SwiftUI

struct YearInReviewScoresView: View {
    @MovieDetailTheme private var theme
    let snapshot: YearInReviewSnapshot

    private var report: YearInReviewClubReport { snapshot.report }

    var body: some View {
        StatsDashboardCard(title: "Jahresmittel", systemImage: "star") {
            if let mean = report.totals.average {
                Text(YearInReviewViewText.number(mean) + " von 10")
                    .font(.title.bold())
                    .monospacedDigit()
                    .accessibilityIdentifier("yearInReview.average")
                Text(YearInReviewViewText.basis(report.totals))
                    .accessibilityIdentifier("yearInReview.basis")
                Text("Im Jahres- und Monatsmittel zählt jede einzelne Note gleich. Fehlt das Fazit, zählt der persönliche Schnitt der bewerteten Kriterien.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            } else if let reason = report.bestRated.reason {
                Text(YearInReviewViewText.reason(reason))
                    .accessibilityIdentifier("yearInReview.noAverage")
            }
            Text("Reiner Text zählt als Beitrag und bleibt beim Mittel außen vor.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
        if report.totals.numericCount > 0 {
            YearInReviewFilmView(leaders: report.bestRated, titles: snapshot.filmTitles, ranking: .rating)
            YearInReviewFilmView(leaders: report.mostDivisive, titles: snapshot.filmTitles, ranking: .spread)
        }
    }
}

private struct YearInReviewFilmView: View {
    @MovieDetailTheme private var theme
    enum Ranking { case rating, spread }

    let leaders: YearInReviewLeaders<YearInReviewFilmEvidence>
    let titles: [UUID: String]
    let ranking: Ranking

    private var byRating: Bool { ranking == .rating }
    private var key: String { byRating ? "yearInReview.best" : "yearInReview.spread" }

    var body: some View {
        StatsDashboardCard(title: byRating ? "Am besten bewertet" : "Hier wart ihr euch am wenigsten einig",
                           systemImage: byRating ? "trophy" : "arrow.left.and.right") {
            if let reason = leaders.reason {
                Text(YearInReviewViewText.reason(reason))
                    .accessibilityIdentifier(key + ".reason")
            }
            YearInReviewTieView(count: leaders.count, noun: "Filme")
            ForEach(Array(leaders.examples.enumerated()), id: \.element.filmID) { position, evidence in
                let title = titles[evidence.filmID]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                Text(verbatim: title.isEmpty ? "Film ohne Titel" : title)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("\(key).\(position)")
                if let value = detail(evidence) {
                    Text(value)
                        .monospacedDigit()
                        .accessibilityIdentifier("\(key).value.\(position)")
                }
            }
            if byRating {
                Text("Für die Filmwertung zählen zuerst nur die Fazits. Gibt es keines, zählen die persönlichen Kriterienwerte. Der Spitzenplatz braucht mindestens zwei gewertete Stimmen.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            } else if leaders.count > 0 {
                Text("Je weiter eure Einzelnoten auseinanderliegen, desto größer ist die Streuung. Wir vergleichen Filme mit mindestens zwei Einzelnoten.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
        }
    }

    private func detail(_ film: YearInReviewFilmEvidence) -> String? {
        switch ranking {
        case .rating:
            guard let rating = film.rating else { return nil }
            let source = rating.source == .fazit ? "Fazitstimmen" : "Kriterienwerte"
            return "\(YearInReviewViewText.number(rating.value)) von 10 · \(rating.voteCount) \(source)"
        case .spread:
            guard let deviation = film.deviation else { return nil }
            return "Streuung \(YearInReviewViewText.number(deviation)) · \(film.individualCount) Einzelnoten"
        }
    }
}
