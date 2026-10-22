import Foundation
internal import SwiftUI

struct ClubHomeMovieNightDateView: View {
    let night: ClubHomeMovieNightSnapshot
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .headline) private var badgeWidth: CGFloat = 54

    var body: some View {
        layout {
            VStack(spacing: 2) {
                Text(night.event.proposedStart, format: dateFormat.month(.abbreviated))
                    .font(.caption.weight(.semibold)).textCase(.uppercase)
                Text(night.event.proposedStart, format: dateFormat.day())
                    .font(.title2.bold())
            }
            .padding(.vertical, 8)
            .frame(width: badgeWidth)
            .foregroundStyle(.primary)
            .background(displaySettings.tintSoftBackground,
                        in: RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                Text(night.clubDateText(calendar: calendar, locale: locale, timeZone: timeZone))
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                if let notice = night.timing.notice {
                    Text(notice).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
