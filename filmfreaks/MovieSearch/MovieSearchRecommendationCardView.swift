internal import SwiftUI

struct MovieSearchRecommendationCardView: View {
    @MovieSearchTheme private var theme
    let result: TMDbMovieResult
    let isInWatched: Bool
    let isInBacklog: Bool
    let onOpenDetail: () -> Void
    let onAddToWatched: () -> Void
    let onAddToBacklog: () -> Void
    var explanation: MovieSearchClubExplanation? = nil
    var onMoreLikeThis: (() -> Void)? = nil
    var onHide: (() -> Void)? = nil
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Button(action: onOpenDetail) {
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    MovieSearchPosterView(path: result.poster_path)
                    Text(result.title)
                        .font(.footnote.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(theme.text)
                    MovieSearchCardMetadataView(result: result)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Öffnet Filmdetails und Trailer")
            .accessibilityIdentifier("discover.movie.\(result.id).details")
            .recommendationFootprint(.searchDetail)
            if let explanation {
                MovieSearchClubReasonView(movieID: result.id, explanation: explanation)
            }
            MovieSearchCardActionsView(result: result,
                membership: MovieSearchMembershipState(isInWatched: isInWatched, isInBacklog: isInBacklog),
                onOpenDetail: onOpenDetail, onAddToWatched: onAddToWatched, onAddToBacklog: onAddToBacklog,
                onMoreLikeThis: onMoreLikeThis, onHide: onHide)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieSearchSurface())
        .modifier(MovieSearchDiscoveryCardWidth())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("discover.movie.\(result.id)")
    }
}
