internal import SwiftUI

/// The same planning-zone date and repeated-hour offset in both card sets.
struct MovieNightPollCalendarStamp: View {
    let time: MovieNightPollTimeLabel
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @MovieNightTheme private var theme

    var body: some View {
        if let day = time.calendarDay, !textSize.isAccessibilitySize {
            HStack(spacing: 10) {
                VStack(spacing: 0) {
                    Text(day.month.uppercased()).font(.caption2.bold())
                    Text(day.day).font(.title2.bold()).monospacedDigit()
                    Text(day.year).font(.caption2)
                }
                .fixedSize().padding(.horizontal, 8).padding(.vertical, 5)
                .foregroundStyle(theme.selection.foreground)
                .background(theme.selection.fill, in: RoundedRectangle(cornerRadius: display.pillCornerRadius))
                VStack(alignment: .leading, spacing: 3) {
                    Text(day.weekday).font(.headline)
                    Text(day.time).font(.subheadline)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            Text(time.primary).font(.headline).fixedSize(horizontal: false, vertical: true)
        }
    }

}
