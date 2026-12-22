import Foundation
internal import SwiftUI

struct ClubHomeMovieNightDateView: View {
    let night: ClubHomeMovieNightSnapshot
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors
    @ScaledMetric(relativeTo: .headline) private var badgeWidth: CGFloat = 54

    var body: some View {
        layout {
            VStack(spacing: 2) {
                Text(night.event.proposedStart, format: dateFormat.month(.abbreviated))
                    .font(.caption.weight(.semibold)).textCase(.uppercase)
                Text(night.event.proposedStart, format: colors.palette == nil ? dateFormat.day() : dateFormat.day(.twoDigits))
                    .font(.title2.bold())
            }
            .padding(.vertical, 8)
            .frame(width: badgeWidth)
            .foregroundStyle(colors.dateInk)
            .background(colors.date,
                        in: RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                dateAndTime.font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                if let notice = night.timing.notice {
                    Text(notice).font(.subheadline).foregroundStyle(colors.details)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var dateAndTime: some View {
        if colors.palette == nil {
            Text(night.clubDateText(calendar: calendar, locale: locale, timeZone: timeZone))
        } else {
            let start = night.event.proposedStart
            VStack(alignment: .leading, spacing: 3) {
                Text(start, format: dateFormat.weekday(.wide).day().month(.wide).year())
                Text(start, format: dateFormat.hour().minute())
            }
        }
    }

    private var layout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing))
        }
        return AnyLayout(HStackLayout(alignment: .center, spacing: displaySettings.metrics.rowHStackSpacing))
    }

    private var dateFormat: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
    }
}
