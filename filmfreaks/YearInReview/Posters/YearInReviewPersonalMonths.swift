import Foundation
internal import SwiftUI

/// The personal report has no monthly chart of its own. Take the twelve
/// time boundaries from the shared calendar and counts only from this profile.
nonisolated struct YearInReviewPersonalMonth: Identifiable, Equatable, Sendable {
    let id: Int
    let phase: YearInReviewMonth.Phase
    let count: Int?
}

extension YearInReviewModel {
    var personalMonths: [YearInReviewPersonalMonth] {
        guard perspective == .personal, let personal, let snapshot, let selectedFilmCalendar,
              personal.report.range == snapshot.report.range else { return [] }
        return snapshot.report.months.map { bin in
            let count: Int? = bin.totals == nil ? nil : selectedFilmCalendar.films(in: bin.month).count
            return YearInReviewPersonalMonth(id: bin.month, phase: bin.phase, count: count)
        }
    }
}

private nonisolated struct YearInReviewMonthsKey: EnvironmentKey {
    static let defaultValue: [YearInReviewPersonalMonth] = []
}

extension EnvironmentValues {
    var yearInReviewPersonalMonths: [YearInReviewPersonalMonth] {
        get { self[YearInReviewMonthsKey.self] }
        set { self[YearInReviewMonthsKey.self] = newValue }
    }
}

struct YearInReviewPersonalMonths: View {
    @MovieDetailTheme private var theme
    @Environment(\.yearInReviewPersonalMonths) private var months
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .body) private var column: CGFloat = 210

    var body: some View {
        if !months.isEmpty {
            StatsDashboardCard(title: "Deine Filme nach Monat", systemImage: "calendar") {
                Text("Jeder Film mit deinem Beitrag zählt im Monat der Sichtung.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                StatsMetricGrid(minimumColumnWidth: column, spacing: 12,
                                forceSingleColumn: size.isAccessibilitySize, direction: direction) {
                    ForEach(months) { month in
                        Text(verbatim: label(month))
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("yearInReview.personal.month.\(month.id)")
                            .yearInReviewFootprint(.personalMonth(month.id))
                    }
                }
            }
        }
    }

    private func label(_ month: YearInReviewPersonalMonth) -> String {
        let name = YearInReviewViewText.month(month.id)
        guard let count = month.count else { return name + " · noch nicht begonnen" }
        let current = month.phase == .current ? " (läuft)" : ""
        return name + current + " · " + YearInReviewViewText.films(count)
    }
}
