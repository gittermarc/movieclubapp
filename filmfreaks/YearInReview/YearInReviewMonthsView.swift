import Foundation
internal import SwiftUI

struct YearInReviewMonthsView: View {
    let report: YearInReviewClubReport
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .body) private var columnWidth: CGFloat = 210

    private var leaders: YearInReviewLeaders<YearInReviewFrequency<Int>> {
        report.busiestMonths
    }

    var body: some View {
        StatsDashboardCard(title: leaders.count > 1 ? "Stärkste Monate" : "Stärkster Monat",
                           systemImage: "chart.bar.fill") {
            YearInReviewTieView(count: leaders.count, noun: "Monate")
            ForEach(Array(leaders.examples.enumerated()), id: \.element.id) { position, example in
                Text(YearInReviewViewText.month(example.id) + " · " + YearInReviewViewText.films(example.filmCount))
                    .font(.title3.bold())
                    .accessibilityIdentifier(position == 0 ? "yearInReview.busiest" : "yearInReview.busiest.\(position)")
            }
            YearInReviewDivider()
            Text("Monatsverlauf")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            StatsMetricGrid(minimumColumnWidth: columnWidth, spacing: displaySettings.metrics.rowHStackSpacing,
                            forceSingleColumn: textSize.isAccessibilitySize, direction: direction) {
                ForEach(report.months, id: \.month) { month in
                    YearInReviewMonthView(month: month, peak: leaders.examples.first?.filmCount ?? 0)
                }
            }
        }
    }
}

private struct YearInReviewMonthView: View {
    let month: YearInReviewMonth
    let peak: Int
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.compactRowVerticalPadding) {
            let name = YearInReviewViewText.month(month.month)
            if let totals = month.totals {
                let current = month.phase == .current ? " (läuft)" : ""
                Text(name + current + " · " + YearInReviewViewText.films(totals.filmCount))
                    .font(.subheadline.weight(.semibold))
                if peak > 0 {
                    ProgressView(value: Double(totals.filmCount), total: Double(peak))
                        .progressViewStyle(.linear)
                        .tint(accessibility.increasedContrast ? theme.text : (theme.palette?.accent ?? displaySettings.tintColor))
                        .accessibilityHidden(true)
                }
                if let mean = totals.average {
                    let basis = totals.numericCount == 1 ? "1 Zahl" : "\(totals.numericCount) Zahlen"
                    Text("Mittel \(YearInReviewViewText.number(mean)) von 10 · \(basis)")
                        .font(.footnote)
                } else if totals.filmCount > 0 {
                    Text("Keine Zahlenwertung")
                        .font(.footnote)
                }
            } else {
                let reason = month.phase == .upcoming ? "Steht noch aus" : "Außerhalb des Zeitraums"
                Text(name + " · " + reason)
                    .font(.subheadline)
                    .foregroundStyle(accessibility.increasedContrast ? theme.text : theme.metadata)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("yearInReview.month.\(month.month)")
    }
}
