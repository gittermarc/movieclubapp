internal import SwiftUI

struct MovieSearchRecommendationCardView: View {
    let result: TMDbMovieResult
    let isInWatched: Bool
    let isInBacklog: Bool
    let onOpenDetail: () -> Void
    let onAddToWatched: () -> Void
    let onAddToBacklog: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Button(action: onOpenDetail) {
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    MovieSearchPosterView(path: result.poster_path)
                    Text(result.title)
                        .font(.footnote.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(.primary)
                    MovieSearchCardMetadataView(result: result)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Öffnet Filmdetails und Trailer")
            .accessibilityIdentifier("discover.movie.\(result.id).details")
            MovieSearchCardActionsView(result: result,
                membership: MovieSearchMembershipState(isInWatched: isInWatched, isInBacklog: isInBacklog),
                onOpenDetail: onOpenDetail, onAddToWatched: onAddToWatched, onAddToBacklog: onAddToBacklog)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieSearchSurface())
        .modifier(MovieSearchDiscoveryCardWidth())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("discover.movie.\(result.id)")
    }
}
