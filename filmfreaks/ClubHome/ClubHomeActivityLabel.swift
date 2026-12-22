import Foundation
internal import SwiftUI

struct ClubHomeActivityLabel: View {
    let event: UnifiedGroupActivityEvent
    let context: ClubHomeContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .body) private var posterWidth: CGFloat = 28
    @ClubHomeTheme private var colors

    var body: some View {
        let presentation = ClubHomeActivityPresentation(event: event, context: context)
        layout {
            ClubHomeActivityAvatarView(presentation: presentation)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(Text(presentation.actorName).fontWeight(.semibold)) \(presentation.verb)")
                    .font(.subheadline)
                if let movie = event.movieEvent {
                    Text(movie.movieTitle).font(.subheadline.weight(.semibold))
                    if displaySettings.showMovieYearInLists, let year = movie.movieYear, !year.isEmpty {
                        Text(year).font(.caption).foregroundStyle(colors.details)
                    }
                } else if let night = event.movieNightEvent {
                    Label {
                        Text(night.eventStart, format: dateFormat.weekday(.wide).day().month(.wide).year().hour().minute())
                    } icon: {
                        Image(systemName: "calendar").accessibilityHidden(true)
                    }
                    .font(.subheadline.weight(.medium))
                    if let summary = night.editSummary(locale: locale, calendar: calendar, timeZone: timeZone) {
                        Text(summary).font(.callout).foregroundStyle(colors.details)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text(event.date, format: dateFormat.day().month(.abbreviated).year().hour().minute())
                    .font(.caption).foregroundStyle(colors.details)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if displaySettings.showPosterInCompactList, let path = event.movieEvent?.posterPath,
               !path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ClubHomePosterView(path: path, pointWidth: posterWidth,
                    requestIdentity: context.clubImageIdentity + "|activity-poster|" + event.id)
                    .frame(width: posterWidth, height: posterWidth * 1.5)
            }
        }
    }

    private var dateFormat: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
    }

    private var layout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing))
        }
        return AnyLayout(HStackLayout(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing))
    }
}
