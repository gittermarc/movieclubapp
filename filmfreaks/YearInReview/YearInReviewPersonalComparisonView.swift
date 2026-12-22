import Foundation
internal import SwiftUI

struct YearInReviewPersonalComparisonView: View {
    @MovieDetailTheme private var theme
    let snapshot: YearInReviewPersonalSnapshot

    private var report: YearInReviewPersonalReport { snapshot.report }

    var body: some View {
        StatsDashboardCard(title: "Dein Notenvergleich", systemImage: "plusminus") {
            if report.comparableFilmCount == 0 {
                Text("Für die Filme mit deiner Note gibt es noch keine andere Bewertung mit Note.")
                    .accessibilityIdentifier("yearInReview.personal.noComparison")
            } else {
                differences
                YearInReviewDivider()
                peers
            }
        }
    }

    @ViewBuilder
    private var differences: some View {
        let leaders = report.largestGap
        if leaders.count == 0 {
            Text("Deine Note entspricht bei jedem vergleichbaren Film dem Schnitt der übrigen Noten.")
                .accessibilityIdentifier("yearInReview.personal.agreement")
        } else {
            Text("Größte Abweichung")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            YearInReviewTieView(count: leaders.count, noun: "Filme")
            ForEach(Array(leaders.examples.enumerated()), id: \.element.filmID) { position, gap in
                Text(verbatim: YearInReviewPersonalText.title(gap.filmID, in: snapshot.filmTitles))
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("yearInReview.personal.difference.\(position)")
                Text(verbatim: YearInReviewPersonalText.gap(gap))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                    .accessibilityIdentifier("yearInReview.personal.difference.value.\(position)")
                Text(verbatim: YearInReviewPersonalText.basis(gap))
                    .accessibilityIdentifier("yearInReview.personal.difference.basis.\(position)")
            }
        }
    }

    @ViewBuilder
    private var peers: some View {
        let leaders = report.mostSimilar
        if leaders.count == 0 {
            Text(verbatim: YearInReviewPersonalText.noPeer(report))
                .accessibilityIdentifier("yearInReview.personal.noPeer")
        } else {
            Text("Am ähnlichsten bewertet")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            YearInReviewTieView(count: leaders.count, noun: "Mitglieder")
            ForEach(Array(leaders.examples.enumerated()), id: \.element.memberID) { position, peer in
                Text(verbatim: snapshot.peerNames[peer.memberID] ?? "Mitglied ohne eindeutigen Namen")
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("yearInReview.personal.peer.\(position)")
                Text(verbatim: YearInReviewPersonalText.peer(peer))
                    .monospacedDigit()
                    .accessibilityIdentifier("yearInReview.personal.peer.value.\(position)")
            }
            Text(verbatim: YearInReviewPersonalText.peerRule)
                .font(.footnote)
                .foregroundStyle(theme.metadata)
        }
    }
}
