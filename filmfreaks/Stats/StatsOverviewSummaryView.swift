import Foundation
internal import SwiftUI

/// Formats the existing snapshot; does not aggregate or load statistics.
struct StatsOverviewSummaryView: View {
    let snapshot: StatsSnapshot
    let ratingDisplayMode: RatingDisplayMode
    let mostRecentDateText: String?
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var layoutDirection
    @ScaledMetric(relativeTo: .body) private var minimumColumnWidth: CGFloat = 150

    @MovieDetailTheme private var theme

    var body: some View {
        StatsDashboardCard(title: "Auf einen Blick", systemImage: "chart.bar") {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                StatsMetricGrid(minimumColumnWidth: minimumColumnWidth,
                    spacing: displaySettings.metrics.cardInnerSpacing,
                    forceSingleColumn: dynamicTypeSize.isAccessibilitySize, direction: layoutDirection) {
                    StatsKPICard(title: "Filme", value: "\(snapshot.filteredMovies.count) Filme",
                        subtitle: "im gewählten Zeitraum und Ort", systemImage: "film")
                    StatsKPICard(title: "Durchschnitt", value: averageText,
                        subtitle: "von 10 · \(ratingDisplayMode.label)", systemImage: "star.fill")
                    StatsKPICard(title: "Beiträge", value: "\(snapshot.totalRatingsCount)",
                        subtitle: "davon \(snapshot.numericRatingsCount) mit Zahlenwertung", systemImage: "text.bubble.fill")
                    StatsKPICard(title: "Bewertungsabdeckung",
                        value: "\(snapshot.ratedMoviesCount) von \(snapshot.filteredMovies.count)",
                        subtitle: "\(snapshot.ratingCoveragePercentText) der Filme mit mindestens einem Beitrag",
                        systemImage: "checkmark.seal.fill")
                }
                Text("\(snapshot.activeReviewersCount) Mitglieder haben im aktuellen Filter bewertet.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                if let mostRecentDateText {
                    Text("Zuletzt gesehen: \(mostRecentDateText)")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                }
            }
        }
        .accessibilityIdentifier("stats.overview.summary")
    }

    private var averageText: String {
        snapshot.overallAverageRating.map { String(format: "%.1f", $0) } ?? "–"
    }
}
