internal import SwiftUI

/// Grid and agenda share one snapshot projection and the parent's selection.
struct MovieNightCalendarMonthView: View {
    let monthAnchor: Date
    @Binding var selectedDay: Date
    let events: [MovieNightEvent]
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .body) private var minimumDayWidth: CGFloat = 44

    var body: some View {
        let month = MovieNightCalendarMonthPresentation(monthAnchor: monthAnchor, events: events)
        let gap = displaySettings.metrics.cardInnerSpacing / 2
        Group {
            if textSize.isAccessibilitySize {
                MovieNightCalendarAgendaView(month: month, selectedDay: $selectedDay)
            } else {
                ViewThatFits(in: .horizontal) {
                    MonthGridView(month: month, selectedDay: $selectedDay)
                        .frame(minWidth: minimumDayWidth * 7 + gap * 6 + displaySettings.metrics.cardPadding * 2)
                    MovieNightCalendarAgendaView(month: month, selectedDay: $selectedDay)
                }
            }
        }
    }
}
