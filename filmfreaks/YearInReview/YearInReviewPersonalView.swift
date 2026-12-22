import Foundation
internal import SwiftUI

/// The shared header owns the year and profile. These sections use only personal facts.
struct YearInReviewPersonalView: View {
    @MovieDetailTheme private var theme
    let snapshot: YearInReviewPersonalSnapshot
    var onOpenCard: (() -> Void)? = nil
    var entry: YearInReviewStoryEntryView? = nil
    var numbersRequest: UUID? = nil
    @EnvironmentObject private var displaySettings: DisplaySettings

    private var report: YearInReviewPersonalReport { snapshot.report }

    var body: some View {
        activity
        if report.filmCount > 0, let onOpenCard {
            YearInReviewCardEntry(open: onOpenCard)
        }
        if let comparison = snapshot.comparison {
            YearInReviewComparisonView(comparison: comparison)
        }
        if report.filmCount > 0 {
            busiestMonths
            if report.numericCount > 0 {
                highestScores
                YearInReviewPersonalComparisonView(snapshot: snapshot)
            }
            YearInReviewPersonalCreditsView(report: report)
        }
        YearInReviewPersonalMonths()
    }

    private var activity: some View {
        StatsDashboardCard(title: "Filme mit deinem Beitrag", systemImage: "text.bubble") {
            Text(verbatim: YearInReviewViewText.films(report.filmCount))
                .font(.largeTitle.bold())
                .monospacedDigit()
                .accessibilityIdentifier("yearInReview.personal.films")
                .yearInReviewFootprint(.films)
                .modifier(YearInReviewNumbersAnchor(request: numbersRequest))
            if report.filmCount > 0, let entry { entry }
            Text(verbatim: YearInReviewPersonalText.numeric(report.numericCount))
                .accessibilityIdentifier("yearInReview.personal.numeric")
            if report.filmCount == 0 {
                Text("Für dieses Jahr gibt es noch keinen Beitrag von dir.")
                    .accessibilityIdentifier("yearInReview.personal.empty")
                    .yearInReviewFootprint(.empty)
            } else {
                Text("Auch ein reiner Text zählt als Beitrag. Die Zahl sagt nichts darüber aus, bei welchen Filmabenden du dabei warst.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                YearInReviewDivider()
                if let mean = report.average {
                    VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                        Text(verbatim: YearInReviewPersonalText.averageTitle(report.numericCount))
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("yearInReview.personal.averageTitle")
                        Text(verbatim: YearInReviewPersonalText.score(mean))
                            .font(.title.bold())
                            .monospacedDigit()
                            .accessibilityIdentifier("yearInReview.personal.average")
                    }
                    .accessibilityElement(children: .contain)
                    Text("Pro Film zählt dein Fazit. Fehlt es, zählt der Schnitt deiner vergebenen Kriterien.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                } else {
                    Text("Deine Beiträge enthalten nur Text. Ohne Note gibt es kein Jahresmittel und keinen Notenvergleich.")
                        .accessibilityIdentifier("yearInReview.personal.textOnly")
                }
            }
        }
    }

    private var busiestMonths: some View {
        let leaders = report.busiestMonths
        return StatsDashboardCard(title: leaders.count > 1 ? "Stärkste Monate" : "Stärkster Monat",
                                  systemImage: "calendar") {
            YearInReviewTieView(count: leaders.count, noun: "Monate")
            ForEach(Array(leaders.examples.enumerated()), id: \.element.id) { position, month in
                Text(verbatim: YearInReviewViewText.month(month.id) + " · " + YearInReviewViewText.films(month.filmCount))
                    .font(.title3.bold())
                    .accessibilityIdentifier("yearInReview.personal.busiest.\(position)")
            }
            Text("Jeder Film mit deinem Beitrag zählt einmal im Monat der Sichtung.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
    }

    private var highestScores: some View {
        let title = report.numericCount == 1 ? "Dein einziger Film mit Note" : "Von dir am höchsten bewertet"
        return StatsDashboardCard(title: title, systemImage: "star") {
            YearInReviewTieView(count: report.bestRated.count, noun: "Filme")
            ForEach(Array(report.bestRated.examples.enumerated()), id: \.element.filmID) { position, film in
                Text(verbatim: YearInReviewPersonalText.title(film.filmID, in: snapshot.filmTitles))
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("yearInReview.personal.best.\(position)")
                Text(verbatim: YearInReviewPersonalText.score(film.value))
                    .monospacedDigit()
                    .accessibilityIdentifier("yearInReview.personal.best.value.\(position)")
            }
        }
    }
}
