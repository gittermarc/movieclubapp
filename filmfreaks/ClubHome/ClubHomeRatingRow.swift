internal import SwiftUI

struct ClubHomeRatingRow: View {
    let movie: Movie
    let context: ClubHomeContext
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .body) private var posterWidth: CGFloat = 48
    @ScaledMetric(relativeTo: .body) private var minimumTextWidth: CGFloat = 160
    @ClubHomeTheme private var colors

    var body: some View {
        ClubHomeActionRow(action: onOpen) {
            ClubHomePosterLayout(posterWidth: posterWidth, minimumTextWidth: minimumTextWidth,
                spacing: displaySettings.metrics.compactRowHStackSpacing,
                forceVertical: dynamicTypeSize.isAccessibilitySize) {
                ClubHomePosterView(path: movie.posterPath, pointWidth: posterWidth,
                    requestIdentity: context.clubImageIdentity + "|rating|" + movie.id.uuidString)
                VStack(alignment: .leading, spacing: 4) {
                    Text(movie.title).font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                    if displaySettings.showMovieYearInLists, !movie.year.isEmpty {
                        Text(movie.year).font(.caption).foregroundStyle(colors.details)
                    }
                    Label("Jetzt bewerten", systemImage: "star.bubble")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(colors.accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, displaySettings.metrics.compactRowVerticalPadding)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Öffnet deine eigene Bewertung im gemeinsamen Bewertungsablauf.")
        .accessibilityIdentifier("shell.club.rating.\(movie.id.uuidString)")
    }
}
