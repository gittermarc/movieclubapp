internal import SwiftUI

struct ClubHomeMovieNightHeaderView: View {
    let movie: MovieNightMovieRef
    let night: ClubHomeMovieNightSnapshot
    let context: ClubHomeContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors
    @ScaledMetric(relativeTo: .body) private var posterWidth: CGFloat = 98
    @ScaledMetric(relativeTo: .body) private var minimumTextWidth: CGFloat = 180

    var body: some View {
        ClubHomePosterLayout(posterWidth: posterWidth, minimumTextWidth: minimumTextWidth,
                             spacing: displaySettings.metrics.rowHStackSpacing,
                             forceVertical: dynamicTypeSize.isAccessibilitySize) {
            ClubHomePosterView(path: movie.posterPath, pointWidth: posterWidth,
                              requestIdentity: identity)
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                ClubHomeNightStatus(title: night.clubStatusText)
                Text(movie.title)
                    .font(colors.palette == nil ? .title2.bold() : .title.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Text("Euer Filmvorschlag")
                    .font(.subheadline).foregroundStyle(colors.details)
                if !movie.year.isEmpty {
                    Text(movie.year).font(.subheadline).foregroundStyle(colors.details)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var identity: String {
        [context.writeContext.activationID.uuidString,
         context.personalActivationID?.uuidString ?? "none", night.event.id.uuidString].joined(separator: "|")
    }
}
