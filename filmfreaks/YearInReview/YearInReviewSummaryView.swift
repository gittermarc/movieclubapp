import Foundation
internal import SwiftUI

struct YearInReviewSummaryView: View {
    let snapshot: YearInReviewSnapshot
    let onSelect: (Int) -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .caption) private var columnWidth: CGFloat = 180

    private var report: YearInReviewClubReport { snapshot.report }
    private var totals: YearInReviewTotals { report.totals }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            yearMenu
            Text(YearInReviewViewText.cutoff(snapshot))
                .font(.subheadline)
                .accessibilityIdentifier("yearInReview.cutoff")
            Text(YearInReviewViewText.films(totals.filmCount))
                .font(.largeTitle.bold())
                .monospacedDigit()
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("yearInReview.films")
            if let year = snapshot.fallbackFromYear {
                Text(verbatim: "Für \(year) gibt es keine Filme mehr. Ihr seht wieder \(report.year).")
                    .accessibilityIdentifier("yearInReview.yearChanged")
            }
            if totals.filmCount == 0 {
                Text(YearInReviewViewText.emptyYear(snapshot))
                    .accessibilityIdentifier("yearInReview.empty")
            } else {
                activity
                Text("Jeder Film mit Sichtungsdatum zählt einmal, auch ohne Bewertung. Die Statistikfilter gelten hier nicht.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if report.undatedClubFilmCount > 0 {
                Divider()
                Text(YearInReviewViewText.films(report.undatedClubFilmCount) + " ohne Sichtungsdatum")
                    .font(.subheadline.bold())
                    .accessibilityIdentifier("yearInReview.undated")
                Text("Diese Angabe gilt für den gesamten Club. Filme ohne Datum bleiben außerhalb der Jahreszahlen.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .statsCardSurface()
    }

    private var yearMenu: some View {
        Menu {
            ForEach(snapshot.years, id: \.self) { year in
                // Buttons also report an explicit choice of the initially selected year.
                Button {
                    onSelect(year)
                } label: {
                    if year == report.year {
                        Label(String(year), systemImage: "checkmark")
                    } else {
                        Text(verbatim: String(year))
                    }
                }
                .accessibilityIdentifier("yearInReview.year.\(year)")
            }
        } label: {
            HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
                if !textSize.isAccessibilitySize {
                    Image(systemName: "calendar").accessibilityHidden(true)
                }
                Text(verbatim: String(report.year)).font(.title2.bold())
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("Jahr wählen")
        .accessibilityValue(Text(verbatim: String(report.year)))
        .accessibilityIdentifier("yearInReview.year")
    }

    private var activity: some View {
        StatsMetricGrid(minimumColumnWidth: columnWidth, spacing: displaySettings.metrics.cardInnerSpacing,
                        forceSingleColumn: textSize.isAccessibilitySize, direction: direction) {
            let count = totals.filmsWithContributions
            StatsKPICard(title: "Beiträge", value: String(totals.contributionCount),
                         subtitle: count == 1 ? "Zu einem Film" : "Zu \(count) Filmen", systemImage: "text.bubble")
                .accessibilityElement(children: .combine)
            StatsKPICard(title: "Mitglieder mit Beitrag",
                         value: report.memberCount == 0 ? "Keine" : "\(totals.activeMemberCount) von \(report.memberCount)",
                         subtitle: "Heutige Gruppe", systemImage: "person.2")
                .accessibilityElement(children: .combine)
        }
    }
}
