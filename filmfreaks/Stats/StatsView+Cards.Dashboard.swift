internal import SwiftUI

extension StatsView {
    var overviewSummary: some View {
        StatsOverviewSummaryView(snapshot: currentSnapshot,
            ratingDisplayMode: displaySettings.ratingDisplayMode,
            mostRecentDateText: mostRecentWatchedDate.map { Self.recentDateFormatter.string(from: $0) })
    }
}
