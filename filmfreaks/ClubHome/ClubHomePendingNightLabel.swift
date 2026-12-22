internal import SwiftUI

/// The same visual label is used by Home's capped preview and the complete list.
struct ClubHomePendingNightLabel: View {
    let night: ClubHomeMovieNightSnapshot
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        layout {
            ClubHomeCalendarBadge(date: night.event.proposedStart)
            VStack(alignment: .leading, spacing: 4) {
                Text(night.clubDateText(calendar: calendar, locale: locale, timeZone: timeZone)).font(.headline)
                Text(night.clubStatusText).font(.caption.weight(.semibold)).foregroundStyle(colors.details)
                if let movie = night.event.suggestedMovie {
                    Text(movie.title).font(.subheadline)
                }
                Text("Antwort ansehen").font(.subheadline.weight(.medium)).foregroundStyle(.tint)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var layout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing))
        }
        return AnyLayout(HStackLayout(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing))
    }
}
