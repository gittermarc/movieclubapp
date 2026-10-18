internal import SwiftUI

struct ClubHomeMovieNightHeaderView: View {
    let movie: MovieNightMovieRef
    let night: ClubHomeMovieNightSnapshot
    let context: ClubHomeContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .body) private var posterWidth: CGFloat = 98
    @ScaledMetric(relativeTo: .body) private var minimumTextWidth: CGFloat = 180

    var body: some View {
        ClubHomePosterLayout(posterWidth: posterWidth, minimumTextWidth: minimumTextWidth,
                             spacing: displaySettings.metrics.rowHStackSpacing,
                             forceVertical: dynamicTypeSize.isAccessibilitySize) {
            ClubHomePosterView(path: movie.posterPath, pointWidth: posterWidth,
                              requestIdentity: identity)
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                Text(night.clubStatusText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(displaySettings.tintSoftBackground,
                                in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
                Text(movie.title)
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Text("Euer Filmvorschlag")
                    .font(.subheadline).foregroundStyle(.secondary)
                if !movie.year.isEmpty {
                    Text(movie.year).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var identity: String {
        [context.writeContext.activationID.uuidString,
         context.personalActivationID?.uuidString ?? "none", night.event.id.uuidString].joined(separator: "|")
    }
}
