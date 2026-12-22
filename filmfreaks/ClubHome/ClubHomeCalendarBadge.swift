import Foundation
internal import SwiftUI

struct ClubHomeCalendarBadge: View {
    let date: Date
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .body) private var badgeWidth: CGFloat = 48
    @ClubHomeTheme private var colors

    var body: some View {
        VStack(spacing: 2) {
            Text(date, format: format.month(.abbreviated))
                .font(.caption2.weight(.semibold)).textCase(.uppercase)
            Text(date, format: format.day()).font(.title3.bold())
        }
        .padding(.vertical, 7)
        .frame(width: badgeWidth)
        .foregroundStyle(colors.dateInk)
        .background(colors.date,
                    in: RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
        .accessibilityHidden(true)
    }

    private var format: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
    }
}
