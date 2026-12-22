internal import SwiftUI

struct MovieSearchResultCardView: View {
    @MovieSearchTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .headline) private var titleMinimum: CGFloat = 150

    let result: TMDbMovieResult
    let isInWatched: Bool
    let isInBacklog: Bool
    let onOpenDetail: () -> Void
    let onAddToWatched: () -> Void
    let onAddToBacklog: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Button(action: onOpenDetail) {
                MovieSearchAdaptiveRow(primaryMinimum: titleMinimum,
                    spacing: displaySettings.metrics.rowHStackSpacing,
                    forceVertical: dynamicTypeSize.isAccessibilitySize, direction: direction) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.title)
                            .font(.headline)
                            .foregroundStyle(theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                        MovieSearchCardMetadataView(result: result)
                        Label("Details & Trailer", systemImage: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.palette?.accent ?? displaySettings.tintColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    MovieSearchPosterView(path: result.poster_path,
                        pointSize: CGSize(width: MovieSearchUI.posterWidth, height: MovieSearchUI.posterHeight))
                        .frame(width: MovieSearchUI.posterWidth, height: MovieSearchUI.posterHeight)
                }
                .multilineTextAlignment(.leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("search.result.\(result.id).details")
            MovieSearchCardActionsView(result: result,
                membership: MovieSearchMembershipState(isInWatched: isInWatched, isInBacklog: isInBacklog),
                onOpenDetail: onOpenDetail, onAddToWatched: onAddToWatched, onAddToBacklog: onAddToBacklog,
                identifierPrefix: "search.result")
        }
        .modifier(MovieSearchSurface())
    }
}
